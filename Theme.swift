import SwiftUI

// MARK: - Colors
extension Color {
    static let appBg        = Color(hex: "#0e0e0e")
    static let appSurface   = Color(hex: "#1a1a1a")
    static let appElevated  = Color(hex: "#262626")
    static let appAccent    = Color(hex: "#49f4c8")
    static let appAccent2   = Color(hex: "#00d4aa")
    static let appSecondary = Color(hex: "#8a8a8a")
    static let appOnAccent  = Color(hex: "#005745")
    static let appBlue      = Color(hex: "#3B82F6")
    static let appRed       = Color(hex: "#EF4444")

    // Legacy aliases so old code still compiles
    static let appCard = Color.appSurface

    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255
        let g = Double((int >> 8)  & 0xFF) / 255
        let b = Double( int        & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}

// MARK: - Gradient
extension LinearGradient {
    static let accentGradient = LinearGradient(
        colors: [Color.appAccent, Color.appAccent2],
        startPoint: UnitPoint(x: 0.15, y: 0),
        endPoint:   UnitPoint(x: 0.85, y: 1)
    )
}

// MARK: - Reusable Modifier: Accent CTA Button Style
struct AccentButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.bold))
            .foregroundColor(Color.appOnAccent)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(LinearGradient.accentGradient)
            .cornerRadius(12)
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}

// MARK: - Ghost Button Style
struct GhostButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.bold))
            .foregroundColor(Color.appAccent)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.clear)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.appAccent.opacity(0.15), lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

// MARK: - Stat Pill
struct StatPill: View {
    let value: String
    let label: String
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.system(.title3, design: .rounded).weight(.bold))
                .foregroundColor(.white)
            Text(label)
                .font(.caption2)
                .foregroundColor(.appSecondary)
        }
    }
}
