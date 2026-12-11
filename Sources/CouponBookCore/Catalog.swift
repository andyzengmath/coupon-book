import Foundation

// MARK: - Loading

public enum CatalogLoader {
    /// The packaged app ships `catalog.json` in Contents/Resources; `swift run` and `swift test` use the SwiftPM
    /// resource bundle. `Bundle.module` traps when its bundle is missing, so it is only consulted as a fallback.
    public static var bundledURL: URL? {
        if let url = Bundle.main.url(forResource: "catalog", withExtension: "json") { return url }
        return Bundle.module.url(forResource: "catalog", withExtension: "json")
    }

    public static func decode(_ data: Data) throws -> Catalog {
        try JSONDecoder().decode(Catalog.self, from: data)
    }

    public static func load(from url: URL) throws -> Catalog {
        try decode(Data(contentsOf: url))
    }

    public static func loadBundled() throws -> Catalog {
        guard let url = bundledURL else { throw CocoaError(.fileNoSuchFile) }
        return try load(from: url)
    }

    /// A readable catalog at `overrideURL` wins over the bundled one; any problem comes back as `warning`.
    public static func loadPreferred(overrideURL: URL?) -> (catalog: Catalog, warning: String?) {
        var warnings: [String] = []
        if let overrideURL, FileManager.default.fileExists(atPath: overrideURL.path) {
            do {
                let catalog = try load(from: overrideURL)
                let issues = CatalogValidator.validate(catalog)
                if !issues.isEmpty {
                    let sample = issues.prefix(3).map(\.description).joined(separator: "；")
                    warnings.append("自定义福利目录有 \(issues.count) 处问题（\(sample)）")
                }
                return (catalog, warnings.isEmpty ? nil : warnings.joined(separator: "\n"))
            } catch {
                warnings.append("自定义福利目录 \(overrideURL.path) 无法读取，已改用内置版本：\(ErrorText.describe(error))")
            }
        }
        do {
            return (try loadBundled(), warnings.isEmpty ? nil : warnings.joined(separator: "\n"))
        } catch {
            warnings.append("内置福利目录无法读取：\(ErrorText.describe(error))")
            return (.empty, warnings.joined(separator: "\n"))
        }
    }
}

// MARK: - Validation

public struct CatalogIssue: Sendable, Hashable, CustomStringConvertible {
    public var cardID: String?
    public var creditID: String?
    public var message: String

    public init(cardID: String? = nil, creditID: String? = nil, message: String) {
        self.cardID = cardID
        self.creditID = creditID
        self.message = message
    }

    public var description: String {
        let location = [cardID, creditID].compactMap { $0 }.joined(separator: "/")
        return location.isEmpty ? message : "\(location)：\(message)"
    }
}

public enum CatalogValidator {
    public static let guideHosts: Set<String> = ["www.uscreditcardguide.com", "uscreditcardguide.com"]

    public static func validate(_ catalog: Catalog, calendar: Calendar = .couponBook) -> [CatalogIssue] {
        var issues: [CatalogIssue] = []
        var cardIDs = Set<String>()
        for card in catalog.cards {
            func report(_ message: String, credit: String? = nil) {
                issues.append(CatalogIssue(cardID: card.id, creditID: credit, message: message))
            }
            if card.id.isEmpty { report("卡片 id 为空") }
            if !cardIDs.insert(card.id).inserted { report("卡片 id 重复") }
            if isBlank(card.name) { report("卡名为空") }
            if isBlank(card.issuer) { report("发卡行为空") }
            if card.annualFee < .zero { report("年费为负数") }
            if let hex = card.colorHex, !HexColor.isValid(hex) { report("颜色 \(hex) 不是 #RRGGBB") }
            if let url = card.sourceURL, !isGuideURL(url) { report("来源链接 \(url) 不在 uscreditcardguide.com") }

            var artIDs = Set<String>()
            for art in card.art ?? [] {
                if isBlank(art.id) { report("卡面 id 为空") }
                if !artIDs.insert(art.id).inserted { report("卡面 id \(art.id) 重复") }
                if isBlank(art.name) { report("卡面 \(art.id) 名称为空") }
                if !isHTTPSURL(art.url) { report("卡面 \(art.id) 的图片链接 \(art.url) 不是 https") }
            }

            var creditIDs = Set<String>()
            let liveCreditIDs = Set(card.credits.map(\.id))
            for credit in card.credits {
                func flag(_ message: String) { report(message, credit: credit.id) }
                if credit.id.isEmpty { flag("福利 id 为空") }
                if !creditIDs.insert(credit.id).inserted { flag("福利 id 在同一张卡内重复") }
                if isBlank(credit.name) { flag("福利名称为空") }
                if !credit.amount.isPositive { flag("金额必须大于 0") }
                if (credit.unit ?? .usd) == .count, !credit.amount.isWhole { flag("次数必须是整数") }
                for old in credit.replaces ?? [] where liveCreditIDs.contains(old) {
                    flag("replaces 里的 \(old) 仍是本卡的福利")
                }

                if credit.period == .multiYear {
                    if (credit.periodYears ?? 0) < 2 { flag("多年周期需要 periodYears ≥ 2") }
                } else if credit.periodYears != nil {
                    flag("periodYears 只用于多年周期")
                }

                if let overrides = credit.monthOverrides, !overrides.isEmpty {
                    if credit.period != .monthly { flag("monthOverrides 只用于按月福利") }
                    for (key, value) in overrides {
                        if Int(key).map({ (1...12).contains($0) }) != true { flag("monthOverrides 的键 \(key) 不是 1–12") }
                        if value < .zero { flag("monthOverrides[\(key)] 为负数") }
                    }
                }

                let from = credit.validFrom.map { (raw: $0, date: DayString.date(from: $0, calendar: calendar)) }
                let until = credit.validUntil.map { (raw: $0, date: DayString.date(from: $0, calendar: calendar)) }
                if let from, from.date == nil { flag("validFrom \(from.raw) 不是有效日期") }
                if let until, until.date == nil { flag("validUntil \(until.raw) 不是有效日期") }
                if let start = from?.date, let end = until?.date, start > end { flag("validFrom 晚于 validUntil") }
            }
        }
        return issues
    }

    public static func isGuideURL(_ string: String) -> Bool {
        guard let url = URL(string: string), url.scheme == "https", let host = url.host?.lowercased() else { return false }
        return guideHosts.contains(host)
    }

    static func isHTTPSURL(_ string: String) -> Bool {
        guard let url = URL(string: string), url.scheme == "https", let host = url.host, !host.isEmpty else { return false }
        return true
    }

    private static func isBlank(_ string: String) -> Bool {
        string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

// MARK: - Creating cards from the catalog

public enum CardFactory {
    /// A new user card from a catalog card. Credits outside `selectedCreditIDs` start hidden (nil selects all).
    public static func makeCard(
        from catalogCard: CatalogCard, selectedCreditIDs: Set<String>? = nil, openDate: Date? = nil,
        last4: String = "", nickname: String = "", createdAt: Date = Date(), calendar: Calendar = .couponBook
    ) -> UserCard {
        let credits = catalogCard.credits.map { item in
            var credit = makeCredit(from: item, calendar: calendar)
            if let selectedCreditIDs { credit.isHidden = !selectedCreditIDs.contains(item.id) }
            return credit
        }
        return UserCard(
            catalogID: catalogCard.id, name: catalogCard.name, shortName: catalogCard.shortName, nickname: nickname,
            issuer: catalogCard.issuer, last4: last4, annualFee: catalogCard.annualFee,
            catalogAnnualFee: catalogCard.annualFee,
            colorHex: HexColor.normalized(catalogCard.colorHex) ?? HexColor.defaultCard, openDate: openDate,
            sourceURL: catalogCard.sourceURL, credits: credits, createdAt: createdAt
        )
    }

    public static func makeCredit(from item: CatalogCredit, calendar: Calendar = .couponBook) -> Credit {
        var credit = Credit(catalogCreditID: item.id, name: item.name, amount: item.amount)
        applyDefinition(of: item, to: &credit, calendar: calendar)
        return credit
    }

    /// Copies what the catalog defines; ids, usages, enrollment, visibility and the user's note stay as they are.
    static func applyDefinition(of item: CatalogCredit, to credit: inout Credit, calendar: Calendar) {
        credit.name = item.name
        credit.nameEn = item.nameEn
        credit.category = item.category
        credit.period = item.period
        credit.periodYears = item.periodYears
        credit.unit = item.unit ?? .usd
        credit.unitLabel = item.unitLabel
        credit.amount = item.amount
        credit.monthOverrides = monthOverrides(from: item.monthOverrides)
        credit.merchants = item.merchants ?? []
        credit.enrollmentRequired = item.enrollmentRequired ?? false
        credit.conditional = item.conditional ?? false
        credit.notes = item.notes ?? ""
        credit.validFrom = item.validFrom.flatMap { DayString.date(from: $0, calendar: calendar) }
        credit.validUntil = item.validUntil.flatMap { DayString.date(from: $0, calendar: calendar) }
    }

    static func monthOverrides(from raw: [String: Amount]?) -> [Int: Amount] {
        var result: [Int: Amount] = [:]
        for (key, value) in raw ?? [:] {
            if let month = Int(key), (1...12).contains(month) { result[month] = value }
        }
        return result
    }
}

// MARK: - Keeping cards in step with catalog updates

public struct SyncReport: Sendable, Equatable {
    public var added: [String] = []
    public var updated: [String] = []
    public var removed: [String] = []
    public var oldAnnualFee: Amount?
    public var newAnnualFee: Amount?

    public init() {}

    public var annualFeeChanged: Bool { oldAnnualFee != nil && oldAnnualFee != newAnnualFee }
    public var isEmpty: Bool { added.isEmpty && updated.isEmpty && removed.isEmpty && !annualFeeChanged }

    /// "新增 2 项、更新 1 项、年费 $695 → $795"
    public var summary: String {
        var parts: [String] = []
        if !added.isEmpty { parts.append("新增 \(added.count) 项") }
        if !updated.isEmpty { parts.append("更新 \(updated.count) 项") }
        if !removed.isEmpty { parts.append("\(removed.count) 项已从福利目录移除") }
        if annualFeeChanged, let oldAnnualFee, let newAnnualFee {
            parts.append("年费 \(oldAnnualFee.usdString) → \(newAnnualFee.usdString)")
        }
        return parts.joined(separator: "、")
    }
}

public enum CatalogSync {
    /// Applies catalog changes to a card created from it. Usages, enrollment, visibility, notes, colors, card face,
    /// nickname, last 4 digits, open date and credits the user customized are never touched; the annual fee only
    /// follows the catalog while the user hasn't overridden it.
    ///
    /// A credit the catalog dropped (or replaced, e.g. one $20 voucher split into two $10 ones) is deleted when it
    /// holds nothing of the user's — no usages, no note, no customization. Otherwise it stays, flagged
    /// `removedFromCatalog`, so the user's records survive. New credits that list it in `replaces` start out
    /// enrolled if it was enrolled, and hidden if everything they replace was hidden.
    @discardableResult
    public static func sync(card: inout UserCard, with catalogCard: CatalogCard, calendar: Calendar = .couponBook) -> SyncReport {
        var report = SyncReport()
        let previousCredits = card.credits
        card.name = catalogCard.name
        card.shortName = catalogCard.shortName
        card.issuer = catalogCard.issuer
        card.sourceURL = catalogCard.sourceURL
        if card.catalogAnnualFee == nil || card.catalogAnnualFee == card.annualFee, card.annualFee != catalogCard.annualFee {
            report.oldAnnualFee = card.annualFee
            report.newAnnualFee = catalogCard.annualFee
            card.annualFee = catalogCard.annualFee
        }
        card.catalogAnnualFee = catalogCard.annualFee

        let items = Dictionary(catalogCard.credits.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var matched = Set<String>()
        var dropped = Set<UUID>()
        for index in card.credits.indices {
            guard let catalogCreditID = card.credits[index].catalogCreditID else { continue }
            guard let item = items[catalogCreditID] else {
                let credit = card.credits[index]
                if credit.usages.isEmpty, credit.userNote.isEmpty, !credit.isCustomized {
                    dropped.insert(credit.id)
                    report.removed.append(credit.name)
                } else if !credit.removedFromCatalog {
                    card.credits[index].removedFromCatalog = true
                    report.removed.append(credit.name)
                }
                continue
            }
            matched.insert(catalogCreditID)
            let before = card.credits[index]
            card.credits[index].removedFromCatalog = false
            if !before.isCustomized {
                CardFactory.applyDefinition(of: item, to: &card.credits[index], calendar: calendar)
            }
            if card.credits[index] != before { report.updated.append(card.credits[index].name) }
        }
        if !dropped.isEmpty { card.credits.removeAll { dropped.contains($0.id) } }
        for item in catalogCard.credits where !matched.contains(item.id) {
            var credit = CardFactory.makeCredit(from: item, calendar: calendar)
            let replaced = Set(item.replaces ?? [])
            let predecessors = previousCredits.filter { $0.catalogCreditID.map(replaced.contains) == true }
            if !predecessors.isEmpty {
                credit.isEnrolled = predecessors.contains(where: \.isEnrolled)
                credit.isHidden = predecessors.allSatisfy(\.isHidden)
            }
            card.credits.append(credit)
            matched.insert(item.id)
            report.added.append(item.name)
        }
        return report
    }

    /// Syncs every card that came from `catalog`; returns the non-empty reports keyed by card id.
    public static func sync(cards: inout [UserCard], with catalog: Catalog, calendar: Calendar = .couponBook) -> [UUID: SyncReport] {
        var reports: [UUID: SyncReport] = [:]
        for index in cards.indices {
            guard let catalogID = cards[index].catalogID, let catalogCard = catalog.card(id: catalogID) else { continue }
            let report = sync(card: &cards[index], with: catalogCard, calendar: calendar)
            if !report.isEmpty { reports[cards[index].id] = report }
        }
        return reports
    }
}
