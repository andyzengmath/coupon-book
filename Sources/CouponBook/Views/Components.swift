import AppKit
import CouponBookCore
import SwiftUI

/// In the macOS 27 SDK, `@State` resolves to a macro whose plugin (`SwiftUIMacros`) ships only with Xcode.
/// Going through a typealias selects the plain `State` property wrapper, so the app also builds with the
/// Command Line Tools. Use `@LocalState` wherever `@State` would normally be written.
typealias LocalState<Value> = SwiftUI.State<Value>

extension Color {
    init(hex: String?) {
        if let hex, let c = HexColor.components(hex) {
            self.init(.sRGB, red: c.red, green: c.green, blue: c.blue, opacity: 1)
        } else {
            self.init(.sRGB, red: 0.36, green: 0.42, blue: 0.5, opacity: 1)
        }
    }

    var hexString: String {
        guard let c = NSColor(self).usingColorSpace(.sRGB) else { return HexColor.defaultCard }
        func byte(_ v: CGFloat) -> Int { Int((min(max(v, 0), 1) * 255).rounded()) }
        return String(format: "#%02X%02X%02X", byte(c.redComponent), byte(c.greenComponent), byte(c.blueComponent))
    }
}

enum CardStyle {
    static func usesLightText(_ hex: String?) -> Bool {
        guard let hex, let c = HexColor.components(hex) else { return true }
        return 0.299 * c.red + 0.587 * c.green + 0.114 * c.blue < 0.6
    }
}

extension CreditCategory {
    /// Muted chart colors (donut, category bars), at least 3:1 against `surface` in both appearances.
    /// Lists use the neutral `CategoryIcon` instead.
    var color: Color {
        switch self {
        case .hotel: Color(hex: "#5E6AD2")
        case .airline: Color(hex: "#3B82C4")
        case .travel: Color(hex: "#2A9285")
        case .dining: Color(hex: "#B9772E")
        case .delivery: Color(hex: "#C8553D")
        case .rideshare: Color(hex: "#3E91B4")
        case .entertainment: Color(hex: "#9B6BC8")
        case .shopping: Color(hex: "#C75B8A")
        case .fitness: Color(hex: "#469455")
        case .membership: Color(hex: "#A3843F")
        case .other: Color(hex: "#86868B")
        }
    }
}

extension CreditState {
    var color: Color {
        switch self {
        case .available: Theme.positive
        case .partial: Theme.gold
        case .used, .notStarted, .expired: Theme.secondaryLabel
        }
    }

    var badgeText: String {
        switch self {
        case .available: "可用"
        case .partial: "部分已用"
        case .used: "已用完"
        case .notStarted: "未开始"
        case .expired: "已结束"
        }
    }
}

extension PeriodCellState {
    var fill: Color {
        switch self {
        case .used: Theme.ink
        case .partial: Theme.gold
        case .missed: Theme.criticalWash
        case .current: Theme.goldWash
        case .future: Theme.chip
        case .inactive: .clear
        }
    }

    /// Label color on top of `fill`.
    var textColor: Color {
        switch self {
        case .used: Theme.onInk
        case .partial: Theme.onGold
        case .missed: Theme.criticalText
        case .current: Theme.label
        case .future: Theme.secondaryLabel
        case .inactive: Theme.tertiaryLabel
        }
    }

    var helpText: String {
        switch self {
        case .used: "已用完"
        case .partial: "部分使用"
        case .missed: "已错过"
        case .current: "本期，尚未使用"
        case .future: "尚未开始"
        case .inactive: "不在有效期内"
        }
    }
}

/// A metric on a surface card: label, large value, optional gold progress bar, caption.
struct StatTile: View {
    let title: String
    let value: String
    var subtitle: String?
    var systemImage: String
    var valueColor: Color = Theme.label
    /// Optional fraction shown as a gold bar (clamped to 0…1), with `progressLabel` beside it.
    var progress: Double?
    var progressLabel: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: systemImage)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.metricValue)
                .monospacedDigit()
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            if let progress {
                HStack(spacing: 8) {
                    ThinProgressBar(value: progress, tint: Theme.gold)
                    if let progressLabel {
                        Text(progressLabel)
                            .font(.caption)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                }
            }
            if let subtitle {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .surfaceCard()
        .accessibilityElement(children: .combine)
    }
}

struct DeadlineBadge: View {
    let daysLeft: Int

    var body: some View {
        Text(PeriodEngine.deadlineText(daysLeft: daysLeft))
            .font(.caption.weight(.medium))
            .monospacedDigit()
            .foregroundStyle(color)
    }

    private var color: Color {
        if daysLeft <= 3 { return Theme.critical }
        if daysLeft <= 7 { return Theme.warning }
        return .secondary
    }
}

/// A small outlined tag.
struct Pill: View {
    let text: String
    var color: Color = Theme.secondaryLabel

    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 6)
            .padding(.vertical, 1)
            .foregroundStyle(color)
            .overlay(RoundedRectangle(cornerRadius: 4, style: .continuous).strokeBorder(color.opacity(0.55), lineWidth: 1))
    }
}

struct CardSwatch: View {
    let hex: String?
    var width: CGFloat = 28

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: width * 0.14, style: .continuous)
        shape
            .fill(Color(hex: hex).gradient)
            .frame(width: width, height: width * 0.63)
            .overlay(shape.strokeBorder(Theme.cardEdge, lineWidth: 0.5))
    }
}

/// The category symbol on a neutral chip.
struct CategoryIcon: View {
    let category: CreditCategory
    var size: CGFloat = 28

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
        Image(systemName: category.symbolName)
            .font(.system(size: size * 0.5, weight: .medium))
            .foregroundStyle(.secondary)
            .frame(width: size, height: size)
            .background(Theme.chip, in: shape)
            .help(category.displayName)
    }
}

/// The drawn card face used when there is no real card design: card color, chip, name and number.
/// Edge and shadow come from `cardChrome(width:)`.
struct CardFace: View {
    let name: String
    let issuer: String
    let last4: String
    let hex: String?
    var width: CGFloat = 300

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: width * 0.045, style: .continuous)
        let light = CardStyle.usesLightText(hex)
        let foreground: Color = light ? .white : .black
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(issuer)
                    .font(.system(size: width * 0.042, weight: .semibold).width(.expanded))
                    .opacity(0.85)
                Spacer()
                Image(systemName: "wave.3.right")
                    .font(.system(size: width * 0.05))
                    .opacity(0.7)
            }
            Spacer()
            RoundedRectangle(cornerRadius: width * 0.014, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: "#FDE68A"), Color(hex: "#F59E0B").opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: width * 0.13, height: width * 0.095)
            Spacer()
            Text(name)
                .font(.system(size: width * 0.056, weight: .bold).width(.expanded))
                .lineLimit(2)
                .minimumScaleFactor(0.6)
            Text(last4.isEmpty ? "•••• •••• •••• ••••" : "•••• •••• •••• \(last4)")
                .font(.system(size: width * 0.046, design: .monospaced))
                .opacity(0.9)
        }
        .foregroundStyle(foreground)
        .padding(width * 0.065)
        .frame(width: width, height: width * 0.63, alignment: .topLeading)
        .background {
            shape.fill(Color(hex: hex).gradient)
            shape.fill(LinearGradient(colors: [.white.opacity(0.14), .clear, .black.opacity(0.2)], startPoint: .topLeading, endPoint: .bottomTrailing))
        }
        .clipShape(shape)
    }
}

/// The real card design when there is one (and it has loaded), otherwise the drawn `CardFace`.
struct CardArtFace: View {
    @Environment(AppModel.self) private var model
    let source: CardArtSource?
    let name: String
    let issuer: String
    let last4: String
    let hex: String?
    var width: CGFloat = 300

    var body: some View {
        Group {
            if let image = model.art.image(for: source) {
                artwork(image)
            } else {
                CardFace(name: name, issuer: issuer, last4: last4, hex: hex, width: width)
            }
        }
        .cardChrome(width: width)
        .task(id: source) { await model.art.load(source) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(last4.isEmpty ? "\(name) 卡面" : "\(name) 卡面，尾号 \(last4)")
    }

    private func artwork(_ image: NSImage) -> some View {
        let shape = RoundedRectangle(cornerRadius: width * 0.045, style: .continuous)
        return Image(nsImage: image)
            .resizable()
            .interpolation(.high)
            .aspectRatio(contentMode: .fill)
            .frame(width: width, height: width * 0.63)
            .clipShape(shape)
            .overlay(alignment: .bottomTrailing) {
                if !last4.isEmpty {
                    Text("•• \(last4)")
                        .font(.system(size: max(width * 0.042, 9), weight: .semibold, design: .monospaced))
                        .foregroundStyle(.white)
                        .padding(.horizontal, width * 0.028)
                        .padding(.vertical, width * 0.012)
                        .background(.black.opacity(0.55), in: Capsule())
                        .padding(width * 0.04)
                }
            }
    }
}

/// A small card picture for lists: the real design when available, otherwise the color swatch.
struct CardThumb: View {
    @Environment(AppModel.self) private var model
    let source: CardArtSource?
    let hex: String?
    var width: CGFloat = 28

    var body: some View {
        Group {
            if let image = model.art.image(for: source) {
                let shape = RoundedRectangle(cornerRadius: width * 0.1, style: .continuous)
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fill)
                    .frame(width: width, height: width * 0.63)
                    .clipShape(shape)
                    .overlay(shape.strokeBorder(Theme.cardEdge, lineWidth: 0.5))
            } else {
                CardSwatch(hex: hex, width: width)
            }
        }
        .task(id: source) { await model.art.load(source) }
    }
}

/// A titled surface card holding a list of rows.
struct SectionBox<Content: View>: View {
    let title: String
    var trailing: String?
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !title.isEmpty {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(title)
                        .font(.headline)
                    Spacer(minLength: 8)
                    if let trailing {
                        Text(trailing)
                            .font(.callout)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 4)
            }
            VStack(spacing: 0) { content() }
                .surfaceCard()
        }
    }
}

/// Rows separated by inset hairlines, for use inside `SectionBox`.
struct DividedRows<Item: Identifiable, Row: View>: View {
    let items: [Item]
    /// Where the hairline starts; the default lines up with the text of a `CreditRow` that shows its card.
    var dividerInset: CGFloat = 66
    @ViewBuilder let row: (Item) -> Row

    var body: some View {
        ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
            if index > 0 {
                Rectangle()
                    .fill(Theme.hairline)
                    .frame(height: 1)
                    .padding(.leading, dividerInset)
            }
            row(item)
        }
    }
}

extension Sequence where Element == CreditItem {
    /// Remaining value of the actionable USD credits.
    var remainingUSD: Amount {
        filter { $0.status.isActionable && $0.credit.unit == .usd }.sum { $0.status.remaining }
    }
}

extension Amount {
    /// Amount formatted for the credit's unit ("$15" or "1 晚").
    func formatted(for credit: Credit) -> String { credit.format(self) }

    /// Unclamped whole percentage of `total` (e.g. 144 when $1,000 is used against a $695 fee); nil if `total` ≤ 0.
    func percent(of total: Amount) -> Int? {
        guard total.isPositive else { return nil }
        return Int((Double(hundredths) / Double(total.hundredths) * 100).rounded())
    }

    /// `percent(of:)` as a fraction for gauges; nil if `total` ≤ 0.
    func ratio(of total: Amount) -> Double? {
        percent(of: total).map { Double($0) / 100 }
    }

    /// `percent(of:)` formatted as "87%"; nil if `total` ≤ 0.
    func percentText(of total: Amount) -> String? {
        percent(of: total).map { "\($0)%" }
    }
}
