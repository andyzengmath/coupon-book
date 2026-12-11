import Foundation

// MARK: - Enumerations

public enum CreditCategory: String, Codable, CaseIterable, Sendable, Identifiable {
    case hotel, airline, travel, dining, delivery, rideshare, entertainment, shopping, fitness, membership, other

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .hotel: "酒店"
        case .airline: "航空"
        case .travel: "旅行"
        case .dining: "餐饮"
        case .delivery: "外卖"
        case .rideshare: "打车出行"
        case .entertainment: "娱乐订阅"
        case .shopping: "购物"
        case .fitness: "健身健康"
        case .membership: "会员"
        case .other: "其他"
        }
    }

    public var symbolName: String {
        switch self {
        case .hotel: "bed.double.fill"
        case .airline: "airplane"
        case .travel: "suitcase.fill"
        case .dining: "fork.knife"
        case .delivery: "takeoutbag.and.cup.and.straw.fill"
        case .rideshare: "car.fill"
        case .entertainment: "play.tv.fill"
        case .shopping: "bag.fill"
        case .fitness: "figure.run"
        case .membership: "checkmark.seal.fill"
        case .other: "gift.fill"
        }
    }

    public init(from decoder: any Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = CreditCategory(rawValue: raw) ?? .other
    }
}

public enum CreditPeriod: String, Codable, CaseIterable, Sendable, Identifiable {
    case monthly, quarterly, semiannual, annual, cardmemberYear, multiYear, oneTime

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .monthly: "每月"
        case .quarterly: "每季度"
        case .semiannual: "每半年"
        case .annual: "每年（自然年）"
        case .cardmemberYear: "每会员年"
        case .multiYear: "每几年一次"
        case .oneTime: "一次性"
        }
    }

    public var sectionTitle: String {
        switch self {
        case .monthly: "月度"
        case .quarterly: "季度"
        case .semiannual: "半年度"
        case .annual: "年度（自然年）"
        case .cardmemberYear: "年度（会员年）"
        case .multiYear: "多年一次"
        case .oneTime: "一次性"
        }
    }

    /// Monthly / quarterly / semiannual / annual periods follow calendar boundaries.
    public var isCalendarAligned: Bool {
        switch self {
        case .monthly, .quarterly, .semiannual, .annual: true
        default: false
        }
    }

    /// Periods that repeat on a fixed schedule (and can therefore be missed).
    public var isRecurring: Bool { isCalendarAligned || self == .cardmemberYear }

    public var sortOrder: Int { Self.allCases.firstIndex(of: self) ?? 0 }
}

public enum CreditUnit: String, Codable, CaseIterable, Sendable, Identifiable {
    case usd, count

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .usd: "美元"
        case .count: "次数 / 张数"
        }
    }
}

// MARK: - Catalog (bundled reference data)

public struct Catalog: Codable, Sendable {
    public var version: Int
    public var updated: String
    public var source: String
    public var sourceURL: String
    public var cards: [CatalogCard]

    public init(version: Int = 1, updated: String = "", source: String = "", sourceURL: String = "", cards: [CatalogCard] = []) {
        self.version = version
        self.updated = updated
        self.source = source
        self.sourceURL = sourceURL
        self.cards = cards
    }

    public static let empty = Catalog()

    public func card(id: String) -> CatalogCard? {
        cards.first { $0.id == id }
    }

    public var issuers: [String] {
        var seen = Set<String>()
        return cards.map(\.issuer).filter { seen.insert($0).inserted }
    }
}

public struct CatalogCard: Codable, Hashable, Sendable, Identifiable {
    public var id: String
    public var name: String
    public var shortName: String?
    public var nameZh: String?
    public var issuer: String
    public var annualFee: Amount
    public var colorHex: String?
    public var sourceURL: String?
    public var sourceUpdated: String?
    /// Official card designs; the first one is the default face.
    public var art: [CatalogCardArt]?
    public var credits: [CatalogCredit]

    public init(
        id: String, name: String, shortName: String? = nil, nameZh: String? = nil, issuer: String,
        annualFee: Amount, colorHex: String? = nil, sourceURL: String? = nil, sourceUpdated: String? = nil,
        art: [CatalogCardArt]? = nil, credits: [CatalogCredit]
    ) {
        self.id = id
        self.name = name
        self.shortName = shortName
        self.nameZh = nameZh
        self.issuer = issuer
        self.annualFee = annualFee
        self.colorHex = colorHex
        self.sourceURL = sourceURL
        self.sourceUpdated = sourceUpdated
        self.art = art
        self.credits = credits
    }

    public var displayName: String { shortName ?? name }

    public var defaultArt: CatalogCardArt? { art?.first }

    public func art(id: String) -> CatalogCardArt? { art?.first { $0.id == id } }
}

/// One official card design (e.g. Amex Gold vs. Rose Gold), shown as an image fetched from `url`.
public struct CatalogCardArt: Codable, Hashable, Sendable, Identifiable {
    public var id: String
    public var name: String
    public var url: String

    public init(id: String, name: String, url: String) {
        self.id = id
        self.name = name
        self.url = url
    }

    public var source: CardArtSource? { URL(string: url).map(CardArtSource.remote) }
}

/// What the user chose to show as a card's face.
public enum CardFaceStyle: Codable, Hashable, Sendable {
    /// The catalog's default design (falls back to the color face when the catalog has no art).
    case catalogDefault
    /// A specific catalog design.
    case catalogArt(id: String)
    /// An image the user imported, stored by file name in the app's card-art folder.
    case customImage(fileName: String)
    /// The plain color face.
    case color

    public var customFileName: String? {
        if case .customImage(let fileName) = self { return fileName }
        return nil
    }
}

/// Where a card face image comes from.
public enum CardArtSource: Hashable, Sendable {
    case remote(URL)
    case customFile(String)
}

public struct CatalogCredit: Codable, Hashable, Sendable, Identifiable {
    public var id: String
    /// Ids of earlier credits on the same card that this one supersedes, e.g. a $20 voucher split into two $10 ones.
    /// Syncing hands their enrollment and hidden state to the new credit.
    public var replaces: [String]?
    public var name: String
    public var nameEn: String?
    public var category: CreditCategory
    public var period: CreditPeriod
    public var periodYears: Int?
    public var unit: CreditUnit?
    public var unitLabel: String?
    public var amount: Amount
    /// Keys "1"..."12"; only meaningful for monthly credits.
    public var monthOverrides: [String: Amount]?
    public var merchants: [String]?
    public var enrollmentRequired: Bool?
    public var conditional: Bool?
    public var notes: String?
    /// "yyyy-MM-dd", first valid day (inclusive).
    public var validFrom: String?
    /// "yyyy-MM-dd", last valid day (inclusive).
    public var validUntil: String?

    public init(
        id: String, name: String, nameEn: String? = nil, category: CreditCategory, period: CreditPeriod,
        periodYears: Int? = nil, unit: CreditUnit? = nil, unitLabel: String? = nil, amount: Amount,
        monthOverrides: [String: Amount]? = nil, merchants: [String]? = nil, enrollmentRequired: Bool? = nil,
        conditional: Bool? = nil, notes: String? = nil, validFrom: String? = nil, validUntil: String? = nil,
        replaces: [String]? = nil
    ) {
        self.id = id
        self.replaces = replaces
        self.name = name
        self.nameEn = nameEn
        self.category = category
        self.period = period
        self.periodYears = periodYears
        self.unit = unit
        self.unitLabel = unitLabel
        self.amount = amount
        self.monthOverrides = monthOverrides
        self.merchants = merchants
        self.enrollmentRequired = enrollmentRequired
        self.conditional = conditional
        self.notes = notes
        self.validFrom = validFrom
        self.validUntil = validUntil
    }
}

// MARK: - User data

public struct Usage: Codable, Hashable, Sendable, Identifiable {
    public var id: UUID
    public var date: Date
    public var amount: Amount
    public var note: String

    public init(id: UUID = UUID(), date: Date, amount: Amount, note: String = "") {
        self.id = id
        self.date = date
        self.amount = amount
        self.note = note
    }

    enum CodingKeys: String, CodingKey { case id, date, amount, note }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        date = try c.decode(Date.self, forKey: .date)
        amount = try c.decode(Amount.self, forKey: .amount)
        note = try c.decodeIfPresent(String.self, forKey: .note) ?? ""
    }
}

public struct Credit: Codable, Hashable, Sendable, Identifiable {
    public var id: UUID
    public var catalogCreditID: String?
    public var name: String
    public var nameEn: String?
    public var category: CreditCategory
    public var period: CreditPeriod
    public var periodYears: Int?
    public var unit: CreditUnit
    public var unitLabel: String?
    public var amount: Amount
    public var monthOverrides: [Int: Amount]
    public var merchants: [String]
    public var enrollmentRequired: Bool
    public var isEnrolled: Bool
    public var conditional: Bool
    public var notes: String
    /// Start of the first valid day (inclusive).
    public var validFrom: Date?
    /// Start of the last valid day (inclusive).
    public var validUntil: Date?
    public var isHidden: Bool
    public var removedFromCatalog: Bool
    /// The user edited the definition of a catalog credit; catalog sync leaves the definition alone.
    public var isCustomized: Bool
    /// The user's own note (e.g. which airline was selected); never touched by catalog sync.
    public var userNote: String
    public var usages: [Usage]

    public init(
        id: UUID = UUID(), catalogCreditID: String? = nil, name: String, nameEn: String? = nil,
        category: CreditCategory = .other, period: CreditPeriod = .annual, periodYears: Int? = nil,
        unit: CreditUnit = .usd, unitLabel: String? = nil, amount: Amount, monthOverrides: [Int: Amount] = [:],
        merchants: [String] = [], enrollmentRequired: Bool = false, isEnrolled: Bool = false,
        conditional: Bool = false, notes: String = "", validFrom: Date? = nil, validUntil: Date? = nil,
        isHidden: Bool = false, removedFromCatalog: Bool = false, isCustomized: Bool = false, userNote: String = "",
        usages: [Usage] = []
    ) {
        self.id = id
        self.catalogCreditID = catalogCreditID
        self.name = name
        self.nameEn = nameEn
        self.category = category
        self.period = period
        self.periodYears = periodYears
        self.unit = unit
        self.unitLabel = unitLabel
        self.amount = amount
        self.monthOverrides = monthOverrides
        self.merchants = merchants
        self.enrollmentRequired = enrollmentRequired
        self.isEnrolled = isEnrolled
        self.conditional = conditional
        self.notes = notes
        self.validFrom = validFrom
        self.validUntil = validUntil
        self.isHidden = isHidden
        self.removedFromCatalog = removedFromCatalog
        self.isCustomized = isCustomized
        self.userNote = userNote
        self.usages = usages
    }

    enum CodingKeys: String, CodingKey {
        case id, catalogCreditID, name, nameEn, category, period, periodYears, unit, unitLabel, amount,
             monthOverrides, merchants, enrollmentRequired, isEnrolled, conditional, notes, validFrom,
             validUntil, isHidden, removedFromCatalog, isCustomized, userNote, usages
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        catalogCreditID = try c.decodeIfPresent(String.self, forKey: .catalogCreditID)
        name = try c.decode(String.self, forKey: .name)
        nameEn = try c.decodeIfPresent(String.self, forKey: .nameEn)
        category = try c.decodeIfPresent(CreditCategory.self, forKey: .category) ?? .other
        period = try c.decode(CreditPeriod.self, forKey: .period)
        periodYears = try c.decodeIfPresent(Int.self, forKey: .periodYears)
        unit = try c.decodeIfPresent(CreditUnit.self, forKey: .unit) ?? .usd
        unitLabel = try c.decodeIfPresent(String.self, forKey: .unitLabel)
        amount = try c.decode(Amount.self, forKey: .amount)
        monthOverrides = try c.decodeIfPresent([Int: Amount].self, forKey: .monthOverrides) ?? [:]
        merchants = try c.decodeIfPresent([String].self, forKey: .merchants) ?? []
        enrollmentRequired = try c.decodeIfPresent(Bool.self, forKey: .enrollmentRequired) ?? false
        isEnrolled = try c.decodeIfPresent(Bool.self, forKey: .isEnrolled) ?? false
        conditional = try c.decodeIfPresent(Bool.self, forKey: .conditional) ?? false
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
        validFrom = try c.decodeIfPresent(Date.self, forKey: .validFrom)
        validUntil = try c.decodeIfPresent(Date.self, forKey: .validUntil)
        isHidden = try c.decodeIfPresent(Bool.self, forKey: .isHidden) ?? false
        removedFromCatalog = try c.decodeIfPresent(Bool.self, forKey: .removedFromCatalog) ?? false
        isCustomized = try c.decodeIfPresent(Bool.self, forKey: .isCustomized) ?? false
        userNote = try c.decodeIfPresent(String.self, forKey: .userNote) ?? ""
        usages = try c.decodeIfPresent([Usage].self, forKey: .usages) ?? []
    }

    public var isFromCatalog: Bool { catalogCreditID != nil }

    public var totalUsed: Amount { usages.sum(\.amount) }

    public var years: Int { max(1, periodYears ?? 1) }

    public var needsEnrollment: Bool { enrollmentRequired && !isEnrolled }

    /// Amount for a period starting in `month` (1...12); month overrides only apply to monthly credits.
    public func amount(forMonth month: Int) -> Amount {
        if period == .monthly, let override = monthOverrides[month] { return override }
        return amount
    }

    public func format(_ value: Amount) -> String {
        switch unit {
        case .usd: value.usdString
        case .count: "\(value.plainNumberString) \(unitLabel ?? "次")"
        }
    }

    /// e.g. "每月 $15（12月 $35）", "每 4 年 $120", "每会员年 1 晚"
    public var scheduleDescription: String {
        let base: String
        switch period {
        case .multiYear: base = "每 \(years) 年 \(format(amount))"
        case .annual: base = "每年 \(format(amount))"
        default: base = "\(period.displayName) \(format(amount))"
        }
        guard period == .monthly, !monthOverrides.isEmpty else { return base }
        let extras = monthOverrides.keys.sorted().compactMap { month -> String? in
            guard let value = monthOverrides[month], value != amount else { return nil }
            return "\(month)月 \(format(value))"
        }
        return extras.isEmpty ? base : "\(base)（\(extras.joined(separator: "，"))）"
    }
}

public struct UserCard: Codable, Hashable, Sendable, Identifiable {
    public var id: UUID
    public var catalogID: String?
    public var name: String
    public var shortName: String?
    public var nickname: String
    public var issuer: String
    public var last4: String
    public var annualFee: Amount
    /// Annual fee from the catalog when last synced; sync only updates `annualFee` while the user hasn't changed it.
    public var catalogAnnualFee: Amount?
    public var colorHex: String
    public var faceStyle: CardFaceStyle
    public var openDate: Date?
    public var sourceURL: String?
    public var credits: [Credit]
    public var isArchived: Bool
    public var notes: String
    public var createdAt: Date

    public init(
        id: UUID = UUID(), catalogID: String? = nil, name: String, shortName: String? = nil, nickname: String = "",
        issuer: String = "", last4: String = "", annualFee: Amount = .zero, catalogAnnualFee: Amount? = nil,
        colorHex: String = HexColor.defaultCard, faceStyle: CardFaceStyle = .catalogDefault, openDate: Date? = nil,
        sourceURL: String? = nil, credits: [Credit] = [], isArchived: Bool = false, notes: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.catalogID = catalogID
        self.name = name
        self.shortName = shortName
        self.nickname = nickname
        self.issuer = issuer
        self.last4 = last4
        self.annualFee = annualFee
        self.catalogAnnualFee = catalogAnnualFee
        self.colorHex = colorHex
        self.faceStyle = faceStyle
        self.openDate = openDate
        self.sourceURL = sourceURL
        self.credits = credits
        self.isArchived = isArchived
        self.notes = notes
        self.createdAt = createdAt
    }

    enum CodingKeys: String, CodingKey {
        case id, catalogID, name, shortName, nickname, issuer, last4, annualFee, catalogAnnualFee, colorHex,
             faceStyle, openDate, sourceURL, credits, isArchived, notes, createdAt
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        catalogID = try c.decodeIfPresent(String.self, forKey: .catalogID)
        name = try c.decode(String.self, forKey: .name)
        shortName = try c.decodeIfPresent(String.self, forKey: .shortName)
        nickname = try c.decodeIfPresent(String.self, forKey: .nickname) ?? ""
        issuer = try c.decodeIfPresent(String.self, forKey: .issuer) ?? ""
        last4 = try c.decodeIfPresent(String.self, forKey: .last4) ?? ""
        annualFee = try c.decodeIfPresent(Amount.self, forKey: .annualFee) ?? .zero
        catalogAnnualFee = try c.decodeIfPresent(Amount.self, forKey: .catalogAnnualFee)
        colorHex = try c.decodeIfPresent(String.self, forKey: .colorHex) ?? HexColor.defaultCard
        // A face style this version can't read must not make the whole data file unreadable.
        faceStyle = (try? c.decodeIfPresent(CardFaceStyle.self, forKey: .faceStyle)) ?? .catalogDefault
        openDate = try c.decodeIfPresent(Date.self, forKey: .openDate)
        sourceURL = try c.decodeIfPresent(String.self, forKey: .sourceURL)
        credits = try c.decodeIfPresent([Credit].self, forKey: .credits) ?? []
        isArchived = try c.decodeIfPresent(Bool.self, forKey: .isArchived) ?? false
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
    }

    public var displayName: String {
        if !nickname.isEmpty { return nickname }
        return shortName ?? name
    }

    public var displayNameWithLast4: String {
        last4.isEmpty ? displayName : "\(displayName) ·\(last4)"
    }

    public var visibleCredits: [Credit] { credits.filter { !$0.isHidden } }

    /// Card-member-year credits need an account-open date to know when they reset.
    public var needsOpenDate: Bool {
        openDate == nil && credits.contains { $0.period == .cardmemberYear && !$0.isHidden }
    }

    public func credit(id: UUID) -> Credit? { credits.first { $0.id == id } }

    /// The image to show as this card's face, or nil for the color face.
    /// A catalog design that no longer exists falls back to the catalog's default design.
    public func artSource(catalogCard: CatalogCard?) -> CardArtSource? {
        switch faceStyle {
        case .color:
            return nil
        case .customImage(let fileName):
            return .customFile(fileName)
        case .catalogDefault:
            return catalogCard?.defaultArt?.source
        case .catalogArt(let artID):
            return (catalogCard?.art(id: artID) ?? catalogCard?.defaultArt)?.source
        }
    }
}

public struct AppSettings: Codable, Hashable, Sendable {
    public var remindersEnabled: Bool
    /// Remind when this many days are left (counting the last day).
    public var reminderDaysBefore: Int
    /// Also remind on the morning of the last day.
    public var remindOnLastDay: Bool
    public var reminderHour: Int
    public var showMenuBarExtra: Bool

    public init(
        remindersEnabled: Bool = true, reminderDaysBefore: Int = 3, remindOnLastDay: Bool = true, reminderHour: Int = 9,
        showMenuBarExtra: Bool = true
    ) {
        self.remindersEnabled = remindersEnabled
        self.reminderDaysBefore = reminderDaysBefore
        self.remindOnLastDay = remindOnLastDay
        self.reminderHour = reminderHour
        self.showMenuBarExtra = showMenuBarExtra
    }

    enum CodingKeys: String, CodingKey {
        case remindersEnabled, reminderDaysBefore, remindOnLastDay, reminderHour, showMenuBarExtra
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = AppSettings()
        remindersEnabled = try c.decodeIfPresent(Bool.self, forKey: .remindersEnabled) ?? defaults.remindersEnabled
        reminderDaysBefore = try c.decodeIfPresent(Int.self, forKey: .reminderDaysBefore) ?? defaults.reminderDaysBefore
        remindOnLastDay = try c.decodeIfPresent(Bool.self, forKey: .remindOnLastDay) ?? defaults.remindOnLastDay
        reminderHour = try c.decodeIfPresent(Int.self, forKey: .reminderHour) ?? defaults.reminderHour
        showMenuBarExtra = try c.decodeIfPresent(Bool.self, forKey: .showMenuBarExtra) ?? defaults.showMenuBarExtra
    }
}

public struct AppData: Codable, Sendable {
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int
    public var cards: [UserCard]
    public var settings: AppSettings

    public init(schemaVersion: Int = AppData.currentSchemaVersion, cards: [UserCard] = [], settings: AppSettings = AppSettings()) {
        self.schemaVersion = schemaVersion
        self.cards = cards
        self.settings = settings
    }

    enum CodingKeys: String, CodingKey { case schemaVersion, cards, settings }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try c.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? AppData.currentSchemaVersion
        cards = try c.decodeIfPresent([UserCard].self, forKey: .cards) ?? []
        settings = try c.decodeIfPresent(AppSettings.self, forKey: .settings) ?? AppSettings()
    }

    public static let empty = AppData()

    public var activeCards: [UserCard] { cards.filter { !$0.isArchived } }
}

// MARK: - Day strings ("yyyy-MM-dd") without DateFormatter

public enum DayString {
    public static func date(from string: String, calendar: Calendar) -> Date? {
        let parts = string.split(separator: "-")
        guard parts.count == 3,
              let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2]),
              let date = calendar.date(from: DateComponents(year: year, month: month, day: day))
        else { return nil }
        let check = calendar.dateComponents([.year, .month, .day], from: date)
        guard check.year == year, check.month == month, check.day == day else { return nil }
        return date
    }

    public static func string(from date: Date, calendar: Calendar) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        let month = c.month ?? 1, day = c.day ?? 1
        return "\(c.year ?? 0)-\(month < 10 ? "0" : "")\(month)-\(day < 10 ? "0" : "")\(day)"
    }

    /// "12月31日"
    public static func monthDay(_ date: Date, calendar: Calendar) -> String {
        let c = calendar.dateComponents([.month, .day], from: date)
        return "\(c.month ?? 1)月\(c.day ?? 1)日"
    }

    /// "2026年12月31日"
    public static func full(_ date: Date, calendar: Calendar) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return "\(c.year ?? 0)年\(c.month ?? 1)月\(c.day ?? 1)日"
    }
}
