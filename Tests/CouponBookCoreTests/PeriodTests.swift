import Foundation
import Testing
@testable import CouponBookCore

struct PeriodBoundaryTests {
    @Test func calendarAlignedPeriods() {
        let engine = testEngine
        #expect(engine.interval(for: .monthly, containing: nyDate(2026, 12, 5), openDate: nil)
            == span(nyDay(2026, 12, 1), nyDay(2027, 1, 1)))
        #expect(engine.interval(for: .quarterly, containing: nyDate(2026, 5, 20), openDate: nil)
            == span(nyDay(2026, 4, 1), nyDay(2026, 7, 1)))
        #expect(engine.interval(for: .semiannual, containing: nyDate(2026, 7, 1), openDate: nil)
            == span(nyDay(2026, 7, 1), nyDay(2027, 1, 1)))
        #expect(engine.interval(for: .annual, containing: nyDate(2026, 12, 31, hour: 23), openDate: nil)
            == span(nyDay(2026, 1, 1), nyDay(2027, 1, 1)))
        #expect(engine.interval(for: .multiYear, containing: nyDate(2026, 12, 5), openDate: nil) == nil)
        #expect(engine.interval(for: .oneTime, containing: nyDate(2026, 12, 5), openDate: nil) == nil)
    }

    @Test func cardmemberYearFollowsOpenDateAndLeapDays() {
        let engine = testEngine
        let openDate = nyDay(2024, 2, 29)
        #expect(engine.interval(for: .cardmemberYear, containing: nyDate(2026, 12, 5), openDate: openDate)
            == span(nyDay(2026, 2, 28), nyDay(2027, 2, 28)))
        #expect(engine.interval(for: .cardmemberYear, containing: nyDate(2026, 2, 27), openDate: openDate)
            == span(nyDay(2025, 2, 28), nyDay(2026, 2, 28)))
        #expect(engine.anniversary(of: openDate, inYear: 2028) == nyDay(2028, 2, 29))
        #expect(engine.intervals(for: .cardmemberYear, startingInYear: 2026, openDate: openDate)
            == [span(nyDay(2026, 2, 28), nyDay(2027, 2, 28))])

        // Without an open date a card-member year falls back to the calendar year.
        #expect(engine.interval(for: .cardmemberYear, containing: nyDate(2026, 12, 5), openDate: nil)
            == span(nyDay(2026, 1, 1), nyDay(2027, 1, 1)))

        let credit = Credit(name: "Free Night", period: .cardmemberYear, amount: 1)
        let status = engine.status(of: credit, openDate: openDate, now: nyDate(2026, 12, 5))
        #expect(engine.periodLabel(for: credit, status: status, now: nyDate(2026, 12, 5)) == "2026.2.28–2027.2.27")
    }

    @Test func daysBetweenIgnoresDaylightSavingChanges() {
        // New York leaves daylight saving time on 2026-11-01.
        #expect(testEngine.daysBetween(nyDate(2026, 10, 31, hour: 23), nyDay(2026, 11, 2)) == 2)
        #expect(testEngine.addingDays(1, to: nyDay(2026, 10, 31)) == nyDay(2026, 11, 1))
    }
}

struct CreditStatusTests {
    @Test func monthlyCreditUsesMonthOverrideAndEndsAtMidnight() {
        let engine = testEngine
        let now = nyDate(2026, 12, 31, hour: 20)
        var uber = Credit(
            name: "Uber Cash", period: .monthly, amount: 15, monthOverrides: [12: 35],
            usages: [Usage(date: nyDate(2026, 12, 3), amount: 10)]
        )

        let status = engine.status(of: uber, openDate: nil, now: now)
        #expect(status.state == .partial)
        #expect(status.interval == span(nyDay(2026, 12, 1), nyDay(2027, 1, 1)))
        #expect(status.periodAmount == 35)
        #expect(status.used == 10)
        #expect(status.remaining == 25)
        #expect(status.deadline == nyDay(2027, 1, 1))
        #expect(status.daysLeft == 1)
        #expect(status.isActionable)
        #expect(PeriodEngine.deadlineText(daysLeft: status.daysLeft ?? 0) == "今天到期")
        #expect(engine.periodLabel(for: uber, status: status, now: now) == "12月")

        uber.usages.append(Usage(date: nyDate(2026, 12, 20), amount: 25))
        let used = engine.status(of: uber, openDate: nil, now: now)
        #expect(used.state == .used)
        #expect(used.remaining == .zero)
        #expect(used.nextAvailable == nyDay(2027, 1, 1))
        #expect(!used.isActionable)
        #expect(used.progress == 1)
    }

    @Test func validUntilShortensTheLastPeriod() {
        let engine = testEngine
        let now = nyDate(2026, 12, 5)
        var credit = Credit(name: "Streaming", period: .monthly, amount: 20, validUntil: nyDay(2026, 12, 15))

        let status = engine.status(of: credit, openDate: nil, now: now)
        #expect(status.state == .available)
        #expect(status.interval == span(nyDay(2026, 12, 1), nyDay(2026, 12, 16)))
        #expect(status.deadline == nyDay(2026, 12, 16))
        #expect(status.daysLeft == 11)

        credit.usages = [Usage(date: nyDate(2026, 12, 2), amount: 20)]
        let used = engine.status(of: credit, openDate: nil, now: now)
        #expect(used.state == .used)
        #expect(used.nextAvailable == nil)
    }

    @Test func creditThatStartsLaterIsNotStarted() {
        let engine = testEngine
        let now = nyDate(2026, 12, 5)
        let credit = Credit(name: "The Edit", period: .quarterly, amount: 100, validFrom: nyDay(2027, 7, 15))

        let status = engine.status(of: credit, openDate: nil, now: now)
        #expect(status.state == .notStarted)
        #expect(status.interval == span(nyDay(2027, 7, 15), nyDay(2027, 10, 1)))
        #expect(status.periodAmount == 100)
        #expect(status.nextAvailable == nyDay(2027, 7, 15))
        #expect(!status.isActionable)
        #expect(engine.periodLabel(for: credit, status: status, now: now) == "2027年7月15日 起")
    }

    @Test func creditPastValidUntilIsExpired() {
        let engine = testEngine
        let now = nyDate(2026, 12, 5)
        let credit = Credit(name: "Old", period: .monthly, amount: 10, validUntil: nyDay(2026, 11, 30))

        let status = engine.status(of: credit, openDate: nil, now: now)
        #expect(status.state == .expired)
        #expect(status.deadline == nyDay(2026, 12, 1))
        #expect(status.remaining == .zero)
        #expect(engine.periodLabel(for: credit, status: status, now: now) == "已结束")
    }

    @Test func multiYearCreditRestartsAfterItsCycle() {
        let engine = testEngine
        var globalEntry = Credit(
            name: "Global Entry", period: .multiYear, periodYears: 4, amount: 120,
            usages: [Usage(date: nyDate(2025, 3, 10), amount: 120)]
        )

        let now = nyDate(2026, 12, 5)
        let status = engine.status(of: globalEntry, openDate: nil, now: now)
        #expect(status.state == .used)
        #expect(status.interval == span(nyDay(2025, 3, 10), nyDay(2029, 3, 10)))
        #expect(status.nextAvailable == nyDay(2029, 3, 10))
        #expect(status.deadline == nil)
        #expect(status.daysLeft == nil)
        #expect(engine.periodLabel(for: globalEntry, status: status, now: now) == "2029年3月10日 起可再用")

        let later = nyDate(2029, 3, 10)
        let renewed = engine.status(of: globalEntry, openDate: nil, now: later)
        #expect(renewed.state == .available)
        #expect(renewed.remaining == 120)
        #expect(engine.periodLabel(for: globalEntry, status: renewed, now: later) == "每 4 年一次")

        globalEntry.usages = [Usage(date: nyDate(2025, 3, 10), amount: 50)]
        let partial = engine.status(of: globalEntry, openDate: nil, now: now)
        #expect(partial.state == .partial)
        #expect(partial.remaining == 70)
    }

    @Test func oneTimeCreditShowsItsLastDay() {
        let engine = testEngine
        let now = nyDate(2026, 12, 5)
        var credit = Credit(name: "Welcome", period: .oneTime, amount: 100, validUntil: nyDay(2026, 12, 31))

        let status = engine.status(of: credit, openDate: nil, now: now)
        #expect(status.state == .available)
        #expect(status.deadline == nyDay(2027, 1, 1))
        #expect(status.daysLeft == 27)
        #expect(engine.periodLabel(for: credit, status: status, now: now) == "2026年12月31日 前有效")

        credit.usages = [Usage(date: nyDate(2026, 12, 1), amount: 100)]
        let used = engine.status(of: credit, openDate: nil, now: now)
        #expect(used.state == .used)
        #expect(used.deadline == nil)
        #expect(used.daysLeft == nil)
        #expect(engine.periodLabel(for: credit, status: used, now: now) == "一次性")
    }

    @Test func deadlineTexts() {
        #expect(PeriodEngine.deadlineText(daysLeft: 0) == "已过期")
        #expect(PeriodEngine.deadlineText(daysLeft: 1) == "今天到期")
        #expect(PeriodEngine.deadlineText(daysLeft: 2) == "明天到期")
        #expect(PeriodEngine.deadlineText(daysLeft: 27) == "剩 27 天")
    }
}

struct PunchGridTests {
    @Test func monthlyGridMarksMissedOnlyAfterTrackingStarted() {
        let credit = Credit(
            name: "Dining", period: .monthly, amount: 10,
            usages: [
                Usage(date: nyDate(2026, 3, 10), amount: 10),
                Usage(date: nyDate(2026, 8, 10), amount: 10),
                Usage(date: nyDate(2026, 9, 10), amount: 4),
                Usage(date: nyDate(2026, 12, 2), amount: 3),
            ]
        )
        let cells = testEngine.cells(for: credit, year: 2026, now: nyDate(2026, 12, 5), trackingSince: nyDate(2026, 6, 15))

        #expect(cells.map(\.label) == (1...12).map(String.init))
        #expect(cells.map(\.state) == [
            .inactive, .inactive, .used, .inactive, .inactive, .missed,
            .missed, .used, .partial, .missed, .missed, .partial,
        ])
        #expect(cells[8].used == 4)
        #expect(cells[11].interval == span(nyDay(2026, 12, 1), nyDay(2027, 1, 1)))
    }

    @Test func quarterlyGridRespectsValidity() {
        let credit = Credit(name: "Resy", period: .quarterly, amount: 100, validUntil: nyDay(2026, 9, 30))
        let cells = testEngine.cells(for: credit, year: 2026, now: nyDate(2026, 5, 1), trackingSince: nil)

        #expect(cells.map(\.label) == ["Q1", "Q2", "Q3", "Q4"])
        #expect(cells.map(\.state) == [.missed, .current, .future, .inactive])
    }

    @Test func semiannualGridAndNonGridPeriods() {
        let saks = Credit(name: "Saks", period: .semiannual, amount: 50, usages: [Usage(date: nyDate(2026, 2, 1), amount: 50)])
        let cells = testEngine.cells(for: saks, year: 2026, now: nyDate(2026, 12, 5), trackingSince: nil)
        #expect(cells.map(\.label) == ["上", "下"])
        #expect(cells.map(\.state) == [.used, .current])

        let hotel = Credit(name: "Hotel", period: .annual, amount: 200)
        #expect(testEngine.cells(for: hotel, year: 2026, now: nyDate(2026, 12, 5), trackingSince: nil).isEmpty)
    }
}
