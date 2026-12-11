import Foundation
import Testing
@testable import CouponBookCore

struct DayStringTests {
    @Test func parsesOnlyRealCalendarDays() {
        #expect(DayString.date(from: "2026-07-15", calendar: nyCalendar) == nyDay(2026, 7, 15))
        #expect(DayString.date(from: "2026-02-30", calendar: nyCalendar) == nil)
        #expect(DayString.date(from: "2026-7", calendar: nyCalendar) == nil)
        #expect(DayString.date(from: "next week", calendar: nyCalendar) == nil)
    }

    @Test func formatsDays() {
        #expect(DayString.string(from: nyDate(2026, 1, 5), calendar: nyCalendar) == "2026-01-05")
        #expect(DayString.monthDay(nyDate(2026, 12, 31), calendar: nyCalendar) == "12月31日")
        #expect(DayString.full(nyDate(2026, 7, 15), calendar: nyCalendar) == "2026年7月15日")
    }
}

struct CreditModelTests {
    @Test func scheduleDescriptions() {
        let uber = Credit(name: "Uber Cash", period: .monthly, amount: 15, monthOverrides: [12: 35])
        #expect(uber.scheduleDescription == "每月 $15（12月 $35）")
        #expect(uber.amount(forMonth: 12) == 35)
        #expect(uber.amount(forMonth: 11) == 15)

        let globalEntry = Credit(name: "Global Entry", period: .multiYear, periodYears: 4, amount: 120)
        #expect(globalEntry.scheduleDescription == "每 4 年 $120")
        #expect(Credit(name: "Hotel", period: .annual, amount: 200).scheduleDescription == "每年 $200")

        let freeNight = Credit(name: "Free Night", period: .cardmemberYear, unit: .count, unitLabel: "晚", amount: 1)
        #expect(freeNight.scheduleDescription == "每会员年 1 晚")
        #expect(Credit(name: "Lounge", unit: .count, amount: 2).format(1) == "1 次")
    }

    @Test func monthOverridesOnlyApplyToMonthlyCredits() {
        let annual = Credit(name: "Hotel", period: .annual, amount: 200, monthOverrides: [12: 35])
        #expect(annual.amount(forMonth: 12) == 200)
        #expect(annual.scheduleDescription == "每年 $200")
    }

    @Test func unknownCategoryDecodesAsOther() throws {
        let json = #"{"name":"x","period":"monthly","amount":5,"category":"spaceTravel"}"#
        let credit = try DataStore.makeDecoder().decode(Credit.self, from: Data(json.utf8))
        #expect(credit.category == .other)
        #expect(credit.amount == 5)
        #expect(credit.unit == .usd)
        #expect(credit.usages.isEmpty)
    }

    @Test func unknownPeriodIsRejected() {
        let json = #"{"name":"x","period":"weekly","amount":5}"#
        #expect(throws: DecodingError.self) {
            try DataStore.makeDecoder().decode(Credit.self, from: Data(json.utf8))
        }
    }
}

struct UserCardTests {
    @Test func displayNamePrefersNicknameThenShortName() {
        var card = UserCard(name: "The Platinum Card", shortName: "Platinum")
        #expect(card.displayName == "Platinum")
        #expect(card.displayNameWithLast4 == "Platinum")
        card.nickname = "白金"
        card.last4 = "1234"
        #expect(card.displayName == "白金")
        #expect(card.displayNameWithLast4 == "白金 ·1234")
        #expect(UserCard(name: "Custom").displayName == "Custom")
    }

    @Test func needsOpenDateOnlyForVisibleCardmemberYearCredits() {
        var card = UserCard(name: "Aspire", credits: [Credit(name: "Free Night", period: .cardmemberYear, amount: 1)])
        #expect(card.needsOpenDate)
        card.credits[0].isHidden = true
        #expect(!card.needsOpenDate)
        card.credits[0].isHidden = false
        card.openDate = nyDay(2025, 1, 3)
        #expect(!card.needsOpenDate)
    }

    @Test func faceFollowsTheChosenStyle() throws {
        let gold = CatalogCard(
            id: "amex-gold", name: "Gold", issuer: "American Express", annualFee: 325,
            art: [
                CatalogCardArt(id: "gold", name: "金色", url: "https://example.com/gold.png"),
                CatalogCardArt(id: "rose", name: "玫瑰金", url: "https://example.com/rose.png"),
            ],
            credits: []
        )
        let goldURL = try #require(URL(string: "https://example.com/gold.png"))
        let roseURL = try #require(URL(string: "https://example.com/rose.png"))
        var card = UserCard(catalogID: "amex-gold", name: "Gold")
        #expect(card.faceStyle == .catalogDefault)
        #expect(card.artSource(catalogCard: gold) == .remote(goldURL))
        #expect(card.artSource(catalogCard: nil) == nil)

        card.faceStyle = .catalogArt(id: "rose")
        #expect(card.artSource(catalogCard: gold) == .remote(roseURL))
        card.faceStyle = .catalogArt(id: "retired-design")
        #expect(card.artSource(catalogCard: gold) == .remote(goldURL))

        card.faceStyle = .customImage(fileName: "custom-1.png")
        #expect(card.artSource(catalogCard: gold) == .customFile("custom-1.png"))
        #expect(card.faceStyle.customFileName == "custom-1.png")

        card.faceStyle = .color
        #expect(card.artSource(catalogCard: gold) == nil)
    }

    @Test func faceStyleRoundTripsAndUnknownStylesFallBack() throws {
        let styles: [CardFaceStyle] = [.catalogDefault, .catalogArt(id: "rose"), .customImage(fileName: "a.png"), .color]
        let cards = styles.map { UserCard(name: "Gold", faceStyle: $0) }
        let encoded = try DataStore.makeEncoder().encode(AppData(cards: cards))
        let decoded = try DataStore.makeDecoder().decode(AppData.self, from: encoded)
        #expect(decoded.cards.map(\.faceStyle) == styles)

        let json = #"{"cards":[{"name":"Gold","faceStyle":{"hologram":{}}}]}"#
        let data = try DataStore.makeDecoder().decode(AppData.self, from: Data(json.utf8))
        #expect(data.cards[0].faceStyle == .catalogDefault)
    }

    @Test func emptyDocumentDecodesToDefaults() throws {
        let data = try DataStore.makeDecoder().decode(AppData.self, from: Data("{}".utf8))
        #expect(data.cards.isEmpty)
        #expect(data.settings == AppSettings())
        #expect(data.schemaVersion == AppData.currentSchemaVersion)
    }

    @Test func minimalCardDecodes() throws {
        let json = #"{"cards":[{"name":"Gold","credits":[{"name":"Dining","period":"monthly","amount":10}]}]}"#
        let data = try DataStore.makeDecoder().decode(AppData.self, from: Data(json.utf8))
        #expect(data.cards.count == 1)
        #expect(data.cards[0].name == "Gold")
        #expect(data.cards[0].colorHex == HexColor.defaultCard)
        #expect(data.cards[0].credits.map(\.name) == ["Dining"])
        #expect(data.activeCards.count == 1)
    }
}
