import SwiftUI

public enum CodexTheme {
    // Brand & Accent Gradients
    public static let primaryGradient = LinearGradient(
        colors: [Color(red: 0.20, green: 0.60, blue: 1.00), Color(red: 0.40, green: 0.35, blue: 0.95)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let purpleGradient = LinearGradient(
        colors: [Color(red: 0.65, green: 0.35, blue: 0.95), Color(red: 0.90, green: 0.35, blue: 0.70)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let amberGradient = LinearGradient(
        colors: [Color(red: 1.00, green: 0.65, blue: 0.15), Color(red: 0.95, green: 0.45, blue: 0.20)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let emeraldGradient = LinearGradient(
        colors: [Color(red: 0.18, green: 0.80, blue: 0.55), Color(red: 0.10, green: 0.65, blue: 0.65)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let roseGradient = LinearGradient(
        colors: [Color(red: 1.00, green: 0.30, blue: 0.45), Color(red: 0.90, green: 0.20, blue: 0.30)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // Dynamic tint based on remaining percent
    public static func tintColor(forRemaining remaining: Double) -> Color {
        if remaining <= 10 {
            return Color(red: 0.95, green: 0.25, blue: 0.35) // Rose Red
        } else if remaining <= 25 {
            return Color(red: 1.00, green: 0.60, blue: 0.18) // Amber
        } else if remaining <= 50 {
            return Color(red: 0.20, green: 0.68, blue: 0.95) // Sky Blue
        } else {
            return Color(red: 0.18, green: 0.78, blue: 0.55) // Emerald Cyan
        }
    }

    public static func gradient(forRemaining remaining: Double) -> LinearGradient {
        if remaining <= 10 {
            return roseGradient
        } else if remaining <= 25 {
            return amberGradient
        } else if remaining <= 50 {
            return primaryGradient
        } else {
            return emeraldGradient
        }
    }

    // Probability tier color
    public static func probabilityColor(for percent: Int) -> Color {
        if percent >= 70 {
            return Color(red: 0.95, green: 0.35, blue: 0.40) // High chance (Rose)
        } else if percent >= 40 {
            return Color(red: 0.95, green: 0.65, blue: 0.20) // Medium chance (Amber)
        } else {
            return Color(red: 0.35, green: 0.70, blue: 0.95) // Low chance (Cyan)
        }
    }
}

// MARK: - Reusable Card Modifier
struct CodexCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 14

    func body(content: Content) -> some View {
        content
            .padding(14)
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor).opacity(0.70))
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.18),
                                        Color.white.opacity(0.04),
                                        Color.black.opacity(0.08)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    }
                    .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 2)
            }
    }
}

extension View {
    func codexCardStyle(cornerRadius: CGFloat = 14) -> some View {
        modifier(CodexCardModifier(cornerRadius: cornerRadius))
    }
}
