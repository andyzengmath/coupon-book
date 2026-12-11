import CouponBookCore
import SwiftUI

struct DashboardView: View {
    @Environment(AppModel.self) private var model
    @LocalState private var showInactive = false

    var body: some View {
        Group {
            if model.activeCards.isEmpty {
                EmptyCardsView()
            } else {
                dashboard
            }
        }
        .navigationTitle("概览")
        .toolbar {
            ToolbarItem {
                Button { model.activeSheet = .addCard } label: { Label("添加卡片", systemImage: "plus") }
                    .help("添加卡片")
            }
        }
    }

    private var dashboard: some View {
        let items = model.items
        let summary = Dashboard.summary(items)
        let stats = StatsCalculator.yearStats(cards: model.activeCards, year: model.currentYear, now: model.now, engine: model.engine)
        let groups = DashboardGroups(items: items)
        let rail = Dashboard.remainingByCard(items)
        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(verbatim: "\(DayString.full(model.now, calendar: model.calendar)) · \(model.activeCards.count) 张卡 · \(items.count) 项福利")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    DashboardHero(summary: summary, stats: stats, year: model.currentYear)
                }
                if !rail.isEmpty {
                    CardRail(entries: rail)
                }

                if !groups.enrollment.isEmpty {
                    SectionBox(title: "需要登记", trailing: "登记后才能使用") {
                        DividedRows(items: groups.enrollment) { CreditRow(item: $0) }
                    }
                }
                if !groups.expiring.isEmpty {
                    SectionBox(title: "即将到期（7 天内）", trailing: "剩余 \(groups.expiring.remainingUSD.usdString)") {
                        DividedRows(items: groups.expiring) { CreditRow(item: $0) }
                    }
                }
                ForEach(groups.byPeriod) { group in
                    SectionBox(title: group.period.sectionTitle, trailing: "剩余 \(group.items.remainingUSD.usdString)") {
                        DividedRows(items: group.items) { CreditRow(item: $0) }
                    }
                }
                if groups.actionableCount == 0 {
                    Label("本期所有福利都已用完或尚未开始", systemImage: "checkmark.seal.fill")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                }
                if !groups.inactive.isEmpty {
                    DisclosureGroup(isExpanded: $showInactive) {
                        SectionBox(title: "") {
                            DividedRows(items: groups.inactive) { CreditRow(item: $0) }
                        }
                        .padding(.top, 6)
                    } label: {
                        Text(verbatim: "已用完 / 未开始 / 已结束（\(groups.inactive.count)）")
                            .font(.headline)
                    }
                }
            }
            .padding(20)
        }
    }
}

/// "Available now" in large type, with this year's usage and fee payback beside it (below it in narrow windows).
private struct DashboardHero: View {
    let summary: DashboardSummary
    let stats: YearStats
    let year: Int

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .bottom, spacing: 24) {
                headline
                Spacer(minLength: 16)
                metrics
            }
            VStack(alignment: .leading, spacing: 16) {
                headline
                metrics
            }
        }
    }

    private var headline: some View {
        let parts = summary.availableTotal.usdParts
        return VStack(alignment: .leading, spacing: 2) {
            Text("本期可用")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text("\(Text(verbatim: parts.whole).font(.heroAmount))\(Text(verbatim: parts.cents ?? "").font(.heroCents).foregroundStyle(.secondary))")
                .tracking(-0.5)
                .monospacedDigit()
                .lineLimit(1)
            subline
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .fixedSize()
        .accessibilityElement(children: .combine)
    }

    private var subline: Text {
        let count = Text(verbatim: "\(summary.availableCount) 项福利 · ")
        let expiring = Text(verbatim: "7 天内到期 \(summary.expiringTotal.usdString)")
        return Text("\(count)\(summary.expiringCount > 0 ? expiring.foregroundStyle(Theme.warning) : expiring)")
    }

    private var metrics: some View {
        let percentUsed = stats.used.percentText(of: stats.nominal).map { " · \($0)" } ?? ""
        return HStack(alignment: .top, spacing: 20) {
            HeroMetric(
                title: "\(String(year)) 年已使用", value: stats.used.usdString,
                progress: stats.used.fraction(of: stats.nominal),
                caption: "全年面值 \(stats.nominal.usdString)\(percentUsed)"
            )
            Rectangle()
                .fill(Theme.hairline)
                .frame(width: 1)
            HeroMetric(
                title: "年费回本", value: stats.used.percentText(of: stats.fees) ?? "—",
                progress: stats.fees.isPositive ? stats.used.fraction(of: stats.fees) : nil,
                caption: "年费合计 \(stats.fees.usdString)"
            )
        }
        .fixedSize()
    }
}

private struct HeroMetric: View {
    let title: String
    let value: String
    let progress: Double?
    let caption: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(verbatim: value)
                .font(.metricValue)
                .monospacedDigit()
            ThinProgressBar(value: progress ?? 0, tint: Theme.gold)
                .opacity(progress == nil ? 0 : 1)
            Text(verbatim: caption)
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(width: 180, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// The cards with money left on them now, most first. Clicking one opens the card.
private struct CardRail: View {
    @Environment(AppModel.self) private var model
    let entries: [CardRemaining]

    var body: some View {
        // The scroll view runs into the page margins, and its padding leaves room for the card shadows.
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 16) {
                ForEach(entries) { entry in
                    if let card = model.card(entry.cardID) {
                        RailCard(card: card, remaining: entry.remaining)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .padding(.horizontal, -20)
        .padding(.vertical, -8)
    }
}

private struct RailCard: View {
    @Environment(AppModel.self) private var model
    let card: UserCard
    let remaining: Amount

    private static let width: CGFloat = 132

    var body: some View {
        Button {
            model.selection = .card(card.id)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                CardArtFace(
                    source: model.artSource(for: card), name: card.name, issuer: card.issuer,
                    last4: card.last4, hex: card.colorHex, width: Self.width
                )
                Text(card.displayName)
                    .font(.caption)
                    .lineLimit(1)
                Text(verbatim: "剩 \(remaining.usdString)")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(Theme.gold)
            }
            .frame(width: Self.width, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("\(card.displayNameWithLast4)：本期剩 \(remaining.usdString)")
    }
}

/// Dashboard sections: enrollment first, then anything due within 7 days, then the rest by period.
private struct DashboardGroups {
    struct PeriodGroup: Identifiable {
        let period: CreditPeriod
        let items: [CreditItem]
        var id: CreditPeriod { period }
    }

    var enrollment: [CreditItem] = []
    var expiring: [CreditItem] = []
    var byPeriod: [PeriodGroup] = []
    var inactive: [CreditItem] = []

    var actionableCount: Int { enrollment.count + expiring.count + byPeriod.reduce(0) { $0 + $1.items.count } }

    init(items: [CreditItem]) {
        var rest: [CreditItem] = []
        for item in items {
            if !item.status.isActionable {
                inactive.append(item)
            } else if item.credit.needsEnrollment {
                enrollment.append(item)
            } else if let left = item.status.daysLeft, left <= 7 {
                expiring.append(item)
            } else {
                rest.append(item)
            }
        }
        let grouped = Dictionary(grouping: rest) { $0.credit.period }
        byPeriod = grouped.keys
            .sorted { $0.sortOrder < $1.sortOrder }
            .map { PeriodGroup(period: $0, items: grouped[$0] ?? []) }
    }
}

struct EmptyCardsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ContentUnavailableView {
            Label("还没有卡片", systemImage: "creditcard")
        } description: {
            Text(verbatim: "从内置的北美信用卡指南目录（\(model.catalog.cards.count) 张卡）添加你的信用卡，自动生成每张卡的 coupon book。")
        } actions: {
            Button("添加卡片…") { model.activeSheet = .addCard }
                .buttonStyle(.walletProminent)
                .controlSize(.large)
        }
    }
}

/// One credit with its current-period status and quick actions.
struct CreditRow: View {
    @Environment(AppModel.self) private var model
    let item: CreditItem
    var showCard = true

    /// Where the row's text starts: 14 pt padding + the card picture (40 pt) or category icon (28 pt) + 12 pt spacing.
    static func textInset(showCard: Bool) -> CGFloat {
        showCard ? 66 : 54
    }

    var body: some View {
        let credit = item.credit
        let status = item.status
        HStack(spacing: 12) {
            if showCard {
                CardThumb(source: model.artSource(cardID: item.cardID), hex: item.cardColorHex, width: 40)
                    .help(item.cardName)
            } else {
                CategoryIcon(category: credit.category)
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(credit.name)
                        .font(.body.weight(.medium))
                        .lineLimit(1)
                    if credit.needsEnrollment { Pill(text: "需登记", color: Theme.gold) }
                    if credit.conditional { Pill(text: "有条件") }
                    if !status.isActionable { Pill(text: status.state.badgeText, color: status.state.color) }
                    if !noteText.isEmpty {
                        Image(systemName: "info.circle")
                            .foregroundStyle(.secondary)
                            .help(noteText)
                    }
                }
                HStack(spacing: 4) {
                    if showCard {
                        Text(item.cardName)
                        Text(verbatim: "·")
                    }
                    Text(model.engine.periodLabel(for: credit, status: status, now: model.now))
                    if !credit.merchants.isEmpty {
                        Text(verbatim: "·")
                        Text(credit.merchants.joined(separator: "、"))
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text(credit.format(status.remaining))
                        .font(.body.weight(.semibold))
                    Text(verbatim: "/ \(credit.format(status.periodAmount))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                ThinProgressBar(value: status.progress)
                    .frame(width: 90)
                if status.isActionable, let daysLeft = status.daysLeft {
                    DeadlineBadge(daysLeft: daysLeft)
                }
            }
            .frame(width: 118, alignment: .trailing)
            HStack(spacing: 6) {
                if status.isActionable {
                    Button("用完") { model.markRemainingUsed(creditID: credit.id, cardID: item.cardID) }
                        .buttonStyle(.walletProminent)
                        .help("把本期剩余的 \(credit.format(status.remaining)) 记为已使用")
                    Button("记录…") {
                        model.activeSheet = .usage(cardID: item.cardID, creditID: credit.id, usageID: nil, suggestedDate: nil)
                    }
                    .buttonStyle(.wallet)
                }
            }
            .controlSize(.small)
            .frame(width: 124, alignment: .trailing)
        }
        .padding(.vertical, 9)
        .padding(.horizontal, 14)
        .contentShape(Rectangle())
        .rowHover()
        .contextMenu {
            CreditMenuItems(cardID: item.cardID, credit: credit, status: status, showGoToCard: showCard)
        }
    }

    private var noteText: String {
        [item.credit.notes, item.credit.userNote].filter { !$0.isEmpty }.joined(separator: "\n")
    }
}

/// Context-menu actions shared by every credit row.
struct CreditMenuItems: View {
    @Environment(AppModel.self) private var model
    let cardID: UUID
    let credit: Credit
    let status: CreditStatus
    var showGoToCard = true

    var body: some View {
        Button("记录使用…") {
            model.activeSheet = .usage(cardID: cardID, creditID: credit.id, usageID: nil, suggestedDate: nil)
        }
        if status.isActionable {
            Button("标记本期已用完") { model.markRemainingUsed(creditID: credit.id, cardID: cardID) }
        }
        Divider()
        Button("编辑福利…") { model.activeSheet = .editCredit(cardID: cardID, creditID: credit.id) }
        if credit.enrollmentRequired {
            Button(credit.isEnrolled ? "标记为未登记" : "标记为已登记") {
                model.setEnrolled(!credit.isEnrolled, creditID: credit.id, cardID: cardID)
            }
        }
        Button(credit.isHidden ? "取消隐藏" : "隐藏此福利") {
            model.setHidden(!credit.isHidden, creditID: credit.id, cardID: cardID)
        }
        if showGoToCard || guideURL != nil {
            Divider()
        }
        if showGoToCard {
            Button("前往卡片") { model.selection = .card(cardID) }
        }
        if let guideURL {
            Button("在北美信用卡指南中打开") { model.open(guideURL) }
        }
    }

    private var guideURL: URL? {
        model.card(cardID).flatMap { model.guideURL(for: $0) }
    }
}
