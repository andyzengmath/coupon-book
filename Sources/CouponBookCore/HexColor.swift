import Foundation

/// "#RRGGBB" colors, shared by the catalog, user cards and the UI.
public enum HexColor {
    public static let defaultCard = "#5B6B7F"

    /// Uppercased "#RRGGBB", or nil if `string` is not a 6-digit hex color ("#" optional).
    public static func normalized(_ string: String?) -> String? {
        guard var hex = string?.trimmingCharacters(in: .whitespacesAndNewlines) else { return nil }
        if hex.hasPrefix("#") { hex.removeFirst() }
        guard hex.count == 6, hex.allSatisfy(\.isHexDigit) else { return nil }
        return "#" + hex.uppercased()
    }

    public static func isValid(_ string: String) -> Bool {
        string.hasPrefix("#") && normalized(string) != nil
    }

    /// Red, green and blue in 0...1.
    public static func components(_ string: String) -> (red: Double, green: Double, blue: Double)? {
        guard let hex = normalized(string), let value = UInt32(hex.dropFirst(), radix: 16) else { return nil }
        return (Double((value >> 16) & 0xFF) / 255, Double((value >> 8) & 0xFF) / 255, Double(value & 0xFF) / 255)
    }

    /// Relative luminance (sRGB, 0...1); used to pick readable text on a card face.
    public static func luminance(_ string: String) -> Double {
        guard let (r, g, b) = components(string) else { return 0 }
        func linear(_ c: Double) -> Double { c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
    }
}
