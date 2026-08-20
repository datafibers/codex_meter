import AppKit
import CodexMeterCore
import Foundation
import UserNotifications
import WidgetKit

public enum MenuBarDisplayMode: String, CaseIterable, Identifiable {
    case percentageAndIcon = "percentage_and_icon"
    case percentageOnly = "percentage_only"
    case iconOnly = "icon_only"

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .percentageAndIcon: "Percentage and Icon"
        case .percentageOnly: "Percentage Only"
        case .iconOnly: "Icon Only"
        }
    }
}

public enum MetricDisplayMode: String, CaseIterable, Identifiable {
    case remaining = "remaining"
    case used = "used"

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .remaining: "Show Available (%)"
        case .used: "Show Used (%)"
        }
    }
}

public enum RefreshIntervalOption: Int, CaseIterable, Identifiable {
    case fiveMinutes = 300
    case fifteenMinutes = 900
    case thirtyMinutes = 1800
    case oneHour = 3600

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .fiveMinutes: "5 Minutes"
        case .fifteenMinutes: "15 Minutes"
        case .thirtyMinutes: "30 Minutes"
        case .oneHour: "1 Hour"
        }
    }
}

@MainActor
final class DashboardModel: ObservableObject {
    static let shared = DashboardModel()

    @Published private(set) var snapshot = DashboardSnapshot(usage: nil, forecast: nil)
    @Published private(set) var errorMessage: String?
    @Published private(set) var isRefreshing = false
    @Published private(set) var lastRefreshedAt: Date?
    @Published private(set) var sessionFilesCount: Int = 0

    // Settings
    @Published var notificationsEnabled: Bool = UserDefaults.standard.bool(forKey: "notificationsEnabled")
    @Published var notify1HourBefore: Bool = UserDefaults.standard.object(forKey: "notify1HourBefore") as? Bool ?? true
    @Published var notify15MinBefore: Bool = UserDefaults.standard.object(forKey: "notify15MinBefore") as? Bool ?? false
    @Published var notifyOfficialSignal: Bool = UserDefaults.standard.object(forKey: "notifyOfficialSignal") as? Bool ?? true
    @Published var forecastThreshold: Int = {
        let saved = UserDefaults.standard.integer(forKey: "forecastThreshold")
        return saved == 0 ? 60 : saved
    }()

    @Published var menuBarDisplayMode: MenuBarDisplayMode = {
        if let raw = UserDefaults.standard.string(forKey: "menuBarDisplayMode"),
           let mode = MenuBarDisplayMode(rawValue: raw) {
            return mode
        }
        return .percentageAndIcon
    }()

    @Published var metricDisplayMode: MetricDisplayMode = {
        if let raw = UserDefaults.standard.string(forKey: "metricDisplayMode"),
           let mode = MetricDisplayMode(rawValue: raw) {
            return mode
        }
        return .remaining
    }()

    @Published var refreshInterval: RefreshIntervalOption = {
        let saved = UserDefaults.standard.integer(forKey: "refreshInterval")
        return RefreshIntervalOption(rawValue: saved) ?? .fifteenMinutes
    }()

    private let usageReader = CodexUsageReader()
    private let forecastClient = ForecastClient()
    private var refreshTask: Task<Void, Never>?
    private var started = false

    var menuBarLabel: String {
        switch menuBarDisplayMode {
        case .iconOnly:
            return ""
        case .percentageOnly, .percentageAndIcon:
            guard let weekly = snapshot.usage?.weekly else { return "Codex" }
            let percent = metricDisplayMode == .remaining ? weekly.remainingPercent : weekly.effectiveUsedPercent
            return "\(Int(percent.rounded()))%"
        }
    }

    var menuBarIcon: String {
        guard let weekly = snapshot.usage?.weekly else {
            return "gauge.with.needle"
        }
        if weekly.remainingPercent <= 10 {
            return "exclamationmark.triangle.fill"
        } else if weekly.remainingPercent <= 25 {
            return "gauge.with.needle.fill"
        } else {
            return "gauge.with.needle"
        }
    }

    func start() async {
        guard !started else { return }
        started = true
        checkSessionsDirectory()
        if notificationsEnabled { await requestNotificationPermission() }
        await refresh()
        schedulePeriodicRefresh()
    }

    func schedulePeriodicRefresh() {
        refreshTask?.cancel()
        refreshTask = Task { [weak self] in
            while !Task.isCancelled {
                let interval = self?.refreshInterval.rawValue ?? 900
                try? await Task.sleep(for: .seconds(interval))
                await self?.refresh()
            }
        }
    }

    func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer {
            isRefreshing = false
            lastRefreshedAt = .now
        }

        let oldSnapshot = snapshot
        let usage: UsageSnapshot?
        do {
            let sessions = FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent(".codex/sessions", isDirectory: true)
            checkSessionsDirectory()
            usage = try usageReader.latest(in: sessions)
        } catch {
            usage = oldSnapshot.usage
            errorMessage = error.localizedDescription
        }

        let forecast: ForecastSnapshot?
        do {
            forecast = try await forecastClient.fetch()
        } catch {
            forecast = oldSnapshot.forecast
            if usage == nil { errorMessage = error.localizedDescription }
        }

        let updated = DashboardSnapshot(usage: usage, forecast: forecast)
        snapshot = updated
        if usage != nil || forecast != nil { errorMessage = nil }
        try? SharedSnapshotStore.appGroupStore()?.save(updated)
        WidgetCenter.shared.reloadAllTimelines()

        if notificationsEnabled {
            await NotificationScheduler.update(
                previous: oldSnapshot,
                current: updated,
                forecastThreshold: forecastThreshold
            )
        }
    }

    func checkSessionsDirectory() {
        let sessions = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".codex/sessions", isDirectory: true)
        guard let enumerator = FileManager.default.enumerator(
            at: sessions,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else {
            sessionFilesCount = 0
            return
        }

        var count = 0
        for case let fileURL as URL in enumerator {
            if fileURL.pathExtension == "jsonl" {
                count += 1
            }
        }
        sessionFilesCount = count
    }

    func setNotifications(_ enabled: Bool) async {
        notificationsEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: "notificationsEnabled")
        if enabled {
            await requestNotificationPermission()
            await NotificationScheduler.update(
                previous: DashboardSnapshot(usage: nil, forecast: nil),
                current: snapshot,
                forecastThreshold: forecastThreshold
            )
        } else {
            UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        }
    }

    func saveSettings() {
        UserDefaults.standard.set(forecastThreshold, forKey: "forecastThreshold")
        UserDefaults.standard.set(notify1HourBefore, forKey: "notify1HourBefore")
        UserDefaults.standard.set(notify15MinBefore, forKey: "notify15MinBefore")
        UserDefaults.standard.set(notifyOfficialSignal, forKey: "notifyOfficialSignal")
        UserDefaults.standard.set(menuBarDisplayMode.rawValue, forKey: "menuBarDisplayMode")
        UserDefaults.standard.set(metricDisplayMode.rawValue, forKey: "metricDisplayMode")
        UserDefaults.standard.set(refreshInterval.rawValue, forKey: "refreshInterval")
        schedulePeriodicRefresh()
    }

    func openCodexReset() {
        NSWorkspace.shared.open(URL(string: "https://codex-reset.com/")!)
    }

    func openSessionsDirectory() {
        let sessions = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".codex/sessions", isDirectory: true)
        NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: sessions.path)
    }

    func copySummaryToClipboard() {
        var lines: [String] = ["📊 Codex Meter Summary"]
        if let weekly = snapshot.usage?.weekly {
            lines.append("• Weekly Quota: \(Int(weekly.effectiveUsedPercent.rounded()))% Used (\(Int(weekly.remainingPercent.rounded()))% Available)")
            lines.append("• Quota Reset: \(weekly.resetsAt.formatted(date: .abbreviated, time: .shortened))")
        }
        if let fiveHour = snapshot.usage?.fiveHour {
            lines.append("• 5h Limit: \(Int(fiveHour.effectiveUsedPercent.rounded()))% Used")
        }
        if let forecast = snapshot.forecast {
            lines.append("• 24h Reset Chance: \(forecast.probability24h)%")
            lines.append("• 48h Reset Chance: \(forecast.probability48h)%")
            if let est = forecast.estimatedNextResetAt {
                lines.append("• Next Reset Forecast: \(est.formatted(date: .abbreviated, time: .shortened))")
            }
        }
        let text = lines.joined(separator: "\n")
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    private func requestNotificationPermission() async {
        _ = try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound])
    }
}
