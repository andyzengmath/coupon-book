import Foundation

/// One credit that runs out soon, as listed inside a notification.
public struct ReminderEntry: Sendable, Hashable {
    public var cardName: String
    public var creditName: String
    public var remainingText: String
    /// Exclusive end of the window in which the credit can be used.
    public var deadline: Date
    /// Last day the credit can be used.
    public var lastDay: Date
}

/// One local notification; all credits whose reminder falls on the same day share a notification.
public struct PlannedReminder: Sendable, Hashable, Identifiable {
    public var id: String
    public var fireDate: Date
    public var title: String
    public var body: String
    public var entries: [ReminderEntry]
}

public enum ReminderPlanner {
    /// Every notification this app schedules uses this identifier prefix, so it can replace its own requests only.
    public static let identifierPrefix = "couponbook.reminder."

    /// Reminders for current and upcoming credit windows that end within `horizonDays`.
    /// `limit` stays below the 64 pending local notifications macOS keeps per app.
    public static func plan(
        cards: [UserCard], settings: AppSettings, now: Date, engine: PeriodEngine = PeriodEngine(),
        horizonDays: Int = 100, limit: Int = 60
    ) -> [PlannedReminder] {
        guard settings.remindersEnabled, limit > 0 else { return [] }
        let calendar = engine.calendar
        let horizonEnd = engine.addingDays(horizonDays, to: engine.startOfDay(now))
        let daysBefore = max(1, settings.reminderDaysBefore)
        let hour = min(23, max(0, settings.reminderHour))

        var groups: [String: (fireDate: Date, entries: [ReminderEntry])] = [:]

        func add(card: UserCard, credit: Credit, remaining: Amount, deadline: Date, notBefore: Date?) {
            guard remaining > .zero, deadline <= horizonEnd else { return }
            var offsets = [daysBefore]
            if settings.remindOnLastDay, daysBefore != 1 { offsets.append(1) }
            let entry = ReminderEntry(
                cardName: card.displayName, creditName: credit.name, remainingText: credit.format(remaining),
                deadline: deadline, lastDay: engine.lastDay(beforeExclusiveEnd: deadline)
            )
            for offset in offsets {
                let day = engine.addingDays(-offset, to: engine.startOfDay(deadline))
                if let notBefore, day < engine.startOfDay(notBefore) { continue }
                guard let fireDate = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day),
                      fireDate > now else { continue }
                let key = DayString.string(from: day, calendar: calendar)
                groups[key, default: (fireDate, [])].entries.append(entry)
            }
        }

        for card in cards where !card.isArchived {
            for credit in card.credits where !credit.isHidden {
                let status = engine.status(of: credit, openDate: card.openDate, now: now)
                if status.isActionable, let deadline = status.deadline {
                    add(card: card, credit: credit, remaining: status.remaining, deadline: deadline, notBefore: nil)
                }

                guard credit.period.isRecurring, status.state != .expired else { continue }
                var cursor: DateInterval?
                if status.state == .notStarted {
                    if let start = engine.validityStart(of: credit) {
                        cursor = engine.interval(for: credit.period, containing: start, openDate: card.openDate)
                    }
                } else if let current = engine.interval(for: credit.period, containing: now, openDate: card.openDate) {
                    cursor = engine.nextInterval(after: current, period: credit.period, openDate: card.openDate)
                }
                let validEnd = engine.validityEnd(of: credit)
                var iterations = 0
                while let full = cursor, iterations < 400 {
                    iterations += 1
                    if let validEnd, full.start >= validEnd { break }
                    let window = engine.clipped(full, to: credit)
                    if window.end > horizonEnd { break }
                    if window.duration > 0 {
                        let remaining = engine.periodAmount(of: credit, for: full) - engine.usedAmount(of: credit, in: full)
                        add(card: card, credit: credit, remaining: remaining, deadline: window.end, notBefore: window.start)
                    }
                    guard let next = engine.nextInterval(after: full, period: credit.period, openDate: card.openDate),
                          next.start > full.start else { break }
                    cursor = next
                }
            }
        }

        let reminders = groups.map { key, group in
            let entries = group.entries.sorted {
                if $0.lastDay != $1.lastDay { return $0.lastDay < $1.lastDay }
                if $0.cardName != $1.cardName { return $0.cardName < $1.cardName }
                return $0.creditName < $1.creditName
            }
            let text = content(for: entries, fireDate: group.fireDate, engine: engine)
            return PlannedReminder(
                id: identifierPrefix + key, fireDate: group.fireDate, title: text.title, body: text.body, entries: entries
            )
        }
        return Array(reminders.sorted { $0.fireDate < $1.fireDate }.prefix(limit))
    }

    static func content(for entries: [ReminderEntry], fireDate: Date, engine: PeriodEngine) -> (title: String, body: String) {
        let lastDays = Set(entries.map { engine.startOfDay($0.lastDay) })
        let sameDay = lastDays.count == 1
        let when = sameDay ? dueText(lastDay: entries[0].lastDay, fireDate: fireDate, engine: engine) : "即将到期"

        let title = entries.count == 1 ? "\(entries[0].creditName) \(when)" : "\(entries.count) 项福利\(when)"
        var lines = entries.prefix(4).map { entry in
            var line = "\(entry.cardName) · \(entry.creditName) 剩 \(entry.remainingText)"
            if !sameDay { line += "（\(DayString.monthDay(entry.lastDay, calendar: engine.calendar))到期）" }
            return line
        }
        if entries.count > 4 { lines.append("…还有 \(entries.count - 4) 项") }
        return (title, lines.joined(separator: "\n"))
    }

    static func dueText(lastDay: Date, fireDate: Date, engine: PeriodEngine) -> String {
        switch engine.daysBetween(fireDate, lastDay) {
        case ...0: "今天到期"
        case 1: "明天到期"
        default: "将于 \(DayString.monthDay(lastDay, calendar: engine.calendar)) 到期"
        }
    }
}
