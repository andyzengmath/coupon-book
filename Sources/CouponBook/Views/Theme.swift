import AppKit
import CouponBookCore
import SwiftUI

/// The "premium wallet" look: the real card art is the hero and the interface stays quiet — porcelain or graphite
/// surfaces, hairlines instead of glows, and a single champagne-gold accent for money that is still left to use.
/// Every token follows the system light / dark appearance; text tokens stay at or above 4.5:1 on `surface`.
enum Theme {
    // MARK: Surfaces

    static let canvas = Color(light: "#F5F5F7", dark: "#161618")
    static let surface = Color(light: "#FFFFFF", dark: "#1F1F22")
    static let hairline = Color(light: .black.withAlphaComponent(0.08), dark: .white.withAlphaComponent(0.08))
    static let outline = Color(light: .black.withAlphaComponent(0.16), dark: .white.withAlphaComponent(0.18))
    static let hover = Color(light: .black.withAlphaComponent(0.035), dark: .white.withAlphaComponent(0.045))
    static let chip = Color(light: .black.withAlphaComponent(0.05), dark: .white.withAlphaComponent(0.07))

    // MARK: Text

    static let label = Color(light: "#1D1D1F", dark: "#F5F5F7")
    static let secondaryLabel = Color(light: "#6E6E73", dark: "#A1A1A6")
    static let tertiaryLabel = Color(light: "#8E8E93", dark: "#76767B")

    // MARK: Accent

    static let gold = Color(light: "#8A6420", dark: "#D9B878")
    static let goldWash = Color(light: NSColor(hex: "#8A6420", alpha: 0.14), dark: NSColor(hex: "#D9B878", alpha: 0.16))
    static let onGold = Color(light: "#FFFFFF", dark: "#1A1406")

    // MARK: Progress and charts

    static let ink = Color(light: "#1D1D1F", dark: "#E5E5EA")
    static let onInk = Color(light: "#FFFFFF", dark: "#1D1D1F")
    static let track = Color(light: .black.withAlphaComponent(0.07), dark: .white.withAlphaComponent(0.10))
    static let chartNeutral = Color(light: .black.withAlphaComponent(0.14), dark: .white.withAlphaComponent(0.18))

    // MARK: Buttons

    static let primaryFill = Color(light: "#1D1D1F", dark: "#D9B878")
    static let onPrimary = Color(light: "#FFFFFF", dark: "#1A1406")

    // MARK: Status

    static let critical = Color(light: "#C0392B", dark: "#FF7A6B")
    static let criticalWash = Color(light: NSColor(hex: "#C0392B", alpha: 0.14), dark: NSColor(hex: "#FF7A6B", alpha: 0.16))
    static let criticalText = Color(light: "#A12A1F", dark: "#FF8A7D")
    static let warning = Color(light: "#A35200", dark: "#FFB340")
    static let positive = Color(light: "#1E7F36", dark: "#5BD07A")

    // MARK: Card faces

    static let cardEdge = Color(light: .black.withAlphaComponent(0.10), dark: .white.withAlphaComponent(0.12))
    static let cardShadow = Color(light: .black.withAlphaComponent(0.16), dark: .black.withAlphaComponent(0.55))
}

extension Color {
    /// A color that follows the system appearance.
    init(light: NSColor, dark: NSColor) {
        self.init(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
        })
    }

    init(light: String, dark: String) {
        self.init(light: NSColor(hex: light), dark: NSColor(hex: dark))
    }
}

private extension NSColor {
    convenience init(hex: String, alpha: CGFloat = 1) {
        let c = HexColor.components(hex) ?? (red: 0.5, green: 0.5, blue: 0.5)
        self.init(srgbRed: CGFloat(c.red), green: CGFloat(c.green), blue: CGFloat(c.blue), alpha: alpha)
    }
}

extension Font {
    /// The dashboard's "available now" amount, and its smaller cents.
    static let heroAmount = Font.system(size: 40, weight: .semibold)
    static let heroCents = Font.system(size: 24, weight: .medium)
    /// Values in metric tiles.
    static let metricValue = Font.system(size: 20, weight: .semibold)
    /// Headings inside the detail area (card name, statistics year).
    static let pageTitle = Font.title2.weight(.semibold)
}

extension View {
    /// Content on a `surface` card with a hairline edge: grouped lists, tiles.
    func surfaceCard(cornerRadius: CGFloat = 10) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return clipShape(shape)
            .background(Theme.surface, in: shape)
            .overlay(shape.strokeBorder(Theme.hairline, lineWidth: 1))
    }

    /// A faint highlight while the pointer is over a row.
    func rowHover() -> some View {
        modifier(RowHover())
    }

    /// Hairline edge and soft drop shadow for a card face `width` points wide.
    func cardChrome(width: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: width * 0.045, style: .continuous)
        return overlay(shape.strokeBorder(Theme.cardEdge, lineWidth: 0.5))
            .shadow(color: Theme.cardShadow, radius: width * 0.06, y: width * 0.035)
    }

    /// Wallet text colors: `.secondary` and `.tertiary` below this view resolve to the wallet greys.
    func walletText() -> some View {
        foregroundStyle(Theme.label, Theme.secondaryLabel, Theme.tertiaryLabel)
    }

    /// A link-style button in the system link color; under `walletText()` the plain `.link` style would draw label-colored text.
    func walletLink() -> some View {
        buttonStyle(.link)
            .foregroundStyle(Color(nsColor: .linkColor))
    }
}

private struct RowHover: ViewModifier {
    @LocalState private var hovering = false

    func body(content: Content) -> some View {
        content
            .background(hovering ? Theme.hover : Color.clear)
            .onHover { hovering = $0 }
    }
}

/// A thin capsule bar: `track` behind, `tint` for the filled fraction (clamped to 0…1).
struct ThinProgressBar: View {
    let value: Double
    var tint: Color = Theme.ink
    var height: CGFloat = 3

    var body: some View {
        let fraction = value.isFinite ? min(max(value, 0), 1) : 0
        Capsule()
            .fill(Theme.track)
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    Capsule()
                        .fill(tint)
                        .frame(width: proxy.size.width * fraction)
                }
            }
            .frame(height: height)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("进度"))
            .accessibilityValue(Text(verbatim: "\(Int((fraction * 100).rounded()))%"))
    }
}

/// `.walletProminent`: solid ink (light) / gold (dark) for the main action of a row or panel.
/// `.wallet`: a hairline outline for everything else.
struct WalletButtonStyle: ButtonStyle {
    var prominent = false

    func makeBody(configuration: Configuration) -> some View {
        WalletButtonBody(configuration: configuration, prominent: prominent)
    }
}

extension ButtonStyle where Self == WalletButtonStyle {
    static var wallet: WalletButtonStyle { WalletButtonStyle() }
    static var walletProminent: WalletButtonStyle { WalletButtonStyle(prominent: true) }
}

private struct WalletButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let prominent: Bool
    @Environment(\.controlSize) private var controlSize
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 6, style: .continuous)
        let size = metrics
        configuration.label
            .font(.system(size: size.font, weight: prominent ? .semibold : .regular))
            .lineLimit(1)
            .padding(.horizontal, size.horizontal)
            .padding(.vertical, size.vertical)
            .foregroundStyle(prominent ? Theme.onPrimary : Theme.label)
            .background(prominent ? Theme.primaryFill : Color.clear, in: shape)
            .overlay {
                if !prominent {
                    shape.strokeBorder(Theme.outline, lineWidth: 1)
                }
            }
            .contentShape(shape)
            .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.4)
    }

    private var metrics: (font: CGFloat, horizontal: CGFloat, vertical: CGFloat) {
        switch controlSize {
        case .mini, .small: (12, 10, 3)
        case .large, .extraLarge: (14, 16, 7)
        default: (13, 12, 5)
        }
    }
}
