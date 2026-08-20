import AppKit
import CodexMeterCore
import OSLog
import SwiftUI
import WidgetKit

struct CodexMeterEntry: TimelineEntry {
    let date: Date
    let snapshot: DashboardSnapshot?
}

struct CodexMeterProvider: TimelineProvider {
    private let logger = Logger(subsystem: "com.willdu.CodexMeter.Widget", category: "snapshot")

    func placeholder(in context: Context) -> CodexMeterEntry {
        CodexMeterEntry(date: .now, snapshot: PreviewData.snapshot)
    }

    func getSnapshot(in context: Context, completion: @escaping (CodexMeterEntry) -> Void) {
        completion(CodexMeterEntry(date: .now, snapshot: load() ?? PreviewData.snapshot))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CodexMeterEntry>) -> Void) {
        let entry = CodexMeterEntry(date: .now, snapshot: load())
        completion(Timeline(entries: [entry], policy: .after(.now.addingTimeInterval(15 * 60))))
    }

    private func load() -> DashboardSnapshot? {
        guard let store = SharedSnapshotStore.appGroupStore() else {
            logger.error("Unable to resolve the shared snapshot store")
            return nil
        }

        do {
            let snapshot = try store.load()
            logger.info("Loaded snapshot from \(store.directory.path, privacy: .public)")
            return snapshot
        } catch {
            logger.error("Failed to load snapshot from \(store.directory.path, privacy: .public): \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }
}

struct CodexMeterWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: CodexMeterEntry

    var body: some View {
        if let snapshot = entry.snapshot {
            switch family {
            case .systemSmall:
                SmallWidget(snapshot: snapshot)
            case .systemMedium:
                MediumWidget(snapshot: snapshot)
            case .systemLarge:
                LargeWidget(snapshot: snapshot)
            default:
                MediumWidget(snapshot: snapshot)
            }
        } else {
            ContentUnavailableView("Open Codex Meter", systemImage: "gauge.with.dots.needle.50percent")
                .containerBackground(.fill.tertiary, for: .widget)
        }
    }
}

// MARK: - Small Widget
private struct SmallWidget: View {
    let snapshot: DashboardSnapshot

    var body: some View {
        Group {
            if let weekly = snapshot.usage?.weekly {
                WidgetGauge(window: weekly, size: 110)
            } else {
                VStack(spacing: 5) {
                    Image(systemName: "gauge.with.dots.needle.50percent")
                        .font(.title2)
                        .foregroundStyle(WidgetTheme.accent)
                Text("No Data Found")
                    .font(.caption.bold())
                    Text("Open the menu app to sync")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(for: .widget) {
            WidgetTheme.background
        }
    }
}

// MARK: - Medium Widget
private struct MediumWidget: View {
    let snapshot: DashboardSnapshot

    var body: some View {
        HStack(spacing: 14) {
            if let weekly = snapshot.usage?.weekly {
                WidgetGauge(window: weekly, size: 100)

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        WidgetBrandMark(size: 22, iconSize: 10)
                        Text("My Quota")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                        Spacer()
                        if let plan = snapshot.usage?.planType {
                            Text(plan.uppercased())
                                .font(.system(size: 7, weight: .bold))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .foregroundStyle(WidgetTheme.accent)
                                .background(WidgetTheme.accentSoft, in: Capsule())
                        }
                    }

                    detailRow(icon: "arrow.counterclockwise", title: "Weekly reset", value: weekly.resetsAt.formatted(.relative(presentation: .named)))

                    if let fiveHour = snapshot.usage?.fiveHour {
                        detailRow(icon: "chart.bar.fill", title: "5h usage", value: "\(Int(fiveHour.effectiveUsedPercent.rounded()))%")
                    }

                    if let forecast = snapshot.forecast {
                        detailRow(icon: "sparkles", title: "Reset chance", value: "\(forecast.probability24h)% · 24h")
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            } else {
                ContentUnavailableView("Open Codex Meter", systemImage: "gauge.with.dots.needle.50percent")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(for: .widget) {
            WidgetTheme.background
        }
    }

    private func detailRow(icon: String, title: String, value: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(WidgetTheme.accent)
                .frame(width: 18, height: 18)
                .background(WidgetTheme.accentSoft, in: RoundedRectangle(cornerRadius: 5, style: .continuous))

            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.system(size: 8, weight: .medium))
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .lineLimit(1)
            }
        }
    }
}

// MARK: - Large Widget
private struct LargeWidget: View {
    let snapshot: DashboardSnapshot

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                HStack(spacing: 8) {
                    WidgetBrandMark(size: 28, iconSize: 13)
                    Text("Codex Meter")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                }

                Spacer()

                if let plan = snapshot.usage?.planType {
                    Text(plan.uppercased())
                        .font(.system(size: 9, weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(WidgetTheme.accentSoft, in: Capsule())
                        .foregroundStyle(WidgetTheme.accent)
                }
            }

            if let weekly = snapshot.usage?.weekly {
                VStack(alignment: .leading, spacing: 8) {
                    Label("My Subscription", systemImage: "person.crop.circle.fill")
                        .font(.system(size: 12, weight: .bold))

                    HStack(spacing: 13) {
                        WidgetGauge(window: weekly, size: 104)

                        VStack(spacing: 7) {
                            metricTile(
                                icon: "calendar",
                                title: "Quota Reset",
                                value: weekly.resetsAt.formatted(.relative(presentation: .named)),
                                detail: weekly.resetsAt.formatted(.dateTime.month(.abbreviated).day().hour().minute()),
                                color: WidgetTheme.accent
                            )

                            if let fiveHour = snapshot.usage?.fiveHour {
                                metricTile(
                                    icon: "chart.bar.fill",
                                    title: "5h Rolling Limit",
                                    value: "\(Int(fiveHour.effectiveUsedPercent.rounded()))% Used",
                                    detail: "Resets \(fiveHour.resetsAt.formatted(.relative(presentation: .named)))",
                                    color: .green
                                )
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(11)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(WidgetTheme.card, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .stroke(WidgetTheme.border, lineWidth: 0.7)
                }
            }

            if let forecast = snapshot.forecast {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Label("Global Reset Forecast", systemImage: "sparkles")
                            .font(.caption.bold())
                            .foregroundStyle(WidgetTheme.violet)
                        Spacer()
                        Text("Confidence: \(forecast.confidence)")
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                    }

                    HStack(spacing: 8) {
                        probabilityTile(title: "24H CHANCE", percent: forecast.probability24h)
                        probabilityTile(title: "48H CHANCE", percent: forecast.probability48h)
                    }

                    HStack(spacing: 12) {
                        if let last = forecast.lastResetAt {
                            VStack(alignment: .leading, spacing: 1) {
                                Text("LAST GLOBAL RESET").font(.system(size: 8, weight: .bold)).foregroundStyle(.secondary)
                                Text(last, style: .relative).font(.system(size: 11, weight: .semibold, design: .rounded))
                            }
                        }
                        Spacer()
                        if let next = forecast.estimatedNextResetAt {
                            VStack(alignment: .trailing, spacing: 1) {
                                Text("ESTIMATED NEXT").font(.system(size: 8, weight: .bold)).foregroundStyle(.secondary)
                                Text(next, style: .relative).font(.system(size: 11, weight: .semibold, design: .rounded)).foregroundStyle(WidgetTheme.violet)
                            }
                        }
                    }

                    if let signal = forecast.officialSignal {
                        HStack(spacing: 4) {
                            Image(systemName: "bell.badge.fill").font(.system(size: 9)).foregroundStyle(.orange)
                            Text(signal).font(.system(size: 9)).foregroundStyle(.orange).lineLimit(1)
                        }
                    }
                }
                .padding(11)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(WidgetTheme.card, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .stroke(WidgetTheme.border, lineWidth: 0.7)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(for: .widget) {
            WidgetTheme.background
        }
    }

    private func metricTile(icon: String, title: String, value: String, detail: String, color: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 32, height: 32)
                .background(color.opacity(0.11), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(color)
                    .lineLimit(1)
                Text(detail)
                    .font(.system(size: 8))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.primary.opacity(0.028), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func probabilityTile(title: String, percent: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(percent)%")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(probabilityColor(percent))
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.08))
                    Capsule()
                        .fill(probabilityColor(percent))
                        .frame(width: geo.size.width * CGFloat(min(max(percent, 0), 100)) / 100.0)
                }
            }
            .frame(height: 5)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity)
        .background(Color.primary.opacity(0.03), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func probabilityColor(_ percent: Int) -> Color {
        if percent >= 60 { return .red }
        if percent >= 30 { return .orange }
        return WidgetTheme.violet
    }
}

// MARK: - Shared Widget Styling
private enum WidgetTheme {
    static let accent = Color(red: 0.15, green: 0.45, blue: 0.95)
    static let accentSoft = Color(red: 0.15, green: 0.45, blue: 0.95).opacity(0.12)
    static let cyan = Color(red: 0.14, green: 0.72, blue: 0.88)
    static let violet = Color(red: 0.45, green: 0.35, blue: 0.95)
    static let card = Color.primary.opacity(0.038)
    static let border = Color.primary.opacity(0.07)
    static let background = LinearGradient(
        colors: [
            Color(nsColor: .windowBackgroundColor),
            Color(nsColor: .windowBackgroundColor),
            accent.opacity(0.055),
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

private struct WidgetBrandMark: View {
    let size: CGFloat
    let iconSize: CGFloat

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [WidgetTheme.accent, WidgetTheme.violet],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Image(systemName: "gauge.with.needle.fill")
                .font(.system(size: iconSize, weight: .bold))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
        .shadow(color: WidgetTheme.accent.opacity(0.22), radius: 2, y: 1)
    }
}

// MARK: - Reusable Widget Gauge
private struct WidgetGauge: View {
    let window: UsageWindow
    let size: CGFloat

    private var tint: Color {
        if window.remainingPercent <= 10 { return .red }
        if window.remainingPercent <= 25 { return .orange }
        if window.remainingPercent <= 50 { return WidgetTheme.accent }
        return WidgetTheme.cyan
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.primary.opacity(0.10), lineWidth: 7)

            Circle()
                .trim(from: 0, to: min(max(window.effectiveUsedPercent / 100, 0.01), 1))
                .stroke(
                    LinearGradient(
                        colors: [tint.opacity(0.6), tint],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(lineWidth: 7, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))

            VStack(spacing: -1) {
                Text("\(Int(window.remainingPercent.rounded()))%")
                    .font(.system(size: size * 0.26, weight: .bold, design: .rounded))
                    .monospacedDigit()
                Text("Available")
                    .font(.system(size: size * 0.12, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Widget Bundle & Main
@main
struct CodexMeterWidgetBundle: WidgetBundle {
    var body: some Widget {
        CodexMeterWidget()
    }
}

struct CodexMeterWidget: Widget {
    let kind = "CodexMeterWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CodexMeterProvider()) { entry in
            CodexMeterWidgetView(entry: entry)
        }
        .configurationDisplayName("Codex Meter")
        .description("Track your personal quota and global reset forecast in real-time.")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .systemLarge
        ])
        .containerBackgroundRemovable(false)
    }
}

// MARK: - Preview Data
private enum PreviewData {
    static let snapshot = DashboardSnapshot(
        usage: UsageSnapshot(
            capturedAt: .now,
            planType: "pro",
            windows: [
                UsageWindow(usedPercent: 28, windowMinutes: 10_080, resetsAt: .now.addingTimeInterval(86_400 * 2.5)),
                UsageWindow(usedPercent: 45, windowMinutes: 300, resetsAt: .now.addingTimeInterval(3600 * 2))
            ],
            hasCredits: true,
            creditBalance: "$15.00"
        ),
        forecast: ForecastSnapshot(
            updatedAt: .now,
            probability24h: 35,
            probability48h: 65,
            confidence: "medium",
            confidenceNote: nil,
            lastResetAt: .now.addingTimeInterval(-86_400 * 4.2),
            ageDays: 4.2,
            officialSignal: nil,
            peakWindowLabel: "11 PM – 2 AM",
            peakWindowTimezone: "UTC",
            modelVersion: "rate-v3",
            baseDailyRate: 0.294
        )
    )
}
