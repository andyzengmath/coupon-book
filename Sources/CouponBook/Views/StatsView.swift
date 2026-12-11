import Charts
import CouponBookCore
import SwiftUI

/// Calendar-year statistics over all cards: totals, per-card value vs. fee, usage by month and by category.
struct StatsView: View {
    @Environment(AppModel.self) private var model

    @LocalState private var year: Int
    @LocalState private var includeArchived = false

    private static let nominalSeries = "面值"
    private static let usedSeries = "已使用"

    init() {
        _year = LocalState(initialValue: Calendar.couponBook.component(.year, from: Date()))
    }

    var body: some View {
        if model.data.cards.isEmpty {
            EmptyCardsView()
                .navigationTitle("年度统计")
        } else {
            content
        }
    }

    private var countedCards: [UserCard] {
        guard includeArchived else { return model.activeCards }
        return model.data.cards.map { card in
            var counted = card
            counted.isArchived = false
            return counted
        }
    }

    private var content: some View {
        let stats = StatsCalculator.yearStats(cards: countedCards, year: year, now: model.now, engine: model.engine)
        let labels = cardLabels(stats.cards)
        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                if stats.cards.isEmpty {
                    ContentUnavailableView(
                        "没有计入统计的卡片",
                        systemImage: "archivebox",
                        description: Text("所有卡片都已归档。勾选“包含已归档卡片”即可查看它们的统计。")
                    )
                    .frame(maxWidth: .infinity, minHeight: 240)
                } else {
                    tiles(stats)
                    SectionBox(title: "各卡福利面值与已使用") {
                        cardChart(stats, labels: labels)
                            .padding(16)
                    }
                    HStack(alignment: .top, spacing: 20) {
                        SectionBox(title: "每月使用", trailing: "按使用日期") {
                            monthChart(stats)
                                .padding(16)
                        }
                        .frame(minWidth: 320)
                        SectionBox(title: "按类别") {
                            categoryPanel(stats)
                                .padding(16)
                        }
                        .frame(minWidth: 320)
                    }
                    SectionBox(title: "按卡片明细") {
                        cardTable(stats, labels: labels)
                            .padding(16)
                    }
                    Text("面值按自然年计算，多年一次的福利按年平摊；只统计美元福利，不含隐藏的福利。错过 = 已经结束但没用完的周期（添加卡片之前结束的周期不计）。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(20)
        }
        .navigationTitle("年度统计")
    }

    // MARK: Header and tiles

    private var header: some View {
        HStack(spacing: 12) {
            Text(verbatim: "\(year)年")
                .font(.pageTitle)
            Spacer()
            if !model.archivedCards.isEmpty {
                Toggle("包含已归档卡片", isOn: $includeArchived)
                    .toggleStyle(.checkbox)
            }
            Picker("年份", selection: $year) {
                ForEach(yearRange, id: \.self) { y in
                    Text(verbatim: "\(y)年").tag(y)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .fixedSize()
        }
    }

    private func tiles(_ stats: YearStats) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
            StatTile(
                title: "福利面值", value: stats.nominal.usdString, subtitle: "\(stats.cards.count) 张卡 · 仅计美元福利",
                systemImage: "ticket"
            )
            StatTile(
                title: "已使用", value: stats.used.usdString, subtitle: usedSubtitle(stats),
                systemImage: "checkmark.circle",
                progress: stats.used.ratio(of: stats.nominal), progressLabel: stats.used.percentText(of: stats.nominal)
            )
            StatTile(
                title: "错过", value: stats.missed.usdString, subtitle: "已结束未用完",
                systemImage: "xmark.circle", valueColor: stats.missed.isPositive ? Theme.warning : Theme.label
            )
            StatTile(
                title: "年费", value: stats.fees.usdString, subtitle: feeSubtitle(stats),
                systemImage: "creditcard"
            )
            StatTile(
                title: "净值", value: stats.net.usdString, subtitle: paybackText(used: stats.used, fee: stats.fees),
                systemImage: "chart.line.uptrend.xyaxis", valueColor: stats.net >= .zero ? Theme.label : Theme.critical,
                progress: stats.used.ratio(of: stats.fees)
            )
        }
    }

    private func usedSubtitle(_ stats: YearStats) -> String {
        guard let percent = stats.used.percent(of: stats.nominal) else { return "没有可用面值" }
        return "使用率 \(percent)%"
    }

    private func feeSubtitle(_ stats: YearStats) -> String {
        let paying = stats.cards.filter { $0.annualFee.isPositive }.count
        return paying == 0 ? "全部免年费" : "\(paying) 张卡收年费"
    }

    private func paybackText(used: Amount, fee: Amount) -> String {
        guard let percent = used.percent(of: fee) else { return "无年费" }
        return "回本 \(percent)%"
    }

    // MARK: Charts

    private struct CardBarPoint: Identifiable {
        let id: String
        let label: String
        let series: String
        let value: Double
        let text: String
    }

    private func cardChart(_ stats: YearStats, labels: [UUID: String]) -> some View {
        let points = stats.cards.flatMap { card -> [CardBarPoint] in
            let label = labels[card.id] ?? card.name
            return [
                CardBarPoint(
                    id: "\(card.id.uuidString)-n", label: label, series: Self.nominalSeries,
                    value: card.nominal.value, text: card.nominal.usdString
                ),
                CardBarPoint(
                    id: "\(card.id.uuidString)-u", label: label, series: Self.usedSeries,
                    value: card.used.value, text: card.used.usdString
                ),
            ]
        }
        return Chart(points) { point in
            BarMark(x: .value("金额", point.value), y: .value("卡片", point.label))
                .foregroundStyle(by: .value("类型", point.series))
                .position(by: .value("类型", point.series))
                .cornerRadius(3)
                .annotation(position: .trailing, spacing: 4) {
                    Text(point.text)
                        .font(.caption2)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
        }
        .chartForegroundStyleScale([Self.nominalSeries: Theme.chartNeutral, Self.usedSeries: Theme.gold])
        .chartLegend(position: .top, alignment: .leading)
        .chartXAxis {
            AxisMarks { value in
                AxisGridLine().foregroundStyle(Theme.hairline)
                AxisValueLabel {
                    if let amount = value.as(Double.self) {
                        Text(Amount(amount).usdString)
                    }
                }
            }
        }
        .frame(height: CGFloat(stats.cards.count) * 46 + 60)
    }

    @ViewBuilder
    private func monthChart(_ stats: YearStats) -> some View {
        if stats.used.isZero {
            placeholder("本年度还没有使用记录", systemImage: "chart.bar")
                .frame(height: 220)
        } else {
            let currentMonth = model.calendar.component(.month, from: model.now)
            let isCurrentYear = year == model.currentYear
            Chart(stats.months) { month in
                let strength = isCurrentYear && month.month == currentMonth ? 1.0 : 0.45
                BarMark(x: .value("月份", "\(month.month)月"), y: .value("已使用", month.used.value))
                    .foregroundStyle(Theme.gold.opacity(strength))
                    .cornerRadius(3)
                    .annotation(position: .top, spacing: 2) {
                        if month.used.isPositive {
                            Text(month.used.usdString)
                                .font(.caption2)
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }
            }
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisGridLine().foregroundStyle(Theme.hairline)
                    AxisValueLabel {
                        if let amount = value.as(Double.self) {
                            Text(Amount(amount).usdString)
                        }
                    }
                }
            }
            .frame(height: 220)
        }
    }

    @ViewBuilder
    private func categoryPanel(_ stats: YearStats) -> some View {
        if stats.categories.isEmpty {
            placeholder("没有可统计的美元福利", systemImage: "chart.pie")
                .frame(height: 220)
        } else {
            HStack(alignment: .center, spacing: 20) {
                donut(stats)
                VStack(spacing: 8) {
                    ForEach(stats.categories) { category in
                        categoryRow(category)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func donut(_ stats: YearStats) -> some View {
        let used = stats.categories.filter { $0.used.isPositive }
        return ZStack {
            if used.isEmpty {
                Circle()
                    .stroke(Theme.track, lineWidth: 24)
                    .padding(12)
            } else {
                Chart(used) { category in
                    SectorMark(angle: .value("已使用", category.used.value), innerRadius: .ratio(0.62), angularInset: 1.5)
                        .foregroundStyle(category.category.color)
                        .cornerRadius(3)
                }
            }
            VStack(spacing: 2) {
                Text("已使用")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(stats.used.usdString)
                    .font(.headline)
                    .monospacedDigit()
            }
        }
        .frame(width: 160, height: 160)
    }

    private func categoryRow(_ category: CategoryYearStats) -> some View {
        HStack(spacing: 8) {
            CategoryIcon(category: category.category, size: 22)
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(category.category.displayName)
                        .font(.callout)
                        .lineLimit(1)
                    Spacer(minLength: 6)
                    Text(verbatim: "\(category.used.usdString) / \(category.nominal.usdString)")
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                ThinProgressBar(value: category.used.fraction(of: category.nominal), tint: category.category.color, height: 4)
            }
        }
    }

    private func placeholder(_ text: String, systemImage: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: systemImage)
                .font(.title)
                .foregroundStyle(.tertiary)
            Text(text)
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: Table

    private func cardTable(_ stats: YearStats, labels: [UUID: String]) -> some View {
        Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 9) {
            GridRow {
                columnHeader("卡片")
                columnHeader("年费").gridColumnAlignment(.trailing)
                columnHeader("福利面值").gridColumnAlignment(.trailing)
                columnHeader("已使用").gridColumnAlignment(.trailing)
                columnHeader("错过").gridColumnAlignment(.trailing)
                columnHeader("净值").gridColumnAlignment(.trailing)
                columnHeader("回本").gridColumnAlignment(.trailing)
            }
            Divider()
            ForEach(stats.cards) { card in
                GridRow {
                    cardCell(card, label: labels[card.id] ?? card.name)
                    money(card.annualFee)
                    money(card.nominal)
                    money(card.used)
                    money(card.missed, color: card.missed.isPositive ? Theme.warning : .secondary)
                    money(card.net, color: card.net >= .zero ? .primary : Theme.critical)
                    paybackCell(used: card.used, fee: card.annualFee)
                }
            }
            Divider()
            GridRow {
                Text("合计")
                    .fontWeight(.semibold)
                money(stats.fees).fontWeight(.semibold)
                money(stats.nominal).fontWeight(.semibold)
                money(stats.used).fontWeight(.semibold)
                money(stats.missed, color: stats.missed.isPositive ? Theme.warning : .secondary).fontWeight(.semibold)
                money(stats.net, color: stats.net >= .zero ? .primary : Theme.critical).fontWeight(.semibold)
                paybackCell(used: stats.used, fee: stats.fees).fontWeight(.semibold)
            }
        }
        .font(.callout)
    }

    private func columnHeader(_ title: String) -> some View {
        Text(title)
            .font(.caption.weight(.medium))
            .foregroundStyle(.secondary)
    }

    private func cardCell(_ card: CardYearStats, label: String) -> some View {
        Button {
            model.selection = .card(card.id)
        } label: {
            HStack(spacing: 8) {
                CardThumb(source: model.artSource(cardID: card.id), hex: card.colorHex, width: 24)
                Text(label)
                    .lineLimit(1)
                if model.card(card.id)?.isArchived == true {
                    Pill(text: "已归档")
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("打开这张卡")
    }

    private func money(_ amount: Amount, color: Color = .primary) -> some View {
        Text(amount.usdString)
            .monospacedDigit()
            .foregroundStyle(color)
    }

    private func paybackCell(used: Amount, fee: Amount) -> some View {
        Text(used.percent(of: fee).map { "\($0)%" } ?? "—")
            .monospacedDigit()
            .foregroundStyle(.secondary)
    }

    // MARK: Helpers

    private var yearRange: [Int] {
        let engine = model.engine
        var first = min(model.currentYear, year)
        for card in model.data.cards {
            first = min(first, engine.year(of: card.createdAt))
            for credit in card.credits {
                for usage in credit.usages {
                    first = min(first, engine.year(of: usage.date))
                }
            }
        }
        let last = max(model.currentYear + 1, year)
        return Array((first...last).reversed())
    }

    /// Chart categories must be unique, so cards that share a name get their last 4 digits (or a number) appended.
    private func cardLabels(_ cards: [CardYearStats]) -> [UUID: String] {
        var nameCounts: [String: Int] = [:]
        for card in cards { nameCounts[card.name, default: 0] += 1 }
        var labels: [UUID: String] = [:]
        var taken = Set<String>()
        for card in cards {
            var label = card.name
            if nameCounts[card.name, default: 0] > 1, let userCard = model.card(card.id) {
                label = userCard.displayNameWithLast4
            }
            let base = label
            var suffix = 2
            while taken.contains(label) {
                label = "\(base) #\(suffix)"
                suffix += 1
            }
            taken.insert(label)
            labels[card.id] = label
        }
        return labels
    }
}
