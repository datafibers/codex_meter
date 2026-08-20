import AppKit
import CodexMeterCore
import SwiftUI

struct DashboardMenuView: View {
    @EnvironmentObject private var model: DashboardModel
    @State private var isSpinning = false
    @State private var copiedFeedback = false

    var body: some View {
        VStack(spacing: 12) {
            // Window Traffic Lights
            HStack(spacing: 6) {
                Circle().fill(Color(red: 1.00, green: 0.38, blue: 0.35)).frame(width: 10, height: 10)
                Circle().fill(Color(red: 1.00, green: 0.78, blue: 0.25)).frame(width: 10, height: 10)
                Circle().fill(Color(red: 0.30, green: 0.85, blue: 0.40)).frame(width: 10, height: 10)
                Spacer()
            }
            .padding(.horizontal, 2)
            .padding(.top, 2)

            header

            if let usage = model.snapshot.usage {
                SubscriptionUsageCard(usage: usage)
            } else {
                EmptyCard(
                    title: "No Local Usage Found",
                    message: model.sessionFilesCount > 0
                        ? "Found sessions in ~/.codex/sessions, but no rate_limits recorded yet. Run a prompt in Codex and click Refresh."
                        : "No logs found in ~/.codex/sessions. Launch Codex CLI or VSCode extension and run a session.",
                    icon: "sparkles.rectangle.stack",
                    actionTitle: "Open Sessions in Finder",
                    action: { model.openSessionsDirectory() }
                )
            }

            if let forecast = model.snapshot.forecast {
                GlobalResetCard(forecast: forecast)
            } else {
                EmptyCard(
                    title: "Forecast Service Unavailable",
                    message: "Unable to connect to codex-reset.com. Please check your internet connection.",
                    icon: "wifi.exclamationmark",
                    actionTitle: "Retry Connection",
                    action: { Task { await model.refresh() } }
                )
            }

            if let error = model.errorMessage {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                    Text(error)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Spacer()
                }
                .padding(.horizontal, 4)
            }

            footer
        }
        .padding(14)
        .frame(width: 420)
        .background {
            VisualEffectBackground()
        }
    }

    // MARK: - Header
    private var header: some View {
        HStack(spacing: 9) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.20, green: 0.50, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.95)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 32, height: 32)
                    .shadow(color: Color.blue.opacity(0.35), radius: 4, x: 0, y: 2)

                Image(systemName: "gauge.with.needle.fill")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
            }

            Text("Codex Meter")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            if let plan = model.snapshot.usage?.planType {
                Text(plan.uppercased())
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(red: 0.15, green: 0.45, blue: 0.95))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color(red: 0.92, green: 0.95, blue: 1.00), in: Capsule())
            }

            Spacer()

            // Header Action Buttons
            HStack(spacing: 6) {
                if model.isRefreshing {
                    ProgressView()
                        .controlSize(.small)
                        .scaleEffect(0.75)
                }

                Button {
                    Task {
                        withAnimation(.linear(duration: 0.8)) { isSpinning = true }
                        await model.refresh()
                        withAnimation(.easeOut(duration: 0.3)) { isSpinning = false }
                    }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.primary.opacity(0.85))
                        .rotationEffect(.degrees(isSpinning ? 360 : 0))
                        .frame(width: 28, height: 28)
                        .background(Color.primary.opacity(0.05), in: Circle())
                        .overlay(Circle().strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.8))
                }
                .buttonStyle(.plain)
                .help("Refresh")

                Menu {
                    Button {
                        model.copySummaryToClipboard()
                        copiedFeedback = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                            copiedFeedback = false
                        }
                    } label: {
                        Label(copiedFeedback ? "Copied to Clipboard!" : "Copy Usage Summary", systemImage: copiedFeedback ? "checkmark" : "doc.on.doc")
                    }

                    Button {
                        model.openSessionsDirectory()
                    } label: {
                        Label("Open Sessions in Finder", systemImage: "folder")
                    }

                    Button {
                        model.openCodexReset()
                    } label: {
                        Label("Visit codex-reset.com", systemImage: "globe")
                    }

                    Divider()

                    SettingsLink {
                        Label("Preferences...", systemImage: "gearshape")
                    }

                    Divider()

                    Button(role: .destructive) {
                        NSApplication.shared.terminate(nil)
                    } label: {
                        Label("Quit Codex Meter", systemImage: "power")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.primary.opacity(0.85))
                        .frame(width: 28, height: 28)
                        .background(Color.primary.opacity(0.05), in: Circle())
                        .overlay(Circle().strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.8))
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .frame(width: 28, height: 28)
            }
        }
    }

    // MARK: - Footer
    private var footer: some View {
        HStack(spacing: 8) {
            Button {
                model.openCodexReset()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "globe")
                    Text("codex-reset.com")
                }
            }
            .buttonStyle(.plain)
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
            .onHover { inside in
                if inside { NSCursor.pointingHand.push() } else { NSCursor.pop() }
            }

            Spacer()

            if let lastTime = model.lastRefreshedAt {
                Text("Updated at \(lastTime.formatted(date: .omitted, time: .standard))")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }

            SettingsLink {
                Image(systemName: "gearshape")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .frame(width: 26, height: 26)
                    .background(Color.primary.opacity(0.05), in: Circle())
            }
            .buttonStyle(.plain)
            .help("Settings")

            Button {
                NSApplication.shared.terminate(nil)
            } label: {
                Image(systemName: "power")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .frame(width: 26, height: 26)
                    .background(Color.primary.opacity(0.05), in: Circle())
            }
            .buttonStyle(.plain)
            .help("Quit")
        }
        .padding(.horizontal, 2)
        .padding(.top, 2)
    }
}

// MARK: - Card 1: Subscription Usage (Matching design.png)
private struct SubscriptionUsageCard: View {
    @EnvironmentObject private var model: DashboardModel
    let usage: UsageSnapshot

    private var isRemainingMode: Bool {
        model.metricDisplayMode == .remaining
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Card Title
            Text("My Subscription")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.primary)

            if let weekly = usage.weekly {
                let displayPercent = isRemainingMode ? weekly.remainingPercent : weekly.effectiveUsedPercent

                HStack(spacing: 14) {
                    // Left: Large Donut Ring Gauge
                    RingGaugeView(
                        percent: displayPercent,
                        size: 104,
                        lineWidth: 9.5,
                        label: isRemainingMode ? "Available" : "Used",
                        isRemaining: isRemainingMode
                    )

                    // Right: Stacked 2 Metric Tiles
                    VStack(spacing: 8) {
                        // Tile 1: Quota Reset (Reset Countdown)
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 4) {
                                    Image(systemName: "arrow.counterclockwise")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(Color(red: 0.15, green: 0.45, blue: 0.95))
                                    Text("Quota Reset")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(Color(red: 0.35, green: 0.40, blue: 0.50))
                                }

                                Text(DateFormatHelper.countdownString(to: weekly.resetsAt))
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color(red: 0.15, green: 0.45, blue: 0.95))
                                    .lineLimit(1)

                                Text(DateFormatHelper.standardDateString(weekly.resetsAt))
                                    .font(.system(size: 11))
                                    .foregroundStyle(Color(red: 0.55, green: 0.60, blue: 0.70))
                                    .lineLimit(1)
                            }

                            Spacer()

                            // Calendar Icon Badge
                            ZStack {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(Color(red: 0.92, green: 0.95, blue: 1.00))
                                    .frame(width: 36, height: 36)

                                Image(systemName: "calendar")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(Color(red: 0.15, green: 0.45, blue: 0.95))
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.primary.opacity(0.03), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.05), lineWidth: 0.8)
                        )

                        // Tile 2: Cycle Usage / 5h Rolling Limit
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                if let fiveHour = usage.fiveHour {
                                    HStack(spacing: 4) {
                                        Image(systemName: "chart.bar.fill")
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundStyle(Color(red: 0.10, green: 0.75, blue: 0.45))
                                        Text("5h Rolling Limit")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(Color(red: 0.35, green: 0.40, blue: 0.50))
                                    }

                                    Text("\(Int(fiveHour.effectiveUsedPercent.rounded()))% Used")
                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                        .foregroundStyle(Color.primary)
                                        .lineLimit(1)

                                    Text("Resets in \(DateFormatHelper.countdownString(to: fiveHour.resetsAt))")
                                        .font(.system(size: 11))
                                        .foregroundStyle(Color(red: 0.55, green: 0.60, blue: 0.70))
                                        .lineLimit(1)
                                } else {
                                    HStack(spacing: 4) {
                                        Image(systemName: "chart.bar.fill")
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundStyle(Color(red: 0.10, green: 0.75, blue: 0.45))
                                        Text("Cycle Usage")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(Color(red: 0.35, green: 0.40, blue: 0.50))
                                    }

                                    Text("\(Int(weekly.effectiveUsedPercent.rounded()))% Used")
                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                        .foregroundStyle(Color.primary)
                                        .lineLimit(1)

                                    Text("Quota Healthy")
                                        .font(.system(size: 11))
                                        .foregroundStyle(Color(red: 0.55, green: 0.60, blue: 0.70))
                                        .lineLimit(1)
                                }
                            }

                            Spacer()

                            // Trend Icon Badge
                            ZStack {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(Color(red: 0.90, green: 0.98, blue: 0.93))
                                    .frame(width: 36, height: 36)

                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(Color(red: 0.10, green: 0.75, blue: 0.45))
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.primary.opacity(0.03), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.05), lineWidth: 0.8)
                        )
                    }
                }
            }

            // Sync Status Dot
            HStack(spacing: 6) {
                FreshnessDotView(date: usage.capturedAt)
                Text("Local data synced at \(usage.capturedAt.formatted(date: .omitted, time: .standard))")
                    .font(.system(size: 11))
                    .foregroundStyle(Color(red: 0.55, green: 0.60, blue: 0.70))
                Spacer()
            }
        }
        .codexCardStyle(cornerRadius: 16)
    }
}

// MARK: - Card 2: Global Reset Forecast (Matching design.png)
private struct GlobalResetCard: View {
    let forecast: ForecastSnapshot

    private var confidenceTitle: String {
        switch forecast.confidence.lowercased() {
        case "high": "High Confidence"
        case "medium": "Medium Confidence"
        case "low": "Low Confidence"
        default: forecast.confidence.capitalized
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header Row
            HStack {
                Text("Global Quota Forecast")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color(red: 0.58, green: 0.25, blue: 0.90))

                Spacer()

                // Star Confidence Pill
                HStack(spacing: 3) {
                    Image(systemName: "sparkle")
                        .font(.system(size: 9, weight: .bold))
                    Text(confidenceTitle)
                        .font(.system(size: 11, weight: .bold))
                }
                .foregroundStyle(Color(red: 0.95, green: 0.45, blue: 0.10))
                .padding(.horizontal, 9)
                .padding(.vertical, 3.5)
                .background(Color(red: 1.00, green: 0.96, blue: 0.92), in: Capsule())
            }

            // Hero Next Reset Highlight Box
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    HStack(spacing: 5) {
                        Image(systemName: "wand.and.stars")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Color(red: 0.58, green: 0.25, blue: 0.90))
                        Text("Estimated Next Global Reset")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color(red: 0.35, green: 0.40, blue: 0.50))
                    }

                    Spacer()

                    if let next = forecast.estimatedNextResetAt {
                        Text(DateFormatHelper.countdownString(to: next))
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.white)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3)
                            .background(Color(red: 0.60, green: 0.30, blue: 0.95), in: Capsule())
                    }
                }

                if let next = forecast.estimatedNextResetAt {
                    Text(DateFormatHelper.standardDateString(next))
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.primary)
                        .monospacedDigit()
                } else {
                    Text("No forecast available")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.tertiary)
                }

                if let last = forecast.lastResetAt {
                    Text("Last reset \(DateFormatHelper.timeAgoString(from: last)) (\(DateFormatHelper.standardDateString(last)))")
                        .font(.system(size: 11))
                        .foregroundStyle(Color(red: 0.55, green: 0.60, blue: 0.70))
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                LinearGradient(
                    colors: [Color(red: 0.98, green: 0.96, blue: 1.00), Color(red: 0.95, green: 0.91, blue: 0.99)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color(red: 0.85, green: 0.75, blue: 0.98).opacity(0.5), lineWidth: 0.8)
            )

            // Side-by-Side Probability Cards
            HStack(spacing: 10) {
                // 24h Card
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 5) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(Color(red: 0.92, green: 0.95, blue: 1.00))
                                .frame(width: 22, height: 22)

                            Image(systemName: "clock")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Color(red: 0.15, green: 0.45, blue: 0.95))
                        }

                        Text("24H Chance")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color(red: 0.35, green: 0.40, blue: 0.50))
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                            .layoutPriority(1)

                        Spacer(minLength: 2)

                        Text("\(forecast.probability24h)%")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(Color(red: 0.15, green: 0.45, blue: 0.95))
                            .monospacedDigit()
                    }

                    // Progress Bar
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.primary.opacity(0.06)).frame(height: 5)
                            Capsule()
                                .fill(Color(red: 0.15, green: 0.45, blue: 0.95))
                                .frame(width: max(5, geo.size.width * CGFloat(min(max(forecast.probability24h, 0), 100)) / 100.0), height: 5)
                        }
                    }
                    .frame(height: 5)
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 8)
                .background(Color.primary.opacity(0.03), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.05), lineWidth: 0.8)
                )

                // 48h Card
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 5) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(Color(red: 1.00, green: 0.96, blue: 0.92))
                                .frame(width: 22, height: 22)

                            Image(systemName: "clock")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Color(red: 0.95, green: 0.55, blue: 0.10))
                        }

                        Text("48H Chance")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color(red: 0.35, green: 0.40, blue: 0.50))
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                            .layoutPriority(1)

                        Spacer(minLength: 2)

                        Text("\(forecast.probability48h)%")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(Color(red: 0.95, green: 0.55, blue: 0.10))
                            .monospacedDigit()
                    }

                    // Progress Bar
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.primary.opacity(0.06)).frame(height: 5)
                            Capsule()
                                .fill(Color(red: 0.95, green: 0.55, blue: 0.10))
                                .frame(width: max(5, geo.size.width * CGFloat(min(max(forecast.probability48h, 0), 100)) / 100.0), height: 5)
                        }
                    }
                    .frame(height: 5)
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 8)
                .background(Color.primary.opacity(0.03), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.05), lineWidth: 0.8)
                )
            }
        }
        .codexCardStyle(cornerRadius: 16)
    }
}

// MARK: - Empty State Card
private struct EmptyCard: View {
    let title: String
    let message: String
    let icon: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.primary.opacity(0.06))
                        .frame(width: 36, height: 36)
                    Image(systemName: icon)
                        .font(.system(size: 16))
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                    Text(message)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
            }

            if let actionTitle, let action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(.caption2.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .codexCardStyle(cornerRadius: 16)
    }
}

// MARK: - Visual Effect Blur Background
private struct VisualEffectBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.blendingMode = .behindWindow
        view.state = .active
        view.material = .popover
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}
