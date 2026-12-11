import Foundation

extension Calendar {
    /// Gregorian calendar in the user's current time zone; all period math goes through it.
    public static var couponBook: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        calendar.locale = Locale(identifier: "zh_CN")
        return calendar
    }
}

public enum CreditState: String, Sendable, Hashable {
    case available, partial, used, notStarted, expired
}

public struct CreditStatus: Sendable, Hashable {
    public var state: CreditState
    /// Current period, clipped to the credit's validity window. Nil when the credit has no period right now.
    public var interval: DateInterval?
    public var periodAmount: Amount
    public var used: Amount
    public var remaining: Amount
    /// Exclusive end of the window in which `remaining` can still be used.
    public var deadline: Date?
    /// Days from the start of today to `deadline`; 1 means today is the last day.
    public var daysLeft: Int?
    public var nextAvailable: Date?

    public init(
        state: CreditState, interval: DateInterval? = nil, periodAmount: Amount, used: Amount = .zero,
        remaining: Amount, deadline: Date? = nil, daysLeft: Int? = nil, nextAvailable: Date? = nil
    ) {
        self.state = state
        self.interval = interval
        self.periodAmount = periodAmount
        self.used = used
        self.remaining = remaining
        self.deadline = deadline
        self.daysLeft = daysLeft
        self.nextAvailable = nextAvailable
    }

    public var isActionable: Bool { state == .available || state == .partial }

    public var progress: Double { used.fraction(of: periodAmount) }
}

public enum PeriodCellState: Sendable, Hashable {
    case used, partial, missed, current, future, inactive
}

public struct PeriodCell: Sendable, Hashable, Identifiable {
    public var id: Date { interval.start }
    public var interval: DateInterval
    public var label: String
    public var amount: Amount
    public var used: Amount
    public var state: PeriodCellState
}

/// Period boundaries, per-credit status and labels. Every date computation uses `calendar`.
public struct PeriodEngine: Sendable {
    public var calendar: Calendar

    public init(calendar: Calendar = .couponBook) {
        self.calendar = calendar
    }

    // MARK: Day helpers

    public func startOfDay(_ date: Date) -> Date { calendar.startOfDay(for: date) }

    /// Usage dates are stored at local noon so a record never slides into a neighbouring day.
    public func normalizedUsageDate(_ date: Date) -> Date {
        calendar.date(bySettingHour: 12, minute: 0, second: 0, of: date) ?? date
    }

    public func addingDays(_ days: Int, to date: Date) -> Date {
        calendar.date(byAdding: .day, value: days, to: date) ?? date
    }

    /// Whole days between the starts of the two days.
    public func daysBetween(_ from: Date, _ to: Date) -> Int {
        calendar.dateComponents([.day], from: startOfDay(from), to: startOfDay(to)).day ?? 0
    }

    public func year(of date: Date) -> Int { calendar.component(.year, from: date) }

    public func yearInterval(_ year: Int) -> DateInterval? {
        guard let start = calendar.date(from: DateComponents(year: year, month: 1, day: 1)),
              let end = calendar.date(from: DateComponents(year: year + 1, month: 1, day: 1)) else { return nil }
        return DateInterval(start: start, end: end)
    }

    /// Last valid day of a window whose exclusive end is `end`.
    public func lastDay(beforeExclusiveEnd end: Date) -> Date { addingDays(-1, to: startOfDay(end)) }

    // MARK: Validity

    public func validityStart(of credit: Credit) -> Date? { credit.validFrom.map(startOfDay) }

    /// Exclusive end of validity (the day after `validUntil`).
    public func validityEnd(of credit: Credit) -> Date? { credit.validUntil.map { addingDays(1, to: startOfDay($0)) } }

    public func overlapsValidity(_ interval: DateInterval, of credit: Credit) -> Bool {
        if let start = validityStart(of: credit), interval.end <= start { return false }
        if let end = validityEnd(of: credit), interval.start >= end { return false }
        return true
    }

    public func clipped(_ interval: DateInterval, to credit: Credit) -> DateInterval {
        let start = max(interval.start, validityStart(of: credit) ?? interval.start)
        let end = min(interval.end, validityEnd(of: credit) ?? interval.end)
        return DateInterval(start: start, end: max(start, end))
    }

    // MARK: Intervals

    /// Recurring period containing `date`. Card-member years without an open date fall back to calendar years.
    public func interval(for period: CreditPeriod, containing date: Date, openDate: Date?) -> DateInterval? {
        let c = calendar.dateComponents([.year, .month], from: date)
        guard let year = c.year, let month = c.month else { return nil }
        switch period {
        case .monthly:
            return monthsInterval(year: year, month: month, length: 1)
        case .quarterly:
            return monthsInterval(year: year, month: ((month - 1) / 3) * 3 + 1, length: 3)
        case .semiannual:
            return monthsInterval(year: year, month: month <= 6 ? 1 : 7, length: 6)
        case .annual:
            return monthsInterval(year: year, month: 1, length: 12)
        case .cardmemberYear:
            guard let openDate else { return monthsInterval(year: year, month: 1, length: 12) }
            let thisYear = anniversary(of: openDate, inYear: year)
            if date >= thisYear {
                return DateInterval(start: thisYear, end: anniversary(of: openDate, inYear: year + 1))
            }
            return DateInterval(start: anniversary(of: openDate, inYear: year - 1), end: thisYear)
        case .multiYear, .oneTime:
            return nil
        }
    }

    private func monthsInterval(year: Int, month: Int, length: Int) -> DateInterval? {
        guard let start = calendar.date(from: DateComponents(year: year, month: month, day: 1)),
              let end = calendar.date(byAdding: .month, value: length, to: start) else { return nil }
        return DateInterval(start: start, end: end)
    }

    /// Anniversary of the account-open day in `year`; a Feb 29 open date maps to Feb 28 in other years.
    public func anniversary(of openDate: Date, inYear year: Int) -> Date {
        let c = calendar.dateComponents([.month, .day], from: openDate)
        let month = c.month ?? 1
        let day = c.day ?? 1
        guard let firstOfMonth = calendar.date(from: DateComponents(year: year, month: month, day: 1)) else { return openDate }
        let daysInMonth = calendar.range(of: .day, in: .month, for: firstOfMonth)?.count ?? 28
        return calendar.date(from: DateComponents(year: year, month: month, day: min(day, daysInMonth))) ?? firstOfMonth
    }

    public func nextInterval(after interval: DateInterval, period: CreditPeriod, openDate: Date?) -> DateInterval? {
        self.interval(for: period, containing: interval.end, openDate: openDate)
    }

    /// Recurring intervals whose start falls inside calendar year `year`.
    public func intervals(for period: CreditPeriod, startingInYear year: Int, openDate: Date?) -> [DateInterval] {
        guard period.isRecurring,
              let range = yearInterval(year),
              var current = interval(for: period, containing: range.start, openDate: openDate)
        else { return [] }
        if current.start < range.start {
            guard let next = nextInterval(after: current, period: period, openDate: openDate) else { return [] }
            current = next
        }
        var result: [DateInterval] = []
        while current.start < range.end {
            result.append(current)
            guard let next = nextInterval(after: current, period: period, openDate: openDate),
                  next.start > current.start else { break }
            current = next
        }
        return result
    }

    // MARK: Amounts

    public func periodAmount(of credit: Credit, for interval: DateInterval) -> Amount {
        credit.amount(forMonth: calendar.component(.month, from: interval.start))
    }

    public func usedAmount(of credit: Credit, in interval: DateInterval) -> Amount {
        credit.usages.filter { interval.start <= $0.date && $0.date < interval.end }.sum(\.amount)
    }

    /// Cycles of a multi-year credit: each starts on the first usage after the previous cycle ended.
    public func multiYearCycles(of credit: Credit) -> [DateInterval] {
        var cycles: [DateInterval] = []
        for usage in credit.usages.sorted(by: { $0.date < $1.date }) {
            if let last = cycles.last, usage.date < last.end { continue }
            let start = startOfDay(usage.date)
            let end = calendar.date(byAdding: .year, value: credit.years, to: start) ?? start
            cycles.append(DateInterval(start: start, end: end))
        }
        return cycles
    }

    // MARK: Status

    public func status(of credit: Credit, openDate: Date?, now: Date) -> CreditStatus {
        let validStart = validityStart(of: credit)
        let validEnd = validityEnd(of: credit)

        if let validStart, now < validStart {
            var first: DateInterval?
            if credit.period.isRecurring, let full = interval(for: credit.period, containing: validStart, openDate: openDate) {
                first = clipped(full, to: credit)
            }
            let amount = first.map { periodAmount(of: credit, for: $0) } ?? credit.amount
            return CreditStatus(state: .notStarted, interval: first, periodAmount: amount, remaining: amount, nextAvailable: validStart)
        }
        if let validEnd, now >= validEnd {
            return CreditStatus(state: .expired, periodAmount: credit.amount, remaining: .zero, deadline: validEnd)
        }

        switch credit.period {
        case .monthly, .quarterly, .semiannual, .annual, .cardmemberYear:
            guard let full = interval(for: credit.period, containing: now, openDate: openDate) else {
                return CreditStatus(state: .available, periodAmount: credit.amount, remaining: credit.amount)
            }
            let window = clipped(full, to: credit)
            let amount = periodAmount(of: credit, for: full)
            let used = usedAmount(of: credit, in: full)
            let remaining = max(.zero, amount - used)
            let state: CreditState = remaining <= .zero ? .used : (used > .zero ? .partial : .available)
            var next: Date?
            if state == .used, validEnd.map({ window.end < $0 }) ?? true {
                next = window.end
            }
            return CreditStatus(
                state: state, interval: window, periodAmount: amount, used: used, remaining: remaining,
                deadline: window.end, daysLeft: daysBetween(now, window.end), nextAvailable: next
            )

        case .multiYear:
            if let cycle = multiYearCycles(of: credit).last, now < cycle.end {
                let used = usedAmount(of: credit, in: cycle)
                let remaining = max(.zero, credit.amount - used)
                if remaining <= .zero {
                    let next: Date? = (validEnd.map { cycle.end < $0 } ?? true) ? cycle.end : nil
                    return CreditStatus(
                        state: .used, interval: cycle, periodAmount: credit.amount, used: used, remaining: .zero,
                        nextAvailable: next
                    )
                }
                return CreditStatus(
                    state: .partial, interval: cycle, periodAmount: credit.amount, used: used, remaining: remaining,
                    deadline: validEnd, daysLeft: validEnd.map { daysBetween(now, $0) }
                )
            }
            return CreditStatus(
                state: .available, periodAmount: credit.amount, remaining: credit.amount,
                deadline: validEnd, daysLeft: validEnd.map { daysBetween(now, $0) }
            )

        case .oneTime:
            let used = credit.usages.sum(\.amount)
            let remaining = max(.zero, credit.amount - used)
            let state: CreditState = remaining <= .zero ? .used : (used > .zero ? .partial : .available)
            var window: DateInterval?
            if let validStart, let validEnd { window = DateInterval(start: validStart, end: validEnd) }
            return CreditStatus(
                state: state, interval: window, periodAmount: credit.amount, used: used, remaining: remaining,
                deadline: state == .used ? nil : validEnd,
                daysLeft: state == .used ? nil : validEnd.map { daysBetween(now, $0) }
            )
        }
    }

    // MARK: Punch grid

    /// One cell per period of `year` for monthly / quarterly / semiannual credits.
    /// Periods that ended before `trackingSince` are shown as inactive rather than missed.
    public func cells(for credit: Credit, year: Int, now: Date, trackingSince: Date?) -> [PeriodCell] {
        guard [.monthly, .quarterly, .semiannual].contains(credit.period) else { return [] }
        let intervals = intervals(for: credit.period, startingInYear: year, openDate: nil)
        return intervals.enumerated().map { index, interval in
            let amount = periodAmount(of: credit, for: interval)
            let used = usedAmount(of: credit, in: interval)
            let label: String
            switch credit.period {
            case .monthly: label = "\(index + 1)"
            case .quarterly: label = "Q\(index + 1)"
            default: label = index == 0 ? "上" : "下"
            }
            let state: PeriodCellState
            if !overlapsValidity(interval, of: credit) {
                state = .inactive
            } else if amount > .zero, used >= amount {
                state = .used
            } else if interval.start > now {
                state = .future
            } else if now < interval.end {
                state = used > .zero ? .partial : .current
            } else if used > .zero {
                state = .partial
            } else if let trackingSince, interval.end <= trackingSince {
                state = .inactive
            } else {
                state = .missed
            }
            return PeriodCell(interval: interval, label: label, amount: amount, used: used, state: state)
        }
    }

    // MARK: Labels

    /// Short description of the current period, e.g. "12月", "第4季度", "下半年", "2026年".
    public func periodLabel(for credit: Credit, status: CreditStatus, now: Date) -> String {
        switch status.state {
        case .notStarted:
            return "\(DayString.full(status.nextAvailable ?? now, calendar: calendar)) 起"
        case .expired:
            return "已结束"
        default:
            break
        }
        let currentYear = year(of: now)
        switch credit.period {
        case .monthly, .quarterly, .semiannual, .annual:
            guard let start = status.interval?.start else { return credit.period.displayName }
            let c = calendar.dateComponents([.year, .month], from: start)
            let y = c.year ?? currentYear
            let m = c.month ?? 1
            let prefix = y == currentYear ? "" : "\(y)年"
            switch credit.period {
            case .monthly: return "\(prefix)\(m)月"
            case .quarterly: return "\(prefix)第\((m - 1) / 3 + 1)季度"
            case .semiannual: return "\(prefix)\(m <= 6 ? "上半年" : "下半年")"
            default: return "\(y)年"
            }
        case .cardmemberYear:
            guard let interval = status.interval else { return "会员年" }
            return "\(dotted(interval.start))–\(dotted(lastDay(beforeExclusiveEnd: interval.end)))"
        case .multiYear:
            if status.state == .used, let next = status.nextAvailable {
                return "\(DayString.full(next, calendar: calendar)) 起可再用"
            }
            return "每 \(credit.years) 年一次"
        case .oneTime:
            if let deadline = status.deadline {
                return "\(DayString.full(lastDay(beforeExclusiveEnd: deadline), calendar: calendar)) 前有效"
            }
            return "一次性"
        }
    }

    /// "2026.3.15"
    public func dotted(_ date: Date) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return "\(c.year ?? 0).\(c.month ?? 1).\(c.day ?? 1)"
    }

    /// "今天到期" / "明天到期" / "剩 27 天"
    public static func deadlineText(daysLeft: Int) -> String {
        switch daysLeft {
        case ...0: "已过期"
        case 1: "今天到期"
        case 2: "明天到期"
        default: "剩 \(daysLeft) 天"
        }
    }
}
