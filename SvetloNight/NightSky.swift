import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 255) / 255,
            green: Double((hex >> 8) & 255) / 255,
            blue: Double(hex & 255) / 255
        )
    }

    static let nightInk = Color(hex: 0xF4F1FF)
    static let nightMuted = Color(hex: 0xB6B0CD)
    static let nightPanel = Color(hex: 0x211C38)
    static let nightEdge = Color(hex: 0x3D3558)
    static let nightBase = Color(hex: 0x151126)
}

extension Mood {
    var light: Color {
        switch self {
        case .still: Color(hex: 0xC5B5FF)
        case .bright: Color(hex: 0xFFD68C)
        case .blue: Color(hex: 0xA5D6FF)
        case .restless: Color(hex: 0xFFA8C0)
        }
    }
}

struct NightSky: View {
    let points: [StarPoint]
    let mood: Mood

    private static let backgroundStars: [StarPoint] = (0..<64).map { index in
        StarPoint(
            x: Double((index * 149 + 47) % 997) / 997,
            y: Double((index * index * 83 + 31) % 983) / 983
        )
    }

    var body: some View {
        Canvas { context, size in
            let bounds = CGRect(origin: .zero, size: size)
            let center = CGPoint(x: size.width * 0.68, y: size.height * 0.38)
            let sky = Path(bounds)
            let accent = mood.light
            context.fill(sky, with: .linearGradient(
                Gradient(colors: [Color(hex: 0x181434), Color(hex: 0x2C2351), Color(hex: 0x171530)]),
                startPoint: .zero,
                endPoint: CGPoint(x: size.width * 0.7, y: size.height)
            ))
            context.fill(sky, with: .radialGradient(
                Gradient(colors: [accent.opacity(0.24), accent.opacity(0)]),
                center: center,
                startRadius: 0,
                endRadius: max(size.width, size.height) * 0.64
            ))

            for (index, point) in Self.backgroundStars.enumerated() {
                let position = position(of: point, in: size)
                let radius = index.isMultiple(of: 11) ? 1.35 : 0.65
                context.fill(dot(at: position, radius: radius), with: .color(
                    .white.opacity(index.isMultiple(of: 5) ? 0.58 : 0.28)
                ))
            }

            var orbit = Path()
            orbit.move(to: CGPoint(x: -12, y: size.height * 0.79))
            orbit.addCurve(
                to: CGPoint(x: size.width + 12, y: size.height * 0.25),
                control1: CGPoint(x: size.width * 0.22, y: size.height * 0.4),
                control2: CGPoint(x: size.width * 0.75, y: size.height * 0.05)
            )
            context.stroke(orbit, with: .color(accent.opacity(0.15)),
                           style: StrokeStyle(lineWidth: 1, dash: [2, 7]))

            var ridge = Path()
            ridge.move(to: CGPoint(x: 0, y: size.height * 0.91))
            ridge.addLines([
                CGPoint(x: size.width * 0.17, y: size.height * 0.78),
                CGPoint(x: size.width * 0.41, y: size.height * 0.91),
                CGPoint(x: size.width * 0.62, y: size.height * 0.81),
                CGPoint(x: size.width, y: size.height * 0.92),
                CGPoint(x: size.width, y: size.height),
                CGPoint(x: 0, y: size.height)
            ])
            ridge.closeSubpath()
            context.fill(ridge, with: .color(Color(hex: 0x0D1026).opacity(0.68)))

            let stars = points.map { position(of: $0, in: size) }
            if stars.count > 1 {
                var constellation = Path()
                constellation.addLines(stars)
                context.stroke(constellation, with: .color(accent.opacity(0.82)),
                               style: StrokeStyle(lineWidth: 1.25, lineCap: .round))
            }

            let glow = min(20, min(size.width, size.height) * 0.13)
            for (index, star) in stars.enumerated() {
                context.fill(dot(at: star, radius: glow), with: .radialGradient(
                    Gradient(colors: [accent.opacity(0.68), accent.opacity(0)]),
                    center: star,
                    startRadius: 0,
                    endRadius: glow
                ))
                context.fill(dot(at: star, radius: index == 0 ? 3.5 : 2.5), with: .color(.white))
            }
        }
    }

    private func position(of point: StarPoint, in size: CGSize) -> CGPoint {
        CGPoint(x: point.x * size.width, y: point.y * size.height)
    }

    private func dot(at point: CGPoint, radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: point.x - radius, y: point.y - radius,
                              width: radius * 2, height: radius * 2))
    }
}
