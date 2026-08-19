import AppKit
import SwiftUI
import UserNotifications

@main
struct CodexMeterApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var model = DashboardModel.shared

    var body: some Scene {
        MenuBarExtra {
            DashboardMenuView()
                .environmentObject(model)
                .task { await model.start() }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: model.menuBarIcon)
                if !model.menuBarLabel.isEmpty {
                    Text(model.menuBarLabel)
                }
            }
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
                .environmentObject(model)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        UNUserNotificationCenter.current().delegate = self
        Task { await DashboardModel.shared.start() }
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
