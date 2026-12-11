import Foundation
import Testing
@testable import CouponBookCore

struct AmountTests {
    @Test func formatting() {
        #expect(Amount(hundredths: 1500).usdString == "$15")
        #expect(Amount(hundredths: 1295).usdString == "$12.95")
        #expect(Amount(hundredths: 125_000).usdString == "$1,250")
        #expect(Amount(hundredths: 123_456_789).usdString == "$1,234,567.89")
        #expect(Amount(hundredths: -550).usdString == "-$5.50")
        #expect(Amount(hundredths: 5).usdString == "$0.05")
        #expect(Amount(hundredths: 1500).usdStringWithCents == "$15.00")
        #expect(Amount(hundredths: 100).plainNumberString == "1")
        #expect(Amount(hundredths: 250).plainNumberString == "2.5")
        #expect(Amount(hundredths: 25).plainNumberString == "0.25")
    }

    @Test func usdPartsSplitsCentsForDisplay() {
        #expect(Amount(hundredths: 125_075).usdParts == ("$1,250", ".75"))
        #expect(Amount(hundredths: 300_000).usdParts == ("$3,000", nil))
        #expect(Amount.zero.usdParts == ("$0", nil))
        #expect(Amount(hundredths: 5).usdParts == ("$0", ".05"))
    }

    @Test func parsingUserInput() {
        #expect(Amount.parse("12.95") == Amount(hundredths: 1295))
        #expect(Amount.parse(" $1,200 ") == Amount(hundredths: 120_000))
        #expect(Amount.parse("1，200") == Amount(hundredths: 120_000))
        #expect(Amount.parse("1.005") == Amount(hundredths: 101))
        #expect(Amount.parse("0") == .zero)
        for invalid in ["", ".", "abc", "-5", "1.2.3", "12e3"] {
            #expect(Amount.parse(invalid) == nil, "\(invalid) should be rejected")
        }
    }

    @Test func arithmetic() {
        let price: Amount = 12.95
        #expect(price.hundredths == 1295)
        #expect(Amount(hundredths: 12_000).divided(by: 4) == 30)
        #expect(Amount(hundredths: 200).divided(by: 3) == Amount(hundredths: 67))
        #expect(Amount(hundredths: 5).divided(by: 2) == Amount(hundredths: 3))

        let five: Amount = 5, ten: Amount = 10
        #expect(five.fraction(of: ten) == 0.5)
        #expect((ten + ten).fraction(of: ten) == 1)
        #expect((-five).fraction(of: ten) == 0)
        #expect(Amount.zero.fraction(of: .zero) == 0)
        #expect(five.fraction(of: .zero) == 1)
        #expect([five, ten, price].sum { $0 } == Amount(hundredths: 2795))
    }

    @Test func encodesAsPlainNumber() throws {
        let data = try JSONEncoder().encode([Amount(hundredths: 1295)])
        #expect(String(decoding: data, as: UTF8.self) == "[12.95]")
        let decoded = try JSONDecoder().decode([Amount].self, from: Data("[19.99, 35]".utf8))
        #expect(decoded == [Amount(hundredths: 1999), 35])
    }
}

struct HexColorTests {
    @Test func normalization() {
        #expect(HexColor.normalized("#b9bec5") == "#B9BEC5")
        #expect(HexColor.normalized(" b9bec5 ") == "#B9BEC5")
        #expect(HexColor.normalized("#abc") == nil)
        #expect(HexColor.normalized("#GGGGGG") == nil)
        #expect(HexColor.normalized(nil) == nil)
        #expect(HexColor.isValid("#B9BEC5"))
        #expect(!HexColor.isValid("B9BEC5"))
    }

    @Test func luminanceSeparatesLightAndDarkCards() {
        #expect(abs(HexColor.luminance("#FFFFFF") - 1) < 0.0001)
        #expect(HexColor.luminance("#000000") == 0)
        #expect(HexColor.luminance("#B9BEC5") > HexColor.luminance("#1F3A5F"))
        #expect(HexColor.luminance("silver") == 0)
    }
}
