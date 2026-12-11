import Foundation
import Testing
@testable import CouponBookCore

private func catalogCredit(
    _ id: String, name: String? = nil, period: CreditPeriod = .annual, amount: Amount = 100
) -> CatalogCredit {
    CatalogCredit(id: id, name: name ?? id.uppercased(), category: .other, period: period, amount: amount)
}

private func catalogCard(
    _ id: String = "x", annualFee: Amount = 695, colorHex: String? = "#8A8F99", credits: [CatalogCredit]
) -> CatalogCard {
    CatalogCard(
        id: id, name: "Card \(id)", shortName: id.uppercased(), issuer: "Issuer", annualFee: annualFee, colorHex: colorHex,
        sourceURL: "https://www.uscreditcardguide.com/\(id)/", credits: credits
    )
}

@Suite struct BundledCatalogTests {
    @Test func bundledCatalogLoadsAndPassesValidation() throws {
        let catalog = try CatalogLoader.loadBundled()
        #expect(!catalog.cards.isEmpty)
        let issues = CatalogValidator.validate(catalog)
        #expect(issues.isEmpty, "\(issues.prefix(10).map(\.description))")
    }
}

@Suite struct CatalogValidatorTests {
    private func messages(_ card: CatalogCard) -> [String] {
        CatalogValidator.validate(Catalog(cards: [card])).map(\.message)
    }

    private func messages(_ credit: CatalogCredit) -> [String] {
        messages(catalogCard(credits: [credit]))
    }

    @Test func validCardHasNoIssues() {
        #expect(messages(catalogCard(credits: [catalogCredit("c1")])).isEmpty)
        // Cards without trackable credits (plain cashback cards) are listed so they can still be added.
        #expect(messages(catalogCard(credits: [])).isEmpty)
    }

    @Test func cardProblemsAreReportedOnTheCard() {
        var card = catalogCard(credits: [catalogCredit("c1")])
        card.id = ""
        card.name = "  "
        card.issuer = ""
        card.annualFee = Amount(hundredths: -100)
        #expect(messages(card) == ["卡片 id 为空", "卡名为空", "发卡行为空", "年费为负数"])

        #expect(messages(catalogCard(colorHex: "blue", credits: [catalogCredit("c1")])) == ["颜色 blue 不是 #RRGGBB"])

        for url in ["http://www.uscreditcardguide.com/x", "https://example.com/x"] {
            var linked = catalogCard(credits: [catalogCredit("c1")])
            linked.sourceURL = url
            #expect(messages(linked) == ["来源链接 \(url) 不在 uscreditcardguide.com"])
        }
    }

    @Test func cardArtNeedsUniqueIDsNamesAndHTTPSLinks() {
        var card = catalogCard(credits: [catalogCredit("c1")])
        card.art = [
            CatalogCardArt(id: "gold", name: "金色", url: "https://example.com/gold.png"),
            CatalogCardArt(id: "rose", name: "玫瑰金", url: "https://example.com/rose.png"),
        ]
        #expect(messages(card).isEmpty)

        card.art = [
            CatalogCardArt(id: "gold", name: "金色", url: "https://example.com/gold.png"),
            CatalogCardArt(id: "gold", name: " ", url: "http://example.com/x.png"),
            CatalogCardArt(id: "", name: "无", url: "https://example.com/y.png"),
            CatalogCardArt(id: "bad", name: "坏", url: "not a url"),
        ]
        #expect(messages(card) == [
            "卡面 id gold 重复", "卡面 gold 名称为空", "卡面 gold 的图片链接 http://example.com/x.png 不是 https",
            "卡面 id 为空", "卡面 bad 的图片链接 not a url 不是 https",
        ])
    }

    @Test func duplicateCardIDIsReportedOnTheSecondCard() {
        let catalog = Catalog(cards: [
            catalogCard("x", credits: [catalogCredit("c1")]), catalogCard("x", credits: [catalogCredit("c2")]),
        ])
        #expect(CatalogValidator.validate(catalog) == [CatalogIssue(cardID: "x", message: "卡片 id 重复")])
    }

    @Test func creditProblemsAreReportedOnTheCredit() {
        let issues = CatalogValidator.validate(Catalog(cards: [catalogCard(credits: [catalogCredit("c1", amount: 0)])]))
        #expect(issues == [CatalogIssue(cardID: "x", creditID: "c1", message: "金额必须大于 0")])
        #expect(issues.first?.description == "x/c1：金额必须大于 0")

        #expect(messages(catalogCredit("", name: " ")) == ["福利 id 为空", "福利名称为空"])
        #expect(messages(catalogCard(credits: [catalogCredit("c1"), catalogCredit("c1")])) == ["福利 id 在同一张卡内重复"])

        var count = catalogCredit("c1", amount: 1.5)
        count.unit = .count
        #expect(messages(count) == ["次数必须是整数"])

        var split = catalogCredit("c1-a")
        split.replaces = ["c1", "gone"]
        #expect(messages(catalogCard(credits: [catalogCredit("c1"), split])) == ["replaces 里的 c1 仍是本卡的福利"])
    }

    @Test func periodYearsOnlyBelongToMultiYearCredits() {
        #expect(messages(catalogCredit("c1", period: .multiYear)) == ["多年周期需要 periodYears ≥ 2"])

        var oneYear = catalogCredit("c1", period: .multiYear)
        oneYear.periodYears = 1
        #expect(messages(oneYear) == ["多年周期需要 periodYears ≥ 2"])

        var fourYears = catalogCredit("c1", period: .multiYear)
        fourYears.periodYears = 4
        #expect(messages(fourYears).isEmpty)

        var annual = catalogCredit("c1")
        annual.periodYears = 4
        #expect(messages(annual) == ["periodYears 只用于多年周期"])
    }

    @Test func monthOverridesNeedMonthlyCreditsValidMonthsAndNonNegativeAmounts() {
        var annual = catalogCredit("c1")
        annual.monthOverrides = ["12": 35]
        #expect(messages(annual) == ["monthOverrides 只用于按月福利"])

        var badMonth = catalogCredit("c1", period: .monthly, amount: 15)
        badMonth.monthOverrides = ["13": 50]
        #expect(messages(badMonth) == ["monthOverrides 的键 13 不是 1–12"])

        var negative = catalogCredit("c1", period: .monthly, amount: 15)
        negative.monthOverrides = ["12": Amount(hundredths: -500)]
        #expect(messages(negative) == ["monthOverrides[12] 为负数"])

        var december = catalogCredit("c1", period: .monthly, amount: 15)
        december.monthOverrides = ["12": 35]
        #expect(messages(december).isEmpty)
    }

    @Test func validityDatesMustParseAndBeInOrder() {
        var impossible = catalogCredit("c1")
        impossible.validFrom = "2026-02-30"
        impossible.validUntil = "soon"
        #expect(messages(impossible) == ["validFrom 2026-02-30 不是有效日期", "validUntil soon 不是有效日期"])

        var reversed = catalogCredit("c1")
        reversed.validFrom = "2027-01-01"
        reversed.validUntil = "2026-12-31"
        #expect(messages(reversed) == ["validFrom 晚于 validUntil"])

        var sameDay = catalogCredit("c1")
        sameDay.validFrom = "2026-12-31"
        sameDay.validUntil = "2026-12-31"
        #expect(messages(sameDay).isEmpty)
    }

    @Test func onlyHTTPSGuideLinksCount() {
        #expect(CatalogValidator.isGuideURL("https://www.uscreditcardguide.com/amex-platinum/"))
        #expect(CatalogValidator.isGuideURL("https://USCreditCardGuide.com/x"))
        #expect(!CatalogValidator.isGuideURL("https://uscreditcardguide.com.evil.example/x"))
        #expect(!CatalogValidator.isGuideURL("not a url"))
    }
}

@Suite struct CardFactoryTests {
    private let platinum: CatalogCard = {
        var uber = CatalogCredit(
            id: "uber", name: "Uber Cash", category: .rideshare, period: .monthly, amount: 15,
            monthOverrides: ["12": 35, "13": 50], merchants: ["Uber", "Uber Eats"], enrollmentRequired: true
        )
        uber.notes = "需绑定 Uber 账户"
        let saks = CatalogCredit(id: "saks", name: "Saks", category: .shopping, period: .semiannual, amount: 50)
        let clear = CatalogCredit(
            id: "clear", name: "CLEAR+", category: .travel, period: .annual, amount: 219, validFrom: "2027-07-15"
        )
        return CatalogCard(
            id: "amex-platinum", name: "The Platinum Card", shortName: "Platinum", issuer: "American Express",
            annualFee: 895, colorHex: "8a8f99", sourceURL: "https://www.uscreditcardguide.com/amex-platinum/",
            credits: [uber, saks, clear]
        )
    }()

    @Test func newCardCopiesTheCatalogAndHidesUnselectedCredits() throws {
        let card = CardFactory.makeCard(
            from: platinum, selectedCreditIDs: ["uber", "clear"], openDate: nyDay(2025, 1, 3), last4: "1004",
            nickname: "主卡", createdAt: nyDate(2026, 12, 5), calendar: nyCalendar
        )
        #expect(card.catalogID == "amex-platinum")
        #expect(card.displayName == "主卡")
        #expect(card.shortName == "Platinum")
        #expect(card.issuer == "American Express")
        #expect(card.last4 == "1004")
        #expect(card.annualFee == 895)
        #expect(card.catalogAnnualFee == 895)
        #expect(card.colorHex == "#8A8F99")
        #expect(card.openDate == nyDay(2025, 1, 3))
        #expect(card.createdAt == nyDate(2026, 12, 5))
        #expect(card.sourceURL == platinum.sourceURL)
        #expect(card.credits.map(\.catalogCreditID) == ["uber", "saks", "clear"])
        #expect(card.credits.map(\.isHidden) == [false, true, false])

        let uber = try #require(card.credits.first)
        #expect(uber.monthOverrides == [12: 35])
        #expect(uber.amount(forMonth: 12) == 35)
        #expect(uber.merchants == ["Uber", "Uber Eats"])
        #expect(uber.enrollmentRequired)
        #expect(!uber.isEnrolled)
        #expect(uber.notes == "需绑定 Uber 账户")
        #expect(uber.unit == .usd)
        #expect(card.credits[2].validFrom == nyDay(2027, 7, 15))
    }

    @Test func noSelectionKeepsEveryCreditAndBadColorsFallBack() {
        var card = platinum
        card.colorHex = "blue"
        let made = CardFactory.makeCard(from: card, calendar: nyCalendar)
        #expect(made.credits.allSatisfy { !$0.isHidden })
        #expect(made.colorHex == HexColor.defaultCard)
        #expect(made.displayName == "Platinum")
    }
}

@Suite struct CatalogSyncTests {
    private let oldCatalogCard = catalogCard(annualFee: 695, credits: [
        catalogCredit("a", period: .monthly, amount: 10),
        {
            var credit = catalogCredit("b")
            credit.enrollmentRequired = true
            return credit
        }(),
        catalogCredit("c", amount: 50),
        catalogCredit("d", period: .quarterly, amount: 25),
    ])

    private let newCatalogCard = catalogCard(annualFee: 795, credits: [
        catalogCredit("a", period: .monthly, amount: 12),
        {
            var credit = catalogCredit("b")
            credit.enrollmentRequired = true
            return credit
        }(),
        catalogCredit("d", period: .quarterly, amount: 40),
        catalogCredit("f", amount: 20),
    ])

    /// A card made from the old catalog, then used and customized.
    private func userCard() -> UserCard {
        var card = CardFactory.makeCard(from: oldCatalogCard, calendar: nyCalendar)
        card.credits[0].usages = [Usage(date: nyDate(2026, 12, 2), amount: 10)]
        card.credits[0].userNote = "记得用"
        card.credits[1].isEnrolled = true
        card.credits[2].usages = [Usage(date: nyDate(2026, 11, 20), amount: 50)]
        card.credits[3].amount = 30
        card.credits[3].isCustomized = true
        card.credits.append(Credit(name: "E", amount: 5))
        return card
    }

    @Test func syncUpdatesCatalogCreditsAndKeepsWhatTheUserDid() throws {
        let before = userCard()
        var card = before
        let report = CatalogSync.sync(card: &card, with: newCatalogCard, calendar: nyCalendar)

        #expect(report.added == ["F"])
        #expect(report.updated == ["A"])
        #expect(report.removed == ["C"])
        #expect(report.summary == "新增 1 项、更新 1 项、1 项已从福利目录移除、年费 $695 → $795")
        #expect(card.annualFee == 795)
        #expect(card.catalogAnnualFee == 795)

        #expect(card.credits.map(\.name) == ["A", "B", "C", "D", "E", "F"])
        let a = card.credits[0]
        #expect(a.id == before.credits[0].id)
        #expect(a.amount == 12)
        #expect(a.usages == before.credits[0].usages)
        #expect(a.userNote == "记得用")
        #expect(card.credits[1].isEnrolled)
        #expect(card.credits[2].removedFromCatalog)
        #expect(card.credits[3] == before.credits[3])
        #expect(card.credits[4] == before.credits[4])
        #expect(card.credits[5].catalogCreditID == "f")

        #expect(CatalogSync.sync(card: &card, with: newCatalogCard, calendar: nyCalendar).isEmpty)

        var restored = newCatalogCard
        restored.credits.append(catalogCredit("c", amount: 50))
        let comeback = CatalogSync.sync(card: &card, with: restored, calendar: nyCalendar)
        #expect(comeback.updated == ["C"])
        #expect(comeback.added.isEmpty)
        #expect(!card.credits[2].removedFromCatalog)
    }

    @Test func droppedCreditsTheUserNeverTouchedAreDeleted() {
        let old = catalogCard(credits: [
            catalogCredit("dd", period: .monthly, amount: 20),
            catalogCredit("noted"),
            catalogCredit("custom"),
            catalogCredit("enrolled"),
        ])
        let split = catalogCard(credits: [
            catalogCredit("dd-1", period: .monthly, amount: 10),
            catalogCredit("dd-2", period: .monthly, amount: 10),
        ])
        var card = CardFactory.makeCard(from: old, calendar: nyCalendar)
        card.credits[1].userNote = "留着"
        card.credits[2].amount = 80
        card.credits[2].isCustomized = true
        card.credits[3].isEnrolled = true
        card.credits[3].isHidden = true

        let report = CatalogSync.sync(card: &card, with: split, calendar: nyCalendar)
        #expect(report.removed == ["DD", "NOTED", "CUSTOM", "ENROLLED"])
        #expect(report.added == ["DD-1", "DD-2"])
        #expect(card.credits.map(\.name) == ["NOTED", "CUSTOM", "DD-1", "DD-2"])
        #expect(card.credits.map(\.removedFromCatalog) == [true, true, false, false])
        #expect(card.credits.map(\.amount) == [100, 80, 10, 10])
        #expect(CatalogSync.sync(card: &card, with: split, calendar: nyCalendar).isEmpty)
    }

    @Test func splitCreditsInheritEnrollmentAndHiding() {
        let old = catalogCard(credits: [
            catalogCredit("dd", period: .monthly, amount: 20),
            catalogCredit("ic", period: .monthly, amount: 15),
            catalogCredit("used"),
        ])
        func replacement(_ id: String, replacing old: String) -> CatalogCredit {
            var credit = catalogCredit(id, period: .monthly, amount: 10)
            credit.replaces = [old]
            return credit
        }
        let split = catalogCard(credits: [
            replacement("dd-1", replacing: "dd"), replacement("dd-2", replacing: "dd"),
            replacement("ic-10", replacing: "ic"), replacement("used-1", replacing: "used"),
            catalogCredit("fresh"),
        ])
        var card = CardFactory.makeCard(from: old, calendar: nyCalendar)
        card.credits[0].isEnrolled = true
        card.credits[1].isHidden = true
        card.credits[2].isEnrolled = true
        card.credits[2].usages = [Usage(date: nyDate(2026, 11, 20), amount: 50)]

        CatalogSync.sync(card: &card, with: split, calendar: nyCalendar)
        #expect(card.credits.map(\.name) == ["USED", "DD-1", "DD-2", "IC-10", "USED-1", "FRESH"])
        #expect(card.credits.map(\.isEnrolled) == [true, true, true, false, true, false])
        #expect(card.credits.map(\.isHidden) == [false, false, false, true, false, false])
    }

    @Test func annualFeeTheUserChangedIsKept() {
        var card = userCard()
        card.annualFee = 650
        let report = CatalogSync.sync(card: &card, with: newCatalogCard, calendar: nyCalendar)
        #expect(!report.annualFeeChanged)
        #expect(card.annualFee == 650)
        #expect(card.catalogAnnualFee == 795)
    }

    @Test func syncingAllCardsReportsOnlyCardsThatChanged() {
        let other = catalogCard("y", credits: [catalogCredit("z")])
        let catalog = Catalog(cards: [catalogCard(annualFee: 795, credits: newCatalogCard.credits), other])
        var cards = [
            userCard(),
            UserCard(name: "Custom"),
            UserCard(catalogID: "gone", name: "Discontinued"),
            CardFactory.makeCard(from: other, calendar: nyCalendar),
        ]
        let untouched = Array(cards[1...])
        let reports = CatalogSync.sync(cards: &cards, with: catalog, calendar: nyCalendar)
        #expect(Set(reports.keys) == [cards[0].id])
        #expect(Array(cards[1...]) == untouched)
    }
}

@Suite struct CatalogOverrideTests {
    private func write(_ data: Data) throws -> URL {
        let url = try makeTemporaryDirectory().appendingPathComponent("catalog.json")
        try data.write(to: url)
        return url
    }

    @Test func missingOverrideUsesTheBundledCatalog() throws {
        let bundledCount = try CatalogLoader.loadBundled().cards.count
        let missing = try makeTemporaryDirectory().appendingPathComponent("catalog.json")
        for url in [nil, missing] {
            let result = CatalogLoader.loadPreferred(overrideURL: url)
            #expect(result.catalog.cards.count == bundledCount)
            #expect(result.warning == nil)
        }
    }

    @Test func readableOverrideWinsEvenWithIssues() throws {
        let custom = Catalog(cards: [catalogCard(colorHex: "blue", credits: [catalogCredit("c1")])])
        let url = try write(JSONEncoder().encode(custom))
        let result = CatalogLoader.loadPreferred(overrideURL: url)
        #expect(result.catalog.cards.map(\.id) == ["x"])
        #expect(result.warning == "自定义福利目录有 1 处问题（x：颜色 blue 不是 #RRGGBB）")
    }

    @Test func unreadableOverrideFallsBackToTheBundledCatalog() throws {
        let bundledCount = try CatalogLoader.loadBundled().cards.count
        let url = try write(Data("{ not json".utf8))
        let result = CatalogLoader.loadPreferred(overrideURL: url)
        #expect(result.catalog.cards.count == bundledCount)
        let warning = try #require(result.warning)
        #expect(warning.hasPrefix("自定义福利目录 \(url.path) 无法读取，已改用内置版本："))
    }
}
