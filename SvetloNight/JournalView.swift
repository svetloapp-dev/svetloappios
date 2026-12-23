import SwiftUI
import UIKit

struct JournalView: View {
    private enum Tab {
        case sky
        case archive
    }

    private let archive = NightArchive()
    @State private var tab: Tab = .sky
    @State private var draft = NightDraft()
    @State private var entries: [NightEntry] = []
    @State private var archiveLoaded = false
    @State private var showStorageError = false
    @State private var showAbout = false
    @State private var selectedEntry: NightEntry?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @FocusState private var noteFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            header
                .frame(maxWidth: 520)
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 12)

            ScrollView {
                Group {
                    switch tab {
                    case .sky: composer
                    case .archive: archivePage
                    }
                }
                .frame(maxWidth: 520)
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 16)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !noteFocused {
                    tabBar
                }
            }
        }
        .background {
            LinearGradient(
                colors: [Color(hex: 0x261E43), .nightBase, .nightBase],
                startPoint: .topTrailing,
                endPoint: .bottomLeading
            )
            .ignoresSafeArea()
        }
        .foregroundStyle(Color.nightInk)
        .tint(Mood.still.light)
        .task {
            guard !archiveLoaded else { return }
            do {
                entries = try archive.load()
                archiveLoaded = true
            } catch {
                showStorageError = true
            }
        }
        .sheet(isPresented: $showAbout) {
            aboutSheet
                .presentationDetents([.medium, .large])
        }
        .sheet(item: $selectedEntry) { entry in
            NightDetail(entry: entry) {
                guard updateArchive(entries.filter { $0.id != entry.id }) else { return }
                selectedEntry = nil
            }
        }
        .alert("无法访问日记", isPresented: $showStorageError) {
            Button("好", role: .cancel) {}
        } message: {
            Text("请关闭应用后重新打开。")
        }
    }

    private var header: some View {
        HStack(spacing: 11) {
            Image(systemName: "sparkle")
                .font(.system(size: 21, weight: .medium))
                .foregroundStyle(Mood.still.light)
                .frame(width: 43, height: 43)
                .background(Color.nightPanel, in: RoundedRectangle(cornerRadius: 13))
                .overlay {
                    RoundedRectangle(cornerRadius: 13).strokeBorder(Color.nightEdge)
                }
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 1) {
                Text("SVETLO")
                    .font(.system(.caption, design: .monospaced, weight: .semibold))
                    .tracking(3)
                Text("余晖")
                    .font(.caption)
                    .foregroundStyle(Color.nightMuted)
            }
            .accessibilityElement(children: .combine)

            Spacer()

            Button {
                showAbout = true
            } label: {
                Image(systemName: "info")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color.nightMuted)
                    .frame(width: 44, height: 44)
                    .background(Color.nightPanel, in: Circle())
                    .overlay { Circle().strokeBorder(Color.nightEdge) }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("关于余晖")
        }
    }

    private var composer: some View {
        VStack(alignment: .leading, spacing: 15) {
            VStack(alignment: .leading, spacing: 6) {
                Text(Date.now.formatted(.dateTime.month().day().weekday().locale(chineseLocale)))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(draft.mood.light)
                Text("给今天留一颗星")
                    .font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)
                Text("点按星空，让今天的星点连成星座。")
                    .font(.subheadline)
                    .foregroundStyle(Color.nightMuted)
            }

            VStack(spacing: 0) {
                interactiveSky
                HStack {
                    Text("\(draft.points.count) / \(NightDraft.maxStars) 颗星")
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(Color.nightMuted)
                    Spacer()
                    Button {
                        draft.undo()
                    } label: {
                        Label("撤回", systemImage: "arrow.uturn.backward")
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(draft.points.isEmpty ? Color.nightMuted : draft.mood.light)
                            .padding(.leading, 10)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(draft.points.isEmpty)
                }
                .padding(.horizontal, 13)
            }
            .background(Color.nightPanel)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay {
                RoundedRectangle(cornerRadius: 20)
                    .strokeBorder(Color.nightEdge)
                    .allowsHitTesting(false)
            }

            moodPicker

            TextField("今天有什么值得记住？", text: $draft.note, axis: .vertical)
                .font(.subheadline)
                .lineLimit(2...4)
                .focused($noteFocused)
                .padding(13)
                .background(Color.nightPanel, in: RoundedRectangle(cornerRadius: 14))
                .overlay {
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(Color.nightEdge)
                        .allowsHitTesting(false)
                }
                .accessibilityLabel("日记备注")
                .onChange(of: draft.note) { text in
                    if text.count > NightDraft.maxNoteLength {
                        draft.note = String(text.prefix(NightDraft.maxNoteLength))
                    }
                }

            primaryButton("收进星图", icon: "sparkles", color: draft.mood.light,
                          disabled: draft.points.isEmpty, action: saveNight)
        }
    }

    private var interactiveSky: some View {
        GeometryReader { geometry in
            NightSky(points: draft.points, mood: draft.mood)
                .contentShape(Rectangle())
                .gesture(SpatialTapGesture().onEnded { touch in
                    let size = geometry.size
                    guard size.width > 0, size.height > 0 else { return }
                    addStar(StarPoint(
                        x: min(0.97, max(0.03, touch.location.x / size.width)),
                        y: min(0.95, max(0.05, touch.location.y / size.height))
                    ))
                })
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("星空画布")
                .accessibilityValue("\(draft.points.count) 颗星，最多九颗")
                .accessibilityAction(named: Text("添加星点")) {
                    let index = Double(draft.points.count)
                    addStar(StarPoint(x: 0.14 + index * 0.09, y: 0.5 - sin(index * 0.9) * 0.24))
                }
        }
        .frame(height: 216)
    }

    private var moodPicker: some View {
        let columnCount = dynamicTypeSize.isAccessibilitySize ? 2 : 4
        return VStack(alignment: .leading, spacing: 8) {
            Text("今天的心情")
                .font(.subheadline.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 7), count: columnCount),
                spacing: 7
            ) {
                ForEach(Mood.allCases) { mood in
                    let selected = draft.mood == mood
                    Button {
                        draft.mood = mood
                    } label: {
                        Label(mood.title, systemImage: mood.icon)
                            .font(.footnote.weight(.medium))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .foregroundStyle(selected ? mood.light : Color.nightMuted)
                            .background(selected ? mood.light.opacity(0.13) : .nightPanel,
                                        in: RoundedRectangle(cornerRadius: 12))
                            .overlay {
                                RoundedRectangle(cornerRadius: 12)
                                    .strokeBorder(selected ? mood.light.opacity(0.6) : .nightEdge)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
    }

    private var archivePage: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text("我的星图")
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
            if entries.isEmpty {
                VStack(spacing: 14) {
                    Image(systemName: "moon.stars")
                        .font(.system(size: 42, weight: .light))
                        .foregroundStyle(Mood.still.light)
                        .accessibilityHidden(true)
                    Text("你的星图还是空的")
                        .font(.headline)
                    Text("保存第一条星空日记后，就可以在这里回看。")
                        .font(.subheadline)
                        .foregroundStyle(Color.nightMuted)
                        .multilineTextAlignment(.center)
                    primaryButton("画一片星空", icon: "sparkle", color: Mood.still.light) {
                        tab = .sky
                    }
                    .padding(.top, 4)
                }
                .padding(22)
                .frame(maxWidth: .infinity)
                .background(Color.nightPanel, in: RoundedRectangle(cornerRadius: 20))
            } else {
                Text("收藏了 \(entries.count) 片星空")
                    .font(.subheadline)
                    .foregroundStyle(Color.nightMuted)
                ForEach(entries) { entry in
                    Button {
                        selectedEntry = entry
                    } label: {
                        archiveRow(entry)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func archiveRow(_ entry: NightEntry) -> some View {
        HStack(spacing: 13) {
            NightSky(points: entry.points, mood: entry.mood)
                .frame(width: 76, height: 60)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Label(entry.mood.title, systemImage: entry.mood.icon)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(entry.mood.light)
                Text(entry.date.formatted(.dateTime.year().month().day().locale(chineseLocale)))
                    .font(.caption)
                    .foregroundStyle(Color.nightMuted)
                if !entry.note.isEmpty {
                    Text(entry.note)
                        .font(.footnote)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 3)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.nightMuted)
                .accessibilityHidden(true)
        }
        .padding(11)
        .background(Color.nightPanel, in: RoundedRectangle(cornerRadius: 16))
        .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Color.nightEdge) }
    }

    private var tabBar: some View {
        HStack(spacing: 8) {
            tabButton("写日记", icon: "sparkle", destination: .sky)
            tabButton("我的星图", icon: "moon.stars", destination: .archive)
        }
        .frame(maxWidth: 520)
        .padding(.horizontal, 20)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity)
        .background(Color.nightBase)
        .overlay(alignment: .top) { Rectangle().fill(Color.nightEdge).frame(height: 1) }
    }

    private func tabButton(_ title: String, icon: String, destination: Tab) -> some View {
        Button {
            tab = destination
        } label: {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.medium))
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(tab == destination ? Mood.still.light : Color.nightMuted)
                .background(tab == destination ? Color.nightPanel : Color.clear,
                            in: RoundedRectangle(cornerRadius: 13))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(tab == destination ? .isSelected : [])
    }

    private var aboutSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("点亮星空，记下当时的心情。每条日记和你画的星座都保存在这台设备上。")
                        .foregroundStyle(Color.nightMuted)
                    if let path = Bundle.main.path(forResource: "apple", ofType: "png"),
                       let storeImage = UIImage(contentsOfFile: path) {
                        Image(uiImage: storeImage)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 152)
                            .accessibilityLabel("App Store")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(22)
            }
            .background(Color.nightBase)
            .navigationTitle("Svetlo 余晖")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("关闭") { showAbout = false }
                }
            }
        }
    }

    private func primaryButton(_ title: String, icon: String, color: Color, disabled: Bool = false,
                               action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 49)
                .foregroundStyle(disabled ? Color.nightMuted : Color.nightBase)
                .background(disabled ? Color.nightPanel : color, in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }

    private func addStar(_ point: StarPoint) {
        let previousCount = draft.points.count
        draft.add(point)
        if draft.points.count > previousCount {
            UISelectionFeedbackGenerator().selectionChanged()
        }
    }

    private func saveNight() {
        guard let entry = draft.entry(), updateArchive([entry] + entries) else { return }
        noteFocused = false
        draft = NightDraft()
        tab = .archive
    }

    private func updateArchive(_ updatedEntries: [NightEntry]) -> Bool {
        guard archiveLoaded else {
            showStorageError = true
            return false
        }
        do {
            try archive.save(updatedEntries)
            entries = updatedEntries
            return true
        } catch {
            showStorageError = true
            return false
        }
    }
}

private let chineseLocale = Locale(identifier: "zh_Hans_CN")

private struct NightDetail: View {
    let entry: NightEntry
    let remove: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var confirmRemoval = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    NightSky(points: entry.points, mood: entry.mood)
                        .frame(height: 240)
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .accessibilityLabel("\(entry.points.count) 颗星组成的星座")
                    Label(entry.mood.title, systemImage: entry.mood.icon)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(entry.mood.light)
                    Text(entry.date.formatted(
                        .dateTime.year().month().day().hour().minute().locale(chineseLocale)
                    ))
                    .foregroundStyle(Color.nightMuted)
                    if !entry.note.isEmpty {
                        Text(entry.note)
                            .foregroundStyle(Color.nightInk)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: 520, alignment: .leading)
                .padding(20)
                .frame(maxWidth: .infinity)
            }
            .background(Color.nightBase)
            .navigationTitle("星空日记")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button(role: .destructive) {
                        confirmRemoval = true
                    } label: {
                        Label("删除这条日记", systemImage: "trash")
                    }
                }
            }
            .confirmationDialog("删除这条日记？", isPresented: $confirmRemoval, titleVisibility: .visible) {
                Button("删除日记", role: .destructive, action: remove)
                Button("取消", role: .cancel) {}
            }
        }
    }
}
