import Foundation

enum Mood: String, CaseIterable, Codable, Identifiable {
    case still
    case bright
    case blue
    case restless

    var id: Self { self }

    var title: String {
        switch self {
        case .still: "平静"
        case .bright: "开心"
        case .blue: "低落"
        case .restless: "焦躁"
        }
    }

    var icon: String {
        switch self {
        case .still: "moon.stars"
        case .bright: "sun.max"
        case .blue: "cloud.rain"
        case .restless: "bolt"
        }
    }
}

struct StarPoint: Codable, Equatable {
    let x: Double
    let y: Double
}

struct NightEntry: Codable, Identifiable, Equatable {
    let id: UUID
    let date: Date
    let mood: Mood
    let note: String
    let points: [StarPoint]
}

struct NightDraft {
    static let maxStars = 9
    static let maxNoteLength = 160

    var mood: Mood = .still
    var note = ""
    private(set) var points: [StarPoint] = []

    mutating func add(_ point: StarPoint) {
        guard points.count < Self.maxStars,
              (0...1).contains(point.x), (0...1).contains(point.y) else { return }
        points.append(point)
    }

    mutating func undo() {
        _ = points.popLast()
    }

    func entry(at date: Date = .now) -> NightEntry? {
        guard !points.isEmpty else { return nil }
        return NightEntry(
            id: UUID(),
            date: date,
            mood: mood,
            note: String(note.trimmingCharacters(in: .whitespacesAndNewlines)
                .prefix(Self.maxNoteLength)),
            points: points
        )
    }
}

struct NightArchive {
    private let defaults: UserDefaults
    private let key = "svetlo.nightEntries"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() throws -> [NightEntry] {
        guard let data = defaults.data(forKey: key) else { return [] }
        return try JSONDecoder().decode([NightEntry].self, from: data)
    }

    func save(_ entries: [NightEntry]) throws {
        defaults.set(try JSONEncoder().encode(entries), forKey: key)
    }
}
