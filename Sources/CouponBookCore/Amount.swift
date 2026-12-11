import Foundation

/// A USD amount (or an item count) stored as an integer number of hundredths,
/// so values such as $12.95 never pick up floating-point drift.
public struct Amount: Hashable, Comparable, Sendable {
    public var hundredths: Int

    public init(hundredths: Int) {
        self.hundredths = hundredths
    }

    public init(_ value: Double) {
        self.hundredths = Int((value * 100).rounded())
    }

    public static let zero = Amount(hundredths: 0)

    public var value: Double { Double(hundredths) / 100 }
    public var isZero: Bool { hundredths == 0 }
    public var isPositive: Bool { hundredths > 0 }
    public var isWhole: Bool { hundredths % 100 == 0 }

    public static func + (lhs: Amount, rhs: Amount) -> Amount { Amount(hundredths: lhs.hundredths + rhs.hundredths) }
    public static func - (lhs: Amount, rhs: Amount) -> Amount { Amount(hundredths: lhs.hundredths - rhs.hundredths) }
    public static func * (lhs: Amount, rhs: Int) -> Amount { Amount(hundredths: lhs.hundredths * rhs) }
    public static func += (lhs: inout Amount, rhs: Amount) { lhs.hundredths += rhs.hundredths }
    public static func -= (lhs: inout Amount, rhs: Amount) { lhs.hundredths -= rhs.hundredths }
    public static prefix func - (amount: Amount) -> Amount { Amount(hundredths: -amount.hundredths) }
    public static func < (lhs: Amount, rhs: Amount) -> Bool { lhs.hundredths < rhs.hundredths }

    /// Divides and rounds half away from zero to the nearest hundredth.
    public func divided(by divisor: Int) -> Amount {
        precondition(divisor > 0)
        let q = Double(hundredths) / Double(divisor)
        return Amount(hundredths: Int(q.rounded()))
    }

    /// Fraction of `total` covered by this amount, clamped to 0...1.
    public func fraction(of total: Amount) -> Double {
        guard total.hundredths > 0 else { return hundredths > 0 ? 1 : 0 }
        return min(1, max(0, Double(hundredths) / Double(total.hundredths)))
    }
}

extension Sequence {
    public func sum(_ transform: (Element) -> Amount) -> Amount {
        reduce(.zero) { $0 + transform($1) }
    }
}

extension Amount: Codable {
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        self.init(try container.decode(Double.self))
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(value)
    }
}

extension Amount: ExpressibleByIntegerLiteral, ExpressibleByFloatLiteral {
    public init(integerLiteral value: Int) { self.init(hundredths: value * 100) }
    public init(floatLiteral value: Double) { self.init(value) }
}

extension Amount: CustomStringConvertible {
    public var description: String { usdString }
}

// MARK: - Formatting (deterministic, locale independent)

extension Amount {
    /// "$15", "$12.95", "$1,250", "-$5.50"
    public var usdString: String {
        let sign = hundredths < 0 ? "-" : ""
        let absolute = abs(hundredths)
        let dollars = Self.groupThousands(absolute / 100)
        let cents = absolute % 100
        return cents == 0 ? "\(sign)$\(dollars)" : "\(sign)$\(dollars).\(Self.twoDigits(cents))"
    }

    /// "$15.00" style, always with cents.
    public var usdStringWithCents: String {
        let sign = hundredths < 0 ? "-" : ""
        let absolute = abs(hundredths)
        return "\(sign)$\(Self.groupThousands(absolute / 100)).\(Self.twoDigits(absolute % 100))"
    }

    /// `usdString` split at the decimal point for display: ("$1,250", ".75"); `cents` is nil for whole dollars.
    public var usdParts: (whole: String, cents: String?) {
        let text = usdString
        guard let dot = text.firstIndex(of: ".") else { return (text, nil) }
        return (String(text[..<dot]), String(text[dot...]))
    }

    /// "1", "2.5", "0.25" — for count-based credits.
    public var plainNumberString: String {
        let sign = hundredths < 0 ? "-" : ""
        let absolute = abs(hundredths)
        let whole = absolute / 100
        let fraction = absolute % 100
        if fraction == 0 { return "\(sign)\(whole)" }
        if fraction % 10 == 0 { return "\(sign)\(whole).\(fraction / 10)" }
        return "\(sign)\(whole).\(Self.twoDigits(fraction))"
    }

    static func twoDigits(_ value: Int) -> String {
        value < 10 ? "0\(value)" : "\(value)"
    }

    static func groupThousands(_ value: Int) -> String {
        let digits = String(value)
        var result = ""
        for (index, character) in digits.enumerated() {
            if index > 0 && (digits.count - index) % 3 == 0 { result.append(",") }
            result.append(character)
        }
        return result
    }

    /// Parses non-negative user input such as "12.95", "$1,200", " 15 ". Returns nil for invalid text.
    public static func parse(_ text: String) -> Amount? {
        let cleaned = text
            .replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: "，", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let allowed = Set("0123456789.")
        guard !cleaned.isEmpty,
              cleaned != ".",
              cleaned.allSatisfy({ allowed.contains($0) }),
              cleaned.filter({ $0 == "." }).count <= 1,
              let decimal = Decimal(string: cleaned, locale: Locale(identifier: "en_US_POSIX"))
        else {
            return nil
        }
        var scaled = decimal * 100
        var rounded = Decimal()
        NSDecimalRound(&rounded, &scaled, 0, .plain)
        return Amount(hundredths: NSDecimalNumber(decimal: rounded).intValue)
    }
}
