import Foundation
import Testing
@testable import CouponBookCore

@Suite struct DataStoreTests {
    private func sampleData(cardName: String = "Platinum") -> AppData {
        let credit = Credit(
            catalogCreditID: "uber", name: "Uber Cash", category: .rideshare, period: .monthly, amount: 15,
            monthOverrides: [12: 35], validUntil: nyDay(2027, 12, 31),
            usages: [Usage(date: nyDate(2026, 12, 2), amount: 12.95, note: "午饭")]
        )
        let card = UserCard(
            catalogID: "amex-platinum", name: cardName, nickname: "主卡", issuer: "American Express", last4: "1004",
            annualFee: 895, catalogAnnualFee: 895, openDate: nyDay(2025, 1, 3), credits: [credit],
            createdAt: nyDate(2026, 1, 2, hour: 8, minute: 30)
        )
        var settings = AppSettings()
        settings.reminderDaysBefore = 5
        settings.reminderHour = 20
        settings.showMenuBarExtra = false
        return AppData(cards: [card], settings: settings)
    }

    private func write(_ text: String, to url: URL) throws {
        try Data(text.utf8).write(to: url)
    }

    @Test func emptyDirectoryStartsFresh() throws {
        let store = DataStore(directory: try makeTemporaryDirectory())
        let result = try store.load()
        #expect(result.outcome == .fresh)
        #expect(result.data.cards.isEmpty)
    }

    @Test func savedDataLoadsBackUnchanged() throws {
        let store = DataStore(directory: try makeTemporaryDirectory())
        let original = sampleData()
        try store.save(original)

        let result = try store.load()
        #expect(result.outcome == .loaded)
        #expect(result.data.cards == original.cards)
        #expect(result.data.settings == original.settings)
        #expect(result.data.schemaVersion == original.schemaVersion)
    }

    @Test func savingKeepsThePreviousVersionAsBackup() throws {
        let store = DataStore(directory: try makeTemporaryDirectory())
        let first = sampleData(cardName: "First")
        try store.save(first)
        #expect(!FileManager.default.fileExists(atPath: store.backupURL.path))

        try store.save(sampleData(cardName: "Second"))
        let backup = try store.decode(Data(contentsOf: store.backupURL))
        #expect(backup.cards == first.cards)
    }

    @Test func corruptDataIsQuarantinedAndTheBackupRestored() throws {
        let store = DataStore(directory: try makeTemporaryDirectory())
        let first = sampleData(cardName: "First")
        try store.save(first)
        try store.save(sampleData(cardName: "Second"))
        try write("{ not json", to: store.dataURL)

        let result = try store.load()
        guard case let .restoredFromBackup(corruptFile) = result.outcome else {
            Issue.record("unexpected outcome \(result.outcome)")
            return
        }
        #expect(result.data.cards == first.cards)
        let quarantined = try #require(corruptFile)
        #expect(quarantined.lastPathComponent.hasPrefix("data.corrupt-"))
        #expect(try String(contentsOf: quarantined, encoding: .utf8) == "{ not json")
        #expect(!FileManager.default.fileExists(atPath: store.dataURL.path))
    }

    @Test func corruptDataWithoutBackupStartsEmpty() throws {
        let store = DataStore(directory: try makeTemporaryDirectory())
        try write("[]", to: store.dataURL)

        let result = try store.load()
        guard case let .resetAfterCorruption(corruptFile) = result.outcome else {
            Issue.record("unexpected outcome \(result.outcome)")
            return
        }
        #expect(corruptFile != nil)
        #expect(result.data.cards.isEmpty)
    }

    @Test func decoderAcceptsHandWrittenDates() throws {
        let store = DataStore(directory: try makeTemporaryDirectory())
        let json = """
        {"cards": [{"name": "Gold", "createdAt": "2026-03-01T12:00:00.250Z", "openDate": 1767225600,
          "credits": [{"name": "Dining", "period": "monthly", "amount": 10, "validUntil": "2026-12-31",
                       "usages": [{"date": "2026-03-02T12:00:00Z", "amount": 10}]}]}]}
        """
        let data = try store.decode(Data(json.utf8))
        let card = try #require(data.cards.first)
        #expect(card.createdAt == Date(timeIntervalSince1970: 1_772_366_400.25))
        #expect(card.openDate == Date(timeIntervalSince1970: 1_767_225_600))
        #expect(card.credits.first?.usages.first?.date == Date(timeIntervalSince1970: 1_772_452_800))
        #expect(card.credits.first?.validUntil == DayString.date(from: "2026-12-31", calendar: .couponBook))
        #expect(data.settings == AppSettings())

        #expect(throws: DecodingError.self) {
            try store.decode(Data(#"{"cards": [{"name": "Gold", "createdAt": "next tuesday"}]}"#.utf8))
        }
    }

    @Test func exportAndImportRoundTrip() throws {
        let directory = try makeTemporaryDirectory()
        let store = DataStore(directory: directory)
        let original = sampleData()
        let file = directory.appendingPathComponent("export.json")
        try store.export(original, to: file)
        let imported = try store.importData(from: file)
        #expect(imported.cards == original.cards)
        #expect(imported.settings == original.settings)
    }
}

@Suite struct ErrorTextTests {
    @Test func decodingErrorsNameTheMissingFieldAndItsPath() throws {
        let decoder = DataStore.makeDecoder()
        do {
            _ = try decoder.decode([UserCard].self, from: Data("[{}]".utf8))
            Issue.record("decoding should fail")
        } catch {
            #expect(ErrorText.describe(error) == "缺少字段 name（[0]）")
        }
        do {
            _ = try decoder.decode(AppData.self, from: Data(#"{"cards": [{}]}"#.utf8))
            Issue.record("decoding should fail")
        } catch {
            #expect(ErrorText.describe(error) == "缺少字段 name（cards[0]）")
        }
        do {
            _ = try decoder.decode(AppData.self, from: Data(#"{"cards": [{"name": "Gold", "credits": [{"name": "x", "period": "weekly", "amount": 1}]}]}"#.utf8))
            Issue.record("decoding should fail")
        } catch {
            #expect(ErrorText.describe(error).hasPrefix("数据格式错误（cards[0].credits[0].period）："))
        }
    }

    @Test func otherErrorsUseTheirLocalizedDescription() {
        let error = CocoaError(.fileNoSuchFile)
        #expect(ErrorText.describe(error) == error.localizedDescription)
    }
}
