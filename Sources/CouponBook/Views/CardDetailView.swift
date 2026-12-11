import CouponBookCore
import SwiftUI

/// One card: header, the selected year's value, credits grouped by period (with a punch grid for
/// monthly / quarterly / semiannual credits), the year's usage history and the hidden credits.
struct CardDetailView: View {
    @Environment(AppModel.self) private var model
    let cardID: UUID

    @LocalState private var year: Int
    @LocalState private var showAllHistory = false
    @LocalState private var showHidden = false
    @LocalState private var confirmDelete = false

    private static let historyPreviewCount = 20

    init(cardID: UUID) {
        self.cardID = cardID
        _year = LocalState(initialValue: Calendar.couponBook.component(.year, from: Date()))
    }

    var body: some View {
        if let card = model.card(cardID) {
            content(card)
        } else {
            ContentUnavailableView("卡片不存在", systemImage: "creditcard", description: Text("这张卡片可能已被删除。"))
        }
    }

    private func content(_ card: UserCard) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header(card)
                yearSection(card)
                creditSections(card)
                historySection(card)
                hiddenSection(card)
            }
            .padding(20)
        }
        .navigationTitle(card.displayNameWithLast4)
        .navigationSubtitle(card.issuer)
        .toolbar {
            ToolbarItemGroup {
                Button {
                    model.activeSheet = .editCredit(cardID: card.id, creditID: nil)
                } label: {
                    Label("添加自定义福利", systemImage: "plus")
                }
                .help("为这张卡添加自定义福利")
                Button {
                    model.activeSheet = .editCard(card.id)
                } label: {
                    Label("编辑卡片", systemImage: "pencil")
                }
                .help("编辑卡片信息")
                Menu {
                    if let url = model.guideURL(for: card) {
                        Button("在北美信用卡指南中打开") { model.open(url) }
                        Divider()
                    }
                    Button(card.isArchived ? "取消归档" : "归档卡片") {
                        model.setArchived(!card.isArchived, cardID: card.id)
                    }
                    Button("删除卡片…", role: .destructive) { confirmDelete = true }
                } label: {
                    Label("更多", systemImage: "ellipsis.circle")
                }
                .help("更多操作")
            }
        }
        .confirmationDialog("删除这张卡片？", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("删除", role: .destructive) { model.deleteCard(card.id) }
            Button("取消", role: .cancel) {}
        } message: {
            Text("“\(card.displayName)”及其全部使用记录将被删除，可通过“编辑 › 撤销”恢复。如果只是不再使用，建议改为归档。")
        }
    }

    // MARK: Header

    private func header(_ card: UserCard) -> some View {
        HStack(alignment: .top, spacing: 20) {
            CardArtFace(
                source: model.artSource(for: card), name: card.name, issuer: card.issuer,
                last4: card.last4, hex: card.colorHex, width: 260
            )
            .padding(6)
            VStack(alignment: .leading, spacing: 8) {
                Text(card.displayName)
                    .font(.pageTitle)
                    .textSelection(.enabled)
                if card.displayName != card.name {
                    Text(card.name)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
                HStack(spacing: 6) {
                    if !card.issuer.isEmpty { Pill(text: card.issuer) }
                    Pill(text: "年费 \(card.annualFee.usdString)")
                    if card.catalogID == nil { Pill(text: "自定义卡片") }
                    if card.isArchived { Pill(text: "已归档", color: Theme.warning) }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Label(creditCountText(card), systemImage: "ticket")
                    if let openDate = card.openDate {
                        Label(openDateText(openDate), systemImage: "calendar")
                    }
                }
                .font(.callout)
                .foregroundStyle(.secondary)
                if card.needsOpenDate {
                    HStack(spacing: 8) {
                        Label("部分福利按会员年计算，请填写开卡日期", systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(Theme.warning)
                        Button("填写…") { model.activeSheet = .editCard(card.id) }
                            .buttonStyle(.wallet)
                            .controlSize(.small)
                    }
                    .font(.callout)
                }
                if !card.notes.isEmpty {
                    Text(card.notes)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
                if let url = model.guideURL(for: card) {
                    Button {
                        model.open(url)
                    } label: {
                        Label("在北美信用卡指南中查看", systemImage: "safari")
                    }
                    .walletLink()
                }
            }
            Spacer(minLength: 0)
        }
    }

    private func creditCountText(_ card: UserCard) -> String {
        let hidden = card.credits.count - card.visibleCredits.count
        return hidden > 0 ? "\(card.visibleCredits.count) 项福利（另有 \(hidden) 项已隐藏）" : "\(card.visibleCredits.count) 项福利"
    }

    private func openDateText(_ date: Date) -> String {
        "开卡日期 \(DayString.full(date, calendar: model.calendar))"
    }

    // MARK: Year value

    private func yearSection(_ card: UserCard) -> some View {
        // Archived cards are excluded from the overall statistics, but their own page still shows their value.
        var counted = card
        counted.isArchived = false
        let stats = StatsCalculator.yearStats(cards: [counted], year: year, now: model.now, engine: model.engine)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(verbatim: "\(year)年价值")
                    .font(.headline)
                Spacer()
                Picker("年份", selection: $year) {
                    ForEach(yearRange(card), id: \.self) { y in
                        Text(verbatim: "\(y)年").tag(y)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .fixedSize()
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                StatTile(title: "福利面值", value: stats.nominal.usdString, subtitle: "仅计美元福利", systemImage: "ticket")
                StatTile(title: "已使用", value: stats.used.usdString, subtitle: "错过 \(stats.missed.usdString)", systemImage: "checkmark.circle",
                         progress: stats.used.ratio(of: stats.nominal), progressLabel: stats.used.percentText(of: stats.nominal))
                StatTile(title: "年费", value: stats.fees.usdString, subtitle: feeSubtitle(card), systemImage: "creditcard")
                StatTile(title: "净值", value: stats.net.usdString, subtitle: paybackText(stats), systemImage: "chart.line.uptrend.xyaxis",
                         valueColor: stats.net >= .zero ? Theme.label : Theme.critical, progress: stats.used.ratio(of: stats.fees))
            }
            if card.credits.contains(where: { !$0.isHidden && hasPunchGrid($0.period) }) {
                PunchLegend()
            }
        }
    }

    private func feeSubtitle(_ card: UserCard) -> String? {
        guard let catalogFee = card.catalogAnnualFee, catalogFee != card.annualFee else { return nil }
        return "目录年费 \(catalogFee.usdString)"
    }

    private func paybackText(_ stats: YearStats) -> String {
        guard let percent = stats.used.percent(of: stats.fees) else { return "无年费" }
        return "回本 \(percent)%"
    }

    private func yearRange(_ card: UserCard) -> [Int] {
        let engine = model.engine
        var first = min(engine.year(of: card.createdAt), model.currentYear, year)
        for credit in card.credits {
            for usage in credit.usages {
                first = min(first, engine.year(of: usage.date))
            }
        }
        let last = max(model.currentYear + 1, year)
        return Array((first...last).reversed())
    }

    private func hasPunchGrid(_ period: CreditPeriod) -> Bool {
        period == .monthly || period == .quarterly || period == .semiannual
    }

    // MARK: Credits

    @ViewBuilder
    private func creditSections(_ card: UserCard) -> some View {
        let visible = card.credits.filter { !$0.isHidden }
        if visible.isEmpty {
            SectionBox(title: "福利") {
                HStack {
                    Label("这张卡没有可显示的福利", systemImage: "ticket")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("添加自定义福利…") { model.activeSheet = .editCredit(cardID: card.id, creditID: nil) }
                        .buttonStyle(.wallet)
                }
                .padding(12)
            }
        } else {
            let periods = CreditPeriod.allCases
                .filter { period in visible.contains { $0.period == period } }
                .sorted { $0.sortOrder < $1.sortOrder }
            ForEach(periods) { period in
                let items = visible.filter { $0.period == period }.map { creditItem($0, in: card) }
                let remaining = items.remainingUSD
                SectionBox(title: period.sectionTitle, trailing: remaining.isPositive ? "剩余 \(remaining.usdString)" : nil) {
                    DividedRows(items: items, dividerInset: CreditRow.textInset(showCard: false)) { item in
                        VStack(alignment: .leading, spacing: 0) {
                            CreditRow(item: item, showCard: false)
                            let cells = model.engine.cells(for: item.credit, year: year, now: model.now, trackingSince: card.createdAt)
                            if !cells.isEmpty {
                                PunchGrid(cardID: card.id, credit: item.credit, cells: cells)
                                    .padding(.leading, CreditRow.textInset(showCard: false))
                                    .padding(.trailing, 14)
                                    .padding(.bottom, 10)
                            }
                        }
                    }
                }
            }
        }
    }

    private func creditItem(_ credit: Credit, in card: UserCard) -> CreditItem {
        CreditItem(
            cardID: card.id,
            cardName: card.displayName,
            cardColorHex: card.colorHex,
            credit: credit,
            status: model.status(of: credit, in: card)
        )
    }

    // MARK: History

    @ViewBuilder
    private func historySection(_ card: UserCard) -> some View {
        let entries = card.credits
            .flatMap { credit in credit.usages.map { UsageEntry(credit: credit, usage: $0) } }
            .filter { model.engine.year(of: $0.usage.date) == year }
            .sorted { $0.usage.date > $1.usage.date }
        let shown = showAllHistory ? entries : Array(entries.prefix(Self.historyPreviewCount))
        let usdTotal = entries.filter { $0.credit.unit == .usd }.sum { $0.usage.amount }
        SectionBox(title: "\(year)年使用记录", trailing: entries.isEmpty ? nil : "\(entries.count) 笔 · \(usdTotal.usdString)") {
            if entries.isEmpty {
                Text("这一年还没有使用记录。点福利右侧的“记录…”或下方的月份格子即可添加。")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
            } else {
                DividedRows(items: shown, dividerInset: 12) { entry in
                    UsageHistoryRow(cardID: card.id, entry: entry)
                }
                if entries.count > Self.historyPreviewCount {
                    Divider()
                    Button(showAllHistory ? "收起" : "显示全部 \(entries.count) 笔") { showAllHistory.toggle() }
                        .walletLink()
                        .frame(maxWidth: .infinity)
                        .padding(8)
                }
            }
        }
    }

    // MARK: Hidden credits

    @ViewBuilder
    private func hiddenSection(_ card: UserCard) -> some View {
        let hidden = card.credits.filter(\.isHidden)
        if !hidden.isEmpty {
            DisclosureGroup(isExpanded: $showHidden) {
                VStack(spacing: 0) {
                    DividedRows(items: hidden, dividerInset: CreditRow.textInset(showCard: false)) { credit in
                        HiddenCreditRow(cardID: card.id, credit: credit)
                    }
                }
                .surfaceCard()
                .padding(.top, 6)
            } label: {
                Text(verbatim: "已隐藏的福利（\(hidden.count)）")
                    .font(.headline)
            }
        }
    }
}

// MARK: - Punch grid

/// One cell per month / quarter / half-year of the selected year; clicking a past or current cell records a usage.
private struct PunchGrid: View {
    @Environment(AppModel.self) private var model
    let cardID: UUID
    let credit: Credit
    let cells: [PeriodCell]

    var body: some View {
        HStack(spacing: 4) {
            ForEach(cells) { cell in
                Button {
                    record(cell)
                } label: {
                    PunchCellLabel(cell: cell, isCurrent: isCurrent(cell))
                }
                .buttonStyle(.plain)
                .help(helpText(cell))
            }
        }
        .frame(maxWidth: 440, alignment: .leading)
    }

    private func isCurrent(_ cell: PeriodCell) -> Bool {
        cell.interval.start <= model.now && model.now < cell.interval.end
    }

    private func canRecord(_ cell: PeriodCell) -> Bool {
        cell.state != .future && cell.state != .inactive
    }

    private func record(_ cell: PeriodCell) {
        guard canRecord(cell) else { return }
        let date: Date
        if isCurrent(cell) {
            date = model.now
        } else {
            let window = model.engine.clipped(cell.interval, to: credit)
            date = model.engine.lastDay(beforeExclusiveEnd: window.end)
        }
        model.activeSheet = .usage(cardID: cardID, creditID: credit.id, usageID: nil, suggestedDate: date)
    }

    private func helpText(_ cell: PeriodCell) -> String {
        let name: String
        switch credit.period {
        case .monthly: name = "\(cell.label)月"
        case .semiannual: name = "\(cell.label)半年"
        default: name = cell.label
        }
        var text = "\(name) · \(credit.format(cell.used)) / \(credit.format(cell.amount)) · \(cell.state.helpText)"
        if canRecord(cell) { text += "\n点击记录使用" }
        return text
    }
}

private struct PunchCellLabel: View {
    let cell: PeriodCell
    let isCurrent: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 4)
        Text(cell.label)
            .font(.caption2.weight(.semibold))
            .monospacedDigit()
            .foregroundStyle(cell.state.textColor)
            .frame(maxWidth: .infinity, minHeight: 20)
            .background(cell.state.fill, in: shape)
            .overlay {
                if isCurrent {
                    shape.strokeBorder(Theme.gold, lineWidth: 1.5)
                } else if cell.state == .inactive {
                    shape.strokeBorder(Color.secondary.opacity(0.35), style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
                }
            }
            .contentShape(shape)
    }
}

private struct PunchLegend: View {
    private let states: [PeriodCellState] = [.used, .partial, .missed, .current, .future]

    var body: some View {
        HStack(spacing: 12) {
            Text("格子图例")
            ForEach(states, id: \.self) { state in
                HStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(state.fill)
                        .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(Color.primary.opacity(0.1)))
                        .frame(width: 12, height: 12)
                    Text(state.helpText)
                }
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }
}

// MARK: - History rows

private struct UsageEntry: Identifiable {
    let credit: Credit
    let usage: Usage
    var id: UUID { usage.id }
}

private struct UsageHistoryRow: View {
    @Environment(AppModel.self) private var model
    let cardID: UUID
    let entry: UsageEntry

    var body: some View {
        HStack(spacing: 10) {
            Text(model.engine.dotted(entry.usage.date))
                .font(.callout)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 84, alignment: .leading)
            CategoryIcon(category: entry.credit.category, size: 20)
            VStack(alignment: .leading, spacing: 1) {
                Text(entry.credit.name)
                    .lineLimit(1)
                if !entry.usage.note.isEmpty {
                    Text(entry.usage.note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            Text(entry.credit.format(entry.usage.amount))
                .font(.body.weight(.medium))
                .monospacedDigit()
            Button(action: edit) {
                Image(systemName: "pencil")
            }
            .buttonStyle(.borderless)
            .help("编辑这条记录")
            Button(action: delete) {
                Image(systemName: "trash")
            }
            .buttonStyle(.borderless)
            .help("删除这条记录（可撤销）")
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 12)
        .contentShape(Rectangle())
        .onTapGesture(count: 2, perform: edit)
        .contextMenu {
            Button("编辑记录…", action: edit)
            Button("删除记录", role: .destructive, action: delete)
        }
    }

    private func edit() {
        model.activeSheet = .usage(cardID: cardID, creditID: entry.credit.id, usageID: entry.usage.id, suggestedDate: nil)
    }

    private func delete() {
        model.deleteUsage(entry.usage.id, creditID: entry.credit.id, cardID: cardID)
    }
}

// MARK: - Hidden credits

private struct HiddenCreditRow: View {
    @Environment(AppModel.self) private var model
    let cardID: UUID
    let credit: Credit

    var body: some View {
        HStack(spacing: 12) {
            CategoryIcon(category: credit.category)
                .opacity(0.6)
            VStack(alignment: .leading, spacing: 2) {
                Text(credit.name)
                Text(credit.scheduleDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("编辑…") { model.activeSheet = .editCredit(cardID: cardID, creditID: credit.id) }
                .buttonStyle(.wallet)
            Button("取消隐藏") { model.setHidden(false, creditID: credit.id, cardID: cardID) }
                .buttonStyle(.wallet)
        }
        .controlSize(.small)
        .padding(.vertical, 8)
        .padding(.horizontal, 14)
    }
}
