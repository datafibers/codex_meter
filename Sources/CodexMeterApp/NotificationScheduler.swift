import CodexMeterCore
import Foundation
import UserNotifications

enum NotificationScheduler {
    static func update(
        previous: DashboardSnapshot,
        current: DashboardSnapshot,
        forecastThreshold: Int
    ) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [
            "weekly-reset-1h",
            "weekly-reset-15m",
            "five-hour-reset-1h",
            "five-hour-reset-15m"
        ])

        let notify1Hour = UserDefaults.standard.object(forKey: "notify1HourBefore") as? Bool ?? true
        let notify15Min = UserDefaults.standard.object(forKey: "notify15MinBefore") as? Bool ?? false
        let notifyOfficial = UserDefaults.standard.object(forKey: "notifyOfficialSignal") as? Bool ?? true

        if let weekly = current.usage?.weekly {
            if notify1Hour {
                await scheduleReset(window: weekly, leadMinutes: 60, title: "Codex Weekly Quota Resets in 1 Hour", id: "weekly-reset-1h", center: center)
            }
            if notify15Min {
                await scheduleReset(window: weekly, leadMinutes: 15, title: "Codex Weekly Quota Resets in 15 Minutes", id: "weekly-reset-15m", center: center)
            }
        }

        if let fiveHour = current.usage?.fiveHour {
            if notify1Hour {
                await scheduleReset(window: fiveHour, leadMinutes: 60, title: "Codex 5h Quota Resets in 1 Hour", id: "five-hour-reset-1h", center: center)
            }
            if notify15Min {
                await scheduleReset(window: fiveHour, leadMinutes: 15, title: "Codex 5h Quota Resets in 15 Minutes", id: "five-hour-reset-15m", center: center)
            }
        }

        if let currentForecast = current.forecast,
           currentForecast.probability24h >= forecastThreshold,
           (previous.forecast?.probability24h ?? 0) < forecastThreshold {
            let content = UNMutableNotificationContent()
            content.title = "Codex Global Reset Probability Rising"
            content.body = "24h probability increased to \(currentForecast.probability24h)% (Confidence: \(currentForecast.confidence))"
            content.sound = .default
            let request = UNNotificationRequest(
                identifier: "forecast-threshold-\(currentForecast.updatedAt.timeIntervalSince1970)",
                content: content,
                trigger: nil
            )
            try? await center.add(request)
        }

        if notifyOfficial,
           let signal = current.forecast?.officialSignal,
           signal != previous.forecast?.officialSignal {
            let content = UNMutableNotificationContent()
            content.title = "Official Codex Reset Signal Detected"
            content.body = signal
            content.sound = .default
            try? await center.add(UNNotificationRequest(
                identifier: "official-signal-\(current.forecast?.updatedAt.timeIntervalSince1970 ?? 0)",
                content: content,
                trigger: nil
            ))
        }
    }

    private static func scheduleReset(
        window: UsageWindow,
        leadMinutes: Int,
        title: String,
        id: String,
        center: UNUserNotificationCenter
    ) async {
        let fireDate = window.resetsAt.addingTimeInterval(-Double(leadMinutes * 60))
        guard fireDate > .now else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = "\(leadMinutes) minutes remaining. Current available: \(Int(window.remainingPercent.rounded()))%."
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: fireDate.timeIntervalSinceNow,
            repeats: false
        )
        try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
}
