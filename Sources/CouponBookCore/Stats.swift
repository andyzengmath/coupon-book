import Foundation

// MARK: - Dashboard

public struct CreditItem: Identifiable, Hashable, Sendable {
    public var id: UUID { credit.id }
    public var cardID: UUID
    public var cardName: String
    public var cardColorHex: String
    public var credit: Credit
    public var status: CreditStatus

    public init(cardID: UUID, cardName: String, cardColorHex: String, credit: Credit, status: CreditStatus) {
        self.cardID = cardID
        self.cardName = cardName
        self.cardColorHex = cardColorHex
        self.credit = credit
        self.status = status
    }
}

public struct DashboardSummary: Sendable, Hashable {
    public var availableTotal: Amount = .zero
    public var availableCount = 0
    public var expiringTotal: Amount = .zero
    public var expiringCount = 0
}

public enum Dashboard {
    /// Visible credits of active cards, soonest deadline first.
    public static func items(cards: [UserCard], now: Date, engine: PeriodEngine) -> [CreditItem] {
        var items: [CreditItem] = []
        for card in cards where !card.isArchived {
            for credit in card.credits where !credit.isHidden {
                items.append(CreditItem(
                    cardID: card.id, cardName: card.displayName, cardColorHex: card.colorHex, credit: credit,
                    status: engine.status(of: credit, openDate: card.openDate, now: now)
                ))
            }
        }
        return items.sorted(by: isOrderedBefore)
    }

    static func isOrderedBefore(_ a: CreditItem, _ b: CreditItem) -> Bool {
        if a.status.isActionable != b.status.isActionable { return a.status.isActionable }
        switch (a.status.daysLeft, b.status.daysLeft) {
        case let (x?, y?) where x != y: return x < y
        case (.some, nil): return true
        case (nil, .some): return false
        default: break
        }
        if a.status.remaining != b.status.remaining { return a.status.remaining > b.status.remaining }
        if a.cardName != b.cardName { return a.cardName < b.cardName }
        return a.credit.name < b.credit.name
    }

    /// Totals over actionable USD credits. Multi-year credits without a deadline are not counted as "available now".
    public static func summary(_ items: [CreditItem], expiringWithinDays days: Int = 7) -> DashboardSummary {
        var summary = DashboardSummary()
        for item in items where isAvailableNow(item) {
            summary.availableTotal += item.status.remaining
            summary.availableCount += 1
            if let left = item.status.daysLeft, left <= days {
                summary.expiringTotal += item.status.remaining
                summary.expiringCount += 1
            }
        }
        return summary
    }

    /// Cards ranked by the money left on them now (the credits `summary` counts), most first; cards with nothing left are left out.
    public static func remainingByCard(_ items: [CreditItem]) -> [CardRemaining] {
        var firstSeen: [UUID] = []
        var totals: [UUID: Amount] = [:]
        for item in items where isAvailableNow(item) {
            if totals[item.cardID] == nil { firstSeen.append(item.cardID) }
            totals[item.cardID, default: .zero] += item.status.remaining
        }
        let ranked: [(order: Int, entry: CardRemaining)] = firstSeen.enumerated().compactMap { order, cardID in
            guard let total = totals[cardID], total.isPositive else { return nil }
            return (order, CardRemaining(cardID: cardID, remaining: total))
        }
        return ranked
            .sorted { a, b in a.entry.remaining == b.entry.remaining ? a.order < b.order : a.entry.remaining > b.entry.remaining }
            .map(\.entry)
    }

    private static func isAvailableNow(_ item: CreditItem) -> Bool {
        item.status.isActionable && item.credit.unit == .usd && !(item.credit.period == .multiYear && item.status.deadline == nil)
    }
}

/// Money left right now on one card, for the dashboard's card rail.
public struct CardRemaining: Identifiable, Hashable, Sendable {
    public var cardID: UUID
    public var remaining: Amount
    public var id: UUID { cardID }

    public init(cardID: UUID, remaining: Amount) {
        self.cardID = cardID
        self.remaining = remaining
    }
}

// MARK: - Yearly statistics

public struct CardYearStats: Identifiable, Sendable, Hashable {
    public var id: UUID { cardID }
    public var cardID: UUID
    public var name: String
    public var colorHex: String
    public var annualFee: Amount
    public var nominal: Amount
    public var used: Amount
    public var missed: Amount
    public var net: Amount { used - annualFee }
}

public struct CategoryYearStats: Identifiable, Sendable, Hashable {
    public var id: CreditCategory { category }
    public var category: CreditCategory
    public var nominal: Amount
    public var used: Amount
}

public struct MonthYearStats: Identifiable, Sendable, Hashable {
    public var id: Int { month }
    public var month: Int
    public var used: Amount
}

public struct YearStats: Sendable {
    public var year: Int
    public var cards: [CardYearStats]
    public var categories: [CategoryYearStats]
    public var months: [MonthYearStats]

    public var nominal: Amount { cards.sum(\.nominal) }
    public var used: Amount { cards.sum(\.used) }
    public var fees: Amount { cards.sum(\.annualFee) }
    public var missed: Amount { cards.sum(\.missed) }
    public var net: Amount { used - fees }
}

/// Year statistics over non-archived cards and non-hidden USD credits.
public enum StatsCalculator {
    public static func yearStats(cards: [UserCard], year: Int, now: Date, engine: PeriodEngine) -> YearStats {
        var cardStats: [CardYearStats] = []
        var categoryNominal: [CreditCategory: Amount] = [:]
        var categoryUsed: [CreditCategory: Amount] = [:]
        var monthUsed = [Amount](repeating: .zero, count: 12)

        for card in cards where !card.isArchived {
            var nominalTotal = Amount.zero, usedTotal = Amount.zero, missedTotal = Amount.zero
            for credit in card.credits where !credit.isHidden && credit.unit == .usd {
                let n = nominal(of: credit, card: card, year: year, engine: engine)
                let u = used(of: credit, year: year, engine: engine)
                nominalTotal += n
                usedTotal += u
                missedTotal += missed(of: credit, card: card, year: year, now: now, engine: engine)
                categoryNominal[credit.category, default: .zero] += n
                categoryUsed[credit.category, default: .zero] += u
                for usage in credit.usages where engine.year(of: usage.date) == year {
                    let month = engine.calendar.component(.month, from: usage.date)
                    monthUsed[month - 1] += usage.amount
                }
            }
            cardStats.append(CardYearStats(
                cardID: card.id, name: card.displayName, colorHex: card.colorHex, annualFee: card.annualFee,
                nominal: nominalTotal, used: usedTotal, missed: missedTotal
            ))
        }

        let categories = CreditCategory.allCases.compactMap { category -> CategoryYearStats? in
            let n = categoryNominal[category] ?? .zero
            let u = categoryUsed[category] ?? .zero
            return n.isZero && u.isZero ? nil : CategoryYearStats(category: category, nominal: n, used: u)
        }
        let months = (1...12).map { MonthYearStats(month: $0, used: monthUsed[$0 - 1]) }
        return YearStats(year: year, cards: cardStats, categories: categories, months: months)
    }

    /// Face value of a credit for one calendar year.
    public static func nominal(of credit: Credit, card: UserCard, year: Int, engine: PeriodEngine) -> Amount {
        switch credit.period {
        case .monthly, .quarterly, .semiannual, .annual, .cardmemberYear:
            return engine.intervals(for: credit.period, startingInYear: year, openDate: card.openDate)
                .filter { engine.overlapsValidity($0, of: credit) }
                .sum { engine.periodAmount(of: credit, for: $0) }
        case .multiYear:
            guard let range = engine.yearInterval(year), engine.overlapsValidity(range, of: credit) else { return .zero }
            return credit.amount.divided(by: credit.years)
        case .oneTime:
            return oneTimeYear(of: credit, card: card, engine: engine) == year ? credit.amount : .zero
        }
    }

    public static func used(of credit: Credit, year: Int, engine: PeriodEngine) -> Amount {
        credit.usages.filter { engine.year(of: $0.date) == year }.sum(\.amount)
    }

    /// Unused value of periods that started in `year` and have already ended.
    /// Periods that ended before the card was added to the app are not counted.
    public static func missed(of credit: Credit, card: UserCard, year: Int, now: Date, engine: PeriodEngine) -> Amount {
        switch credit.period {
        case .monthly, .quarterly, .semiannual, .annual, .cardmemberYear:
            return engine.intervals(for: credit.period, startingInYear: year, openDate: card.openDate)
                .filter { engine.overlapsValidity($0, of: credit) && $0.end <= now && $0.end > card.createdAt }
                .sum { max(.zero, engine.periodAmount(of: credit, for: $0) - engine.usedAmount(of: credit, in: $0)) }
        case .oneTime:
            guard let end = engine.validityEnd(of: credit), end <= now, end > card.createdAt,
                  oneTimeYear(of: credit, card: card, engine: engine) == year else { return .zero }
            return max(.zero, credit.amount - credit.usages.sum(\.amount))
        case .multiYear:
            return .zero
        }
    }

    static func oneTimeYear(of credit: Credit, card: UserCard, engine: PeriodEngine) -> Int {
        if let until = credit.validUntil { return engine.year(of: until) }
        if let first = credit.usages.map(\.date).min() { return engine.year(of: first) }
        return engine.year(of: card.createdAt)
    }
}
