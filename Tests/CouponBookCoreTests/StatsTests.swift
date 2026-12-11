import Foundation
import Testing
@testable import CouponBookCore

struct YearStatsTests {
    @Test func nominalValueFollowsPeriodsOverridesAndValidity() {
        let card = UserCard(name: "Platinum", createdAt: nyDay(2026, 1, 1))
        let uber = Credit(name: "Uber Cash", period: .monthly, amount: 15, monthOverrides: [12: 35])
        let globalEntry = Credit(name: "Global Entry", period: .multiYear, periodYears: 4, amount: 120)
        let lateStart = Credit(name: "Lululemon", period: .monthly, amount: 10, validFrom: nyDay(2026, 7, 1))
        let promo = Credit(name: "Promo", period: .oneTime, amount: 50, validUntil: nyDay(2027, 3, 31))

        #expect(StatsCalculator.nominal(of: uber, card: card, year: 2026, engine: testEngine) == 200)
        #expect(StatsCalculator.nominal(of: globalEntry, card: card, year: 2026, engine: testEngine) == 30)
        #expect(StatsCalculator.nominal(of: lateStart, card: card, year: 2026, engine: testEngine) == 60)
        #expect(StatsCalculator.nominal(of: promo, card: card, year: 2026, engine: testEngine) == .zero)
        #expect(StatsCalculator.nominal(of: promo, card: card, year: 2027, engine: testEngine) == 50)
    }

    @Test func missedValueOnlyCountsEndedPeriodsAfterTheCardWasAdded() {
        let card = UserCard(name: "Platinum", createdAt: nyDay(2026, 6, 15))
        let credit = Credit(
            name: "Uber Cash", period: .monthly, amount: 15,
            usages: [Usage(date: nyDate(2026, 11, 10), amount: 10)]
        )
        // June–October unused (5 × $15) plus $5 left in November; December has not ended yet.
        let missed = StatsCalculator.missed(of: credit, card: card, year: 2026, now: nyDate(2026, 12, 5), engine: testEngine)
        #expect(missed == 80)
    }

    @Test func yearStatsSkipArchivedCardsHiddenCreditsAndCountCredits() throws {
        let platinum = UserCard(
            name: "Platinum", annualFee: 895,
            credits: [
                Credit(
                    name: "Uber Cash", category: .rideshare, period: .monthly, amount: 15, monthOverrides: [12: 35],
                    usages: [
                        Usage(date: nyDate(2026, 1, 15), amount: 15),
                        Usage(date: nyDate(2026, 12, 3), amount: 35),
                        Usage(date: nyDate(2025, 12, 10), amount: 35),
                    ]
                ),
                Credit(
                    name: "Hotel Credit", category: .hotel, amount: 200,
                    usages: [Usage(date: nyDate(2026, 3, 10), amount: 200)]
                ),
                Credit(
                    name: "Hidden Dining", category: .dining, amount: 100, isHidden: true,
                    usages: [Usage(date: nyDate(2026, 4, 1), amount: 100)]
                ),
                Credit(
                    name: "Free Night", category: .hotel, period: .cardmemberYear, unit: .count, unitLabel: "晚",
                    amount: 1, usages: [Usage(date: nyDate(2026, 5, 1), amount: 1)]
                ),
            ],
            createdAt: nyDay(2026, 1, 1)
        )
        let archived = UserCard(
            name: "Old Card", annualFee: 95,
            credits: [Credit(name: "Old Credit", amount: 50, usages: [Usage(date: nyDate(2026, 2, 1), amount: 50)])],
            isArchived: true
        )

        let stats = StatsCalculator.yearStats(
            cards: [platinum, archived], year: 2026, now: nyDate(2026, 12, 5), engine: testEngine
        )

        #expect(stats.year == 2026)
        #expect(stats.cards.count == 1)
        let card = try #require(stats.cards.first)
        #expect(card.cardID == platinum.id)
        #expect(card.name == "Platinum")
        #expect(card.annualFee == 895)
        #expect(card.nominal == 400)
        #expect(card.used == 250)
        // February–November of Uber Cash went unused; the annual hotel credit is still open.
        #expect(card.missed == 150)
        #expect(card.net == -645)

        #expect(stats.nominal == 400)
        #expect(stats.used == 250)
        #expect(stats.fees == 895)
        #expect(stats.missed == 150)
        #expect(stats.net == -645)

        #expect(stats.categories == [
            CategoryYearStats(category: .hotel, nominal: 200, used: 200),
            CategoryYearStats(category: .rideshare, nominal: 200, used: 50),
        ])

        #expect(stats.months.map(\.month) == Array(1...12))
        var expectedMonths = [Amount](repeating: .zero, count: 12)
        expectedMonths[0] = 15
        expectedMonths[2] = 200
        expectedMonths[11] = 35
        #expect(stats.months.map(\.used) == expectedMonths)
    }
}

struct DashboardTests {
    private func scenario() -> [UserCard] {
        let platinum = UserCard(
            name: "Platinum",
            credits: [
                Credit(name: "Uber", category: .rideshare, period: .monthly, amount: 15),
                Credit(
                    name: "Saks", category: .shopping, period: .semiannual, amount: 50,
                    usages: [Usage(date: nyDate(2026, 12, 1), amount: 50)]
                ),
                Credit(name: "Expiring", period: .oneTime, amount: 100, validUntil: nyDay(2026, 12, 8)),
                Credit(name: "Global Entry", category: .travel, period: .multiYear, periodYears: 4, amount: 120),
                Credit(name: "Hidden", amount: 500, isHidden: true),
            ]
        )
        let aspire = UserCard(name: "Aspire", credits: [Credit(name: "Resort", category: .hotel, amount: 200)])
        let gold = UserCard(name: "Gold", credits: [Credit(name: "Dining", amount: 10)], isArchived: true)
        return [platinum, aspire, gold]
    }

    @Test func itemsAreSortedByUrgencyAndSkipHiddenAndArchived() {
        let items = Dashboard.items(cards: scenario(), now: nyDate(2026, 12, 5), engine: testEngine)
        #expect(items.map(\.credit.name) == ["Expiring", "Resort", "Uber", "Global Entry", "Saks"])
        #expect(items.map(\.cardName) == ["Platinum", "Aspire", "Platinum", "Platinum", "Platinum"])
        #expect(items.first?.status.daysLeft == 4)
    }

    @Test func summaryCountsActionableDollarCreditsWithDeadlines() {
        let items = Dashboard.items(cards: scenario(), now: nyDate(2026, 12, 5), engine: testEngine)
        let summary = Dashboard.summary(items)
        #expect(summary == DashboardSummary(availableTotal: 315, availableCount: 3, expiringTotal: 100, expiringCount: 1))

        let wider = Dashboard.summary(items, expiringWithinDays: 30)
        #expect(wider.expiringTotal == 315)
        #expect(wider.expiringCount == 3)
    }

    @Test func remainingByCardRanksCardsByMoneyLeftNow() {
        let cards = scenario()
        let items = Dashboard.items(cards: cards, now: nyDate(2026, 12, 5), engine: testEngine)
        let ranked = Dashboard.remainingByCard(items)
        // Aspire $200; Platinum $100 + $15 (Global Entry has no deadline, Saks is used up, hidden and archived are out).
        #expect(ranked.map(\.cardID) == [cards[1].id, cards[0].id])
        #expect(ranked.map(\.remaining) == [200, 115])

        let nightsOnly = UserCard(
            name: "Hilton",
            credits: [Credit(name: "Night", period: .cardmemberYear, unit: .count, unitLabel: "晚", amount: 1)]
        )
        let nightItems = Dashboard.items(cards: [nightsOnly], now: nyDate(2026, 12, 5), engine: testEngine)
        #expect(Dashboard.remainingByCard(nightItems).isEmpty)
    }
}
