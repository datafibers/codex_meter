import AppKit
import CodexMeterCore
import SwiftUI

// MARK: - Date Formatting Helpers
public enum DateFormatHelper {
    public static func countdownString(to target: Date, from now: Date = .now) -> String {
        let diff = target.timeIntervalSince(now)
        if diff <= 0 { return "Resetting soon" }
        let totalMinutes = Int(diff / 60)
        let days = totalMinutes / (24 * 60)
        let hours = (totalMinutes % (24 * 60)) / 60
        let minutes = totalMinutes % 60

        if days > 0 {
            if hours > 0 {
                return "\(days) days, \(hours) hrs"
            } else {
                return "\(days) days"
            }
        } else if hours > 0 {
            return "\(hours) hrs, \(minutes) mins"
        } else {
            return "\(max(1, minutes)) mins"
        }
    }

    public static func timeAgoString(from date: Date, to now: Date = .now) -> String {
        let diff = now.timeIntervalSince(date)
        if diff <= 0 { return "just now" }
        let totalMinutes = Int(diff / 60)
        let days = totalMinutes / (24 * 60)
        let hours = (totalMinutes % (24 * 60)) / 60
        let minutes = totalMinutes % 60

        if days > 0 {
            if hours > 0 {
                return "\(days) days, \(hours) hrs ago"
            } else {
                return "\(days) days ago"
            }
        } else if hours > 0 {
            return "\(hours) hrs, \(minutes) mins ago"
        } else {
            return "\(max(1, minutes)) mins ago"
        }
    }

    public static func standardDateString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "MMM d 'at' h:mm a"
        return formatter.string(from: date)
    }
}

// MARK: - Ring Gauge View (Matching design.png)
struct RingGaugeView: View {
    let percent: Double // 0 to 100
    let size: CGFloat
    var lineWidth: CGFloat = 10
    var label: String = "Available"
    var isRemaining: Bool = true

    private var tintGradient: LinearGradient {
        let rem = isRemaining ? percent : (100 - percent)
        if rem <= 10 {
            return LinearGradient(
                colors: [Color(red: 1.00, green: 0.15, blue: 0.40), Color(red: 0.90, green: 0.05, blue: 0.30)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else if rem <= 25 {
            return LinearGradient(
                colors: [Color(red: 1.00, green: 0.60, blue: 0.15), Color(red: 0.95, green: 0.45, blue: 0.15)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            return LinearGradient(
                colors: [Color(red: 0.15, green: 0.50, blue: 1.00), Color(red: 0.30, green: 0.70, blue: 1.00)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private var tintColor: Color {
        let rem = isRemaining ? percent : (100 - percent)
        if rem <= 10 {
            return Color(red: 1.00, green: 0.15, blue: 0.40)
        } else if rem <= 25 {
            return Color(red: 1.00, green: 0.60, blue: 0.15)
        } else {
            return Color(red: 0.15, green: 0.50, blue: 1.00)
        }
    }

    var body: some View {
        ZStack {
            // Track
            Circle()
                .stroke(Color.primary.opacity(0.06), lineWidth: lineWidth)

            // Progress Arc
            Circle()
                .trim(from: 0, to: min(max(percent / 100.0, 0.001), 1.0))
                .stroke(
                    tintGradient,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .shadow(color: tintColor.opacity(0.35), radius: 5, x: 0, y: 0)

            // Inner Hero Text
            VStack(spacing: -1) {
                Text("\(Int(percent.rounded()))%")
                    .font(.system(size: size * 0.30, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.primary)
                    .monospacedDigit()
                    .contentTransition(.numericText())

                Text(label)
                    .font(.system(size: size * 0.13, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Status Pill
struct StatusPill: View {
    let text: String
    var icon: String? = nil
    var color: Color = .blue
    var font: Font = .system(size: 10, weight: .bold)

    var body: some View {
        HStack(spacing: 3) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 9, weight: .bold))
            }
            Text(text)
                .font(font)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3.5)
        .background(color.opacity(0.12), in: Capsule())
        .overlay(
            Capsule()
                .strokeBorder(color.opacity(0.20), lineWidth: 0.8)
        )
        .foregroundStyle(color)
    }
}

// MARK: - Freshness Indicator Dot
struct FreshnessDotView: View {
    let date: Date?

    private var isFresh: Bool {
        guard let date else { return false }
        return Date.now.timeIntervalSince(date) < 1800 // 30 mins
    }

    var body: some View {
        Circle()
            .fill(isFresh ? Color(red: 0.95, green: 0.55, blue: 0.10) : Color.orange)
            .frame(width: 7, height: 7)
    }
}
