import SwiftUI

enum EleshTheme {
    // Signature Parmana.ai / Elesh palette
    static let bg = Color(red: 10 / 255, green: 10 / 255, blue: 15 / 255)          // #0a0a0f
    static let bg2 = Color(red: 15 / 255, green: 15 / 255, blue: 26 / 255)         // #0f0f1a
    static let bg3 = Color(red: 20 / 255, green: 20 / 255, blue: 32 / 255)         // #141420
    static let neon = Color(red: 0 / 255, green: 255 / 255, blue: 136 / 255)       // #00ff88
    static let neonDim = Color(red: 0 / 255, green: 204 / 255, blue: 106 / 255)    // #00cc6a
    static let blue = Color(red: 68 / 255, green: 136 / 255, blue: 255 / 255)      // #4488ff
    static let purple = Color(red: 136 / 255, green: 68 / 255, blue: 255 / 255)    // #8844ff
    static let text = Color(red: 224 / 255, green: 224 / 255, blue: 240 / 255)     // #e0e0f0
    static let muted = Color(red: 112 / 255, green: 112 / 255, blue: 170 / 255)    // #7070aa
    static let border = Color(red: 30 / 255, green: 30 / 255, blue: 58 / 255)      // #1e1e3a
    static let danger = Color(red: 255 / 255, green: 68 / 255, blue: 102 / 255)    // #ff4466
}

struct CyberGridBackground: View {
    var body: some View {
        ZStack {
            EleshTheme.bg
            Canvas { context, size in
                let step: CGFloat = 40
                var path = Path()
                var x: CGFloat = 0
                while x <= size.width {
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: size.height))
                    x += step
                }
                var y: CGFloat = 0
                while y <= size.height {
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: size.width, y: y))
                    y += step
                }
                context.stroke(path, with: .color(EleshTheme.border.opacity(0.35)), lineWidth: 1)
            }
            .allowsHitTesting(false)
        }
    }
}

struct InteractiveBorderCard: ViewModifier {
    var isHovered: Bool
    var accent: Color = EleshTheme.neon

    func body(content: Content) -> some View {
        content
            .background(EleshTheme.bg2.opacity(0.92))
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isHovered ? accent.opacity(0.85) : EleshTheme.border, lineWidth: 1)
            )
            .shadow(color: isHovered ? accent.opacity(0.14) : .clear, radius: 10, x: 0, y: 4)
            .animation(.easeOut(duration: 0.16), value: isHovered)
    }
}

extension View {
    func eleshCard(hovered: Bool = false, accent: Color = EleshTheme.neon) -> some View {
        modifier(InteractiveBorderCard(isHovered: hovered, accent: accent))
    }
}
