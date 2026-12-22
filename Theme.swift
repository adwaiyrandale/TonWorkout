import SwiftUI

// MARK: - Colors
extension Color {
    static let appBg        = Color(hex: "#090909")
    static let appSurface   = Color(hex: "#171717")
    static let appElevated  = Color(hex: "#242424")
    static let appAccent    = Color(hex: "#FFD400")
    static let appAccent2   = Color(hex: "#FFC400")
    static let appSecondary = Color(hex: "#A6A6A6")
    static let appOnAccent  = Color(hex: "#111111")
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

struct LightningBolt: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.width * 0.58, y: rect.height * 0.02))
        path.addLine(to: CGPoint(x: rect.width * 0.18, y: rect.height * 0.56))
        path.addLine(to: CGPoint(x: rect.width * 0.45, y: rect.height * 0.56))
        path.addLine(to: CGPoint(x: rect.width * 0.36, y: rect.height * 0.98))
        path.addLine(to: CGPoint(x: rect.width * 0.84, y: rect.height * 0.39))
        path.addLine(to: CGPoint(x: rect.width * 0.57, y: rect.height * 0.39))
        path.closeSubpath()
        return path
    }
}

struct TonLogoMark: View {
    var size: CGFloat = 36

    var body: some View {
        LightningBolt()
            .fill(Color.appOnAccent)
            .padding(size * 0.22)
            .frame(width: size, height: size)
            .background(Color.appAccent)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.26, style: .continuous))
            .accessibilityLabel("TON")
    }
}

struct TonBrandLockup: View {
    var size: CGFloat = 28

    var body: some View {
        HStack(spacing: 8) {
            TonLogoMark(size: size)
            Text("TON")
                .font(.headline.weight(.black))
                .tracking(1.2)
                .foregroundColor(.primary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("TON")
    }
}

// MARK: - Reusable Modifier: Accent CTA Button Style
struct AccentButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.bold))
            .foregroundColor(Color.appOnAccent)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.appAccent)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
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
