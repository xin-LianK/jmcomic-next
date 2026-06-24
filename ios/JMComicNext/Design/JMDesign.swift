import SwiftUI

enum JMDesign {
    static let ink = Color(red: 0.035, green: 0.038, blue: 0.032)
    static let panel = Color(red: 0.092, green: 0.098, blue: 0.084)
    static let rail = Color(red: 0.16, green: 0.18, blue: 0.15)
    static let paper = Color(red: 0.95, green: 0.96, blue: 0.88)
    static let porcelain = Color(red: 0.88, green: 0.92, blue: 0.86)
    static let vermilion = Color(red: 0.98, green: 0.24, blue: 0.16)
    static let teal = Color(red: 0.0, green: 0.86, blue: 0.76)
    static let cobalt = Color(red: 0.18, green: 0.46, blue: 1.0)
    static let olive = Color(red: 0.74, green: 0.9, blue: 0.25)
    static let amber = Color(red: 1.0, green: 0.72, blue: 0.18)

    static let pageGradient = LinearGradient(
        colors: [
            Color(red: 0.02, green: 0.024, blue: 0.022),
            Color(red: 0.08, green: 0.09, blue: 0.075),
            Color(red: 0.13, green: 0.08, blue: 0.06)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static func display(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    static func body(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    static func code(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
}

struct JMPanel: ViewModifier {
    var tint: Color = JMDesign.teal

    func body(content: Content) -> some View {
        content
            .padding(14)
            .background(
                LinearGradient(
                    colors: [JMDesign.panel.opacity(0.96), JMDesign.rail.opacity(0.78)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(tint.opacity(0.55), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .shadow(color: tint.opacity(0.22), radius: 18, x: 0, y: 12)
    }
}

extension View {
    func jmPanel(tint: Color = JMDesign.teal) -> some View {
        modifier(JMPanel(tint: tint))
    }
}

struct JMBackground: View {
    var body: some View {
        ZStack {
            JMDesign.pageGradient
            LinearGradient(
                colors: [
                    JMDesign.teal.opacity(0.16),
                    .clear,
                    JMDesign.vermilion.opacity(0.18)
                ],
                startPoint: .topTrailing,
                endPoint: .bottomLeading
            )
            GeometryReader { proxy in
                let height = proxy.size.height
                VStack(spacing: 7) {
                    ForEach(0..<Int(max(height / 9, 1)), id: \.self) { _ in
                        Rectangle()
                            .fill(Color.white.opacity(0.025))
                            .frame(height: 1)
                    }
                }
            }
            .allowsHitTesting(false)
        }
        .ignoresSafeArea()
    }
}
