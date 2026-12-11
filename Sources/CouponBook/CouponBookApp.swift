import AppKit
import CouponBookCore
import SwiftUI
@preconcurrency import UserNotifications

@main
struct CouponBookApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @LocalState private var model = AppModel()

    static let locale = Locale(identifier: "zh_CN")

    var body: some Scene {
        Window("Coupon Book", id: AppModel.mainWindowID) {
            RootView()
                .environment(model)
                .environment(\.locale, Self.locale)
                .frame(minWidth: 900, minHeight: 600)
        }
        .defaultSize(width: 1180, height: 760)
        .commands { AppCommands(model: model) }

        Settings {
            SettingsView()
                .environment(model)
                .environment(\.locale, Self.locale)
        }

        MenuBarExtra(isInserted: $model.showMenuBarExtra) {
            MenuBarView()
                .environment(model)
                .environment(\.locale, Self.locale)
        } label: {
            Image(systemName: "creditcard.fill")
        }
        .menuBarExtraStyle(.window)
    }
}

struct AppCommands: Commands {
    let model: AppModel
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("添加卡片…") {
                openWindow(id: AppModel.mainWindowID)
                model.activeSheet = .addCard
            }
            .keyboardShortcut("n")
        }
        CommandGroup(replacing: .importExport) {
            Button("导入数据…") { model.importData() }
            Button("导出数据…") { model.exportData() }
                .keyboardShortcut("e", modifiers: [.command, .shift])
        }
        CommandMenu("前往") {
            Button("概览") { show(.dashboard) }
                .keyboardShortcut("1")
            Button("按类别") { show(.categories) }
                .keyboardShortcut("2")
            Button("年度统计") { show(.stats) }
                .keyboardShortcut("3")
            Divider()
            Button("刷新") { model.refreshNow() }
                .keyboardShortcut("r")
        }
    }

    private func show(_ item: SidebarItem) {
        openWindow(id: AppModel.mainWindowID)
        model.selection = item
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        if NotificationScheduler.isAvailable {
            UNUserNotificationCenter.current().delegate = self
        } else {
            // Running the bare executable (`swift run`): make it a regular foreground app.
            NSApp.setActivationPolicy(.regular)
            NSApp.activate()
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        await MainActor.run { NSApp.activate() }
    }
}
