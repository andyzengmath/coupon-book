import CouponBookCore
import Foundation
@preconcurrency import UserNotifications

enum NotificationAuth: Sendable, Equatable {
    case unavailable
    case notDetermined
    case denied
    case authorized

    var displayText: String {
        switch self {
        case .unavailable: return "不可用（请运行打包后的 Coupon Book.app）"
        case .notDetermined: return "尚未请求权限"
        case .denied: return "已被拒绝，请在系统设置中允许通知"
        case .authorized: return "已允许"
        }
    }
}

struct ReminderRequest: Sendable {
    let id: String
    let title: String
    let body: String
    let components: DateComponents
}

/// Serializes notification (re)scheduling so overlapping refreshes can't interleave.
@MainActor
final class NotificationScheduler {
    private var lastTask: Task<NotificationAuth, Never>?

    /// `UNUserNotificationCenter.current()` crashes when the process has no bundle identifier (e.g. `swift run`).
    static var isAvailable: Bool { Bundle.main.bundleIdentifier != nil }

    func schedule(_ plan: [PlannedReminder], calendar: Calendar, enabled: Bool) async -> NotificationAuth {
        guard Self.isAvailable else { return .unavailable }
        let requests = plan.map { reminder in
            ReminderRequest(
                id: reminder.id,
                title: reminder.title,
                body: reminder.body,
                components: calendar.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.fireDate)
            )
        }
        let previous = lastTask
        let task = Task.detached { () -> NotificationAuth in
            _ = await previous?.value
            return await NotificationScheduler.apply(requests, enabled: enabled)
        }
        lastTask = task
        return await task.value
    }

    nonisolated static func map(_ status: UNAuthorizationStatus) -> NotificationAuth {
        switch status {
        case .authorized, .provisional: return .authorized
        case .notDetermined: return .notDetermined
        case .denied: return .denied
        default: return .denied
        }
    }

    nonisolated static func apply(_ requests: [ReminderRequest], enabled: Bool) async -> NotificationAuth {
        let center = UNUserNotificationCenter.current()
        var status = map(await center.notificationSettings().authorizationStatus)
        if enabled, status == .notDetermined {
            let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
            status = granted ? .authorized : .denied
        }

        let pending = await center.pendingNotificationRequests()
        let stale = pending.map(\.identifier).filter { $0.hasPrefix(ReminderPlanner.identifierPrefix) }
        if !stale.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: stale)
        }

        guard enabled, status == .authorized else { return status }
        for request in requests {
            let content = UNMutableNotificationContent()
            content.title = request.title
            content.body = request.body
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(dateMatching: request.components, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: request.id, content: content, trigger: trigger))
        }
        return status
    }
}
