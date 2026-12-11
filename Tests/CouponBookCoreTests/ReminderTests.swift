import Foundation
import Testing
@testable import CouponBookCore

@Suite struct ReminderPlannerTests {
    private let now = nyDate(2026, 12, 5, hour: 10)

    private func uber(usages: [Usage] = []) -> Credit {
        Credit(name: "Uber Cash", category: .rideshare, period: .monthly, amount: 15, usages: usages)
    }

    private func platinum(_ credits: [Credit], openDate: Date? = nil) -> UserCard {
        UserCard(name: "Platinum", openDate: openDate, credits: credits, createdAt: nyDay(2026, 1, 1))
    }

    private func plan(_ cards: [UserCard], settings: AppSettings = AppSettings(), limit: Int = 60) -> [PlannedReminder] {
        ReminderPlanner.plan(cards: cards, settings: settings, now: now, engine: testEngine, limit: limit)
    }

    private func ids(_ days: [String]) -> [String] {
        days.map { ReminderPlanner.identifierPrefix + $0 }
    }

    @Test func remindsBeforeAndOnTheLastDayOfEveryWindowInsideTheHorizon() {
        let reminders = plan([platinum([uber()])])
        // The horizon ends 2027-03-15, so the March window (ending April 1) is left out.
        #expect(reminders.map(\.id) == ids(["2026-12-29", "2026-12-31", "2027-01-29", "2027-01-31", "2027-02-26", "2027-02-28"]))
        #expect(reminders.map(\.fireDate) == [
            nyDate(2026, 12, 29, hour: 9), nyDate(2026, 12, 31, hour: 9), nyDate(2027, 1, 29, hour: 9),
            nyDate(2027, 1, 31, hour: 9), nyDate(2027, 2, 26, hour: 9), nyDate(2027, 2, 28, hour: 9),
        ])
        #expect(reminders[0].title == "Uber Cash 将于 12月31日 到期")
        #expect(reminders[1].title == "Uber Cash 今天到期")
        #expect(reminders[0].body == "Platinum · Uber Cash 剩 $15")
    }

    @Test func creditsDueOnDifferentDaysShareOneNotificationPerFireDay() throws {
        let freeNight = Credit(name: "Free Night", category: .hotel, period: .cardmemberYear, amount: 100)
        let reminders = plan([platinum([uber(), freeNight], openDate: nyDay(2025, 1, 3))])
        #expect(reminders.map(\.id) == ids([
            "2026-12-29", "2026-12-31", "2027-01-02", "2027-01-29", "2027-01-31", "2027-02-26", "2027-02-28",
        ]))
        let shared = try #require(reminders.first { $0.id == ReminderPlanner.identifierPrefix + "2026-12-31" })
        #expect(shared.title == "2 项福利即将到期")
        #expect(shared.body == "Platinum · Uber Cash 剩 $15（12月31日到期）\nPlatinum · Free Night 剩 $100（1月2日到期）")
        #expect(reminders[2].title == "Free Night 今天到期")
    }

    @Test func usedHiddenAndArchivedCreditsAreNotReminded() {
        let used = plan([platinum([uber(usages: [Usage(date: nyDate(2026, 12, 2), amount: 15)])])])
        #expect(used.first?.id == ReminderPlanner.identifierPrefix + "2027-01-29")

        var hidden = uber()
        hidden.isHidden = true
        #expect(plan([platinum([hidden])]).isEmpty)

        var archived = platinum([uber()])
        archived.isArchived = true
        #expect(plan([archived]).isEmpty)
    }

    @Test func partiallyUsedCreditsMentionWhatIsLeft() {
        let reminders = plan([platinum([uber(usages: [Usage(date: nyDate(2026, 12, 2), amount: 5.5)])])])
        #expect(reminders.first?.body == "Platinum · Uber Cash 剩 $9.50")
    }

    @Test func settingsControlWhetherAndWhenRemindersFire() {
        var disabled = AppSettings()
        disabled.remindersEnabled = false
        #expect(plan([platinum([uber()])], settings: disabled).isEmpty)

        #expect(plan([platinum([uber()])], limit: 2).map(\.id) == ids(["2026-12-29", "2026-12-31"]))

        // 40 days ahead lands before each window opens (or in the past), leaving only the last-day reminders.
        var early = AppSettings()
        early.reminderDaysBefore = 40
        #expect(plan([platinum([uber()])], settings: early).map(\.id) == ids(["2026-12-31", "2027-01-31", "2027-02-28"]))

        var lastDayOnly = AppSettings()
        lastDayOnly.reminderDaysBefore = 1
        lastDayOnly.reminderHour = 20
        let evening = plan([platinum([uber()])], settings: lastDayOnly)
        #expect(evening.map(\.id) == ids(["2026-12-31", "2027-01-31", "2027-02-28"]))
        #expect(evening.first?.fireDate == nyDate(2026, 12, 31, hour: 20))
    }
}
