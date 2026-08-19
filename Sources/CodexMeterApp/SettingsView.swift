import AppKit
import CodexMeterCore
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: DashboardModel

    var body: some View {
        TabView {
            generalTab
                .tabItem {
                    Label("General", systemImage: "gearshape")
                }

            notificationsTab
                .tabItem {
                    Label("Notifications", systemImage: "bell.badge")
                }

            aboutTab
                .tabItem {
                    Label("About", systemImage: "info.circle")
                }
        }
        .frame(width: 500, height: 380)
    }

    // MARK: - General Tab
    private var generalTab: some View {
        Form {
            Section("Menu Bar Appearance") {
                Picker("Display Format", selection: $model.menuBarDisplayMode) {
                    ForEach(MenuBarDisplayMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .onChange(of: model.menuBarDisplayMode) { _, _ in model.saveSettings() }

                Picker("Metric Preference", selection: $model.metricDisplayMode) {
                    ForEach(MetricDisplayMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .onChange(of: model.metricDisplayMode) { _, _ in model.saveSettings() }
            }

            Section("Auto Refresh") {
                Picker("Background Check Interval", selection: $model.refreshInterval) {
                    ForEach(RefreshIntervalOption.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .onChange(of: model.refreshInterval) { _, _ in model.saveSettings() }
            }

            Section("Local Storage") {
                LabeledContent("Sessions Path") {
                    Text("~/.codex/sessions")
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Text("Status")
                    Spacer()
                    if model.sessionFilesCount > 0 {
                        StatusPill(
                            text: "\(model.sessionFilesCount) log files indexed",
                            icon: "checkmark.circle.fill",
                            color: .green,
                            font: .caption2.weight(.medium)
                        )
                    } else {
                        StatusPill(
                            text: "No session logs found",
                            icon: "exclamationmark.circle.fill",
                            color: .orange,
                            font: .caption2.weight(.medium)
                        )
                    }
                }

                Button("Open Sessions Folder in Finder") {
                    model.openSessionsDirectory()
                }
                .buttonStyle(.link)
                .font(.caption)
            }
        }
        .formStyle(.grouped)
        .padding()
    }

    // MARK: - Notifications Tab
    private var notificationsTab: some View {
        Form {
            Section("Master Switch") {
                Toggle("Enable macOS Local Notifications", isOn: Binding(
                    get: { model.notificationsEnabled },
                    set: { value in Task { await model.setNotifications(value) } }
                ))
            }

            Section("Quota Reset Reminders") {
                Toggle("Remind 1 hour before reset", isOn: $model.notify1HourBefore)
                    .disabled(!model.notificationsEnabled)
                    .onChange(of: model.notify1HourBefore) { _, _ in model.saveSettings() }

                Toggle("Remind 15 minutes before reset", isOn: $model.notify15MinBefore)
                    .disabled(!model.notificationsEnabled)
                    .onChange(of: model.notify15MinBefore) { _, _ in model.saveSettings() }
            }

            Section("Global Forecast Alerts") {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("24h Probability Threshold")
                        Spacer()
                        StatusPill(
                            text: "\(model.forecastThreshold)%",
                            color: CodexTheme.probabilityColor(for: model.forecastThreshold),
                            font: .caption.bold()
                        )
                    }

                    Slider(
                        value: Binding(
                            get: { Double(model.forecastThreshold) },
                            set: { model.forecastThreshold = Int($0) }
                        ),
                        in: 20...90,
                        step: 5
                    )
                    .disabled(!model.notificationsEnabled)
                    .onChange(of: model.forecastThreshold) { _, _ in model.saveSettings() }

                    Text("Sends a notification when the predicted 24h reset chance on codex-reset.com reaches or exceeds \(model.forecastThreshold)%.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Toggle("Alert immediately on official reset signals", isOn: $model.notifyOfficialSignal)
                    .disabled(!model.notificationsEnabled)
                    .onChange(of: model.notifyOfficialSignal) { _, _ in model.saveSettings() }
            }
        }
        .formStyle(.grouped)
        .padding()
    }

    // MARK: - About Tab
    private var aboutTab: some View {
        VStack(spacing: 16) {
            Spacer()

            HStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(CodexTheme.primaryGradient)
                        .frame(width: 64, height: 64)
                        .shadow(color: Color.blue.opacity(0.3), radius: 8, x: 0, y: 4)

                    Image(systemName: "gauge.with.needle.fill")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Codex Meter")
                        .font(.title2.bold())
                    Text("Version 0.1.0 · macOS 14+")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "lock.shield.fill")
                        .foregroundStyle(.green)
                    Text("100% Local & Private")
                        .font(.caption.weight(.medium))
                }

                Text("Your personal quota usage is parsed entirely locally from ~/.codex/sessions. Global forecast estimates are fetched from the public codex-reset.com API.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .padding(.horizontal, 24)

            HStack(spacing: 16) {
                Button {
                    model.openCodexReset()
                } label: {
                    Label("codex-reset.com", systemImage: "globe")
                }

                Button {
                    if let url = URL(string: "https://github.com/datafibers/codex_meter") {
                        NSWorkspace.shared.open(url)
                    }
                } label: {
                    Label("GitHub Repo", systemImage: "link")
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)

            Spacer()
        }
        .padding()
    }
}
