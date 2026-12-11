import CouponBookCore
import SwiftUI

/// Adds a custom credit to a card, or edits any existing credit (catalog or custom).
struct CreditEditorSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    let cardID: UUID
    let creditID: UUID?

    @LocalState private var draft = CreditDraft()
    @LocalState private var original: CreditDraft? = nil
    @LocalState private var isEnrolled = false
    @LocalState private var isHidden = false
    @LocalState private var userNote = ""
    @LocalState private var showMonths = false
    @LocalState private var confirmDelete = false
    @LocalState private var loaded = false

    var body: some View {
        if let found = lookup() {
            content(card: found.card, existing: found.existing)
                .frame(width: 520, height: 660)
        } else if loaded {
            Color.clear
                .frame(width: 520, height: 660)
        } else {
            VStack(spacing: 12) {
                ContentUnavailableView(
                    "找不到这项福利",
                    systemImage: "questionmark.square.dashed",
                    description: Text("福利可能已被删除。")
                )
                Button("关闭") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(20)
            .frame(width: 360, height: 240)
        }
    }

    private func lookup() -> (card: UserCard, existing: Credit?)? {
        guard let card = model.card(cardID) else { return nil }
        guard let creditID else { return (card, nil) }
        guard let credit = card.credit(id: creditID) else { return nil }
        return (card, credit)
    }

    private func content(card: UserCard, existing: Credit?) -> some View {
        let list = notices(card: card, existing: existing)
        let canSave = isComplete && !list.contains { $0.kind == .error }
        return VStack(spacing: 0) {
            header(card: card, existing: existing)
            Form {
                basicSection
                if draft.period == .monthly {
                    monthsSection
                }
                merchantsSection
                validitySection
                conditionSection
                personalSection(isNew: existing == nil)
            }
            .formStyle(.grouped)
            Divider()
            if !list.isEmpty {
                NoticeList(notices: list)
            }
            buttons(card: card, existing: existing, canSave: canSave)
        }
        .onAppear { load(existing: existing) }
        .confirmationDialog("删除这项福利？", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("删除", role: .destructive) {
                if let existing {
                    model.deleteCredit(existing.id, cardID: card.id)
                }
                dismiss()
            }
        } message: {
            Text(deleteMessage(existing))
        }
    }

    // MARK: - Header

    private func header(card: UserCard, existing: Credit?) -> some View {
        HStack(alignment: .top, spacing: 12) {
            CategoryIcon(category: draft.category, size: 36)
            VStack(alignment: .leading, spacing: 3) {
                Text(existing == nil ? "添加自定义福利" : "编辑福利")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(headerTitle)
                    .font(.title3.weight(.semibold))
                    .lineLimit(2)
                Text(card.displayNameWithLast4)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
            if let existing {
                if existing.isCustomized {
                    Pill(text: "已自定义", color: Theme.gold)
                } else if existing.isFromCatalog {
                    Pill(text: "福利目录")
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }

    private var headerTitle: String {
        let name = trimmed(draft.name)
        return name.isEmpty ? "未命名福利" : name
    }

    // MARK: - Sections

    private var basicSection: some View {
        Section("基本") {
            TextField("名称", text: $draft.name, prompt: Text("必填，例如 Uber Cash"))
            Picker("类别", selection: $draft.category) {
                ForEach(CreditCategory.allCases) { category in
                    Label(category.displayName, systemImage: category.symbolName)
                        .tag(category)
                }
            }
            Picker("周期", selection: $draft.period) {
                ForEach(CreditPeriod.allCases) { period in
                    Text(period.displayName)
                        .tag(period)
                }
            }
            if draft.period == .multiYear {
                Stepper(value: $draft.years, in: 2...10) {
                    Text(verbatim: "间隔：每 \(draft.years) 年")
                }
            }
            Picker("单位", selection: $draft.unit) {
                ForEach(CreditUnit.allCases) { unit in
                    Text(unit.displayName)
                        .tag(unit)
                }
            }
            .pickerStyle(.segmented)
            if draft.unit == .count {
                TextField("单位名称", text: $draft.unitLabel, prompt: Text("晚 / 张 / 次"))
            }
            amountRow
        }
    }

    private var amountRow: some View {
        LabeledContent(amountTitle) {
            HStack(spacing: 6) {
                if draft.unit == .usd {
                    Text("$")
                        .foregroundStyle(.secondary)
                }
                TextField(amountTitle, text: $draft.amountText, prompt: Text(draft.unit == .usd ? "0" : "1"))
                    .labelsHidden()
                    .textFieldStyle(.roundedBorder)
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .frame(width: 110)
                if draft.unit == .count {
                    Text(countLabel)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var amountTitle: String {
        draft.unit == .usd ? "面值" : "数量"
    }

    private var countLabel: String {
        let label = trimmed(draft.unitLabel)
        return label.isEmpty ? "次" : label
    }

    private var monthsSection: some View {
        Section {
            DisclosureGroup("按月份调整金额", isExpanded: $showMonths) {
                Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 8) {
                    ForEach(0..<4, id: \.self) { row in
                        GridRow {
                            ForEach(0..<3, id: \.self) { column in
                                let index = row * 3 + column
                                let name = "\(index + 1)月"
                                HStack(spacing: 6) {
                                    Text(name)
                                        .monospacedDigit()
                                        .frame(width: 34, alignment: .trailing)
                                    TextField(name, text: $draft.monthTexts[index], prompt: Text(monthPrompt))
                                        .labelsHidden()
                                        .textFieldStyle(.roundedBorder)
                                        .multilineTextAlignment(.trailing)
                                        .monospacedDigit()
                                        .frame(width: 80)
                                }
                            }
                        }
                    }
                }
                .padding(.vertical, 4)
            }
        } footer: {
            Text("留空表示使用默认面值；填 0 表示该月没有额度。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var monthPrompt: String {
        let value = trimmed(draft.amountText)
        return value.isEmpty ? "默认" : value
    }

    private var merchantsSection: some View {
        Section("适用商家") {
            TextField(
                "适用商家",
                text: $draft.merchantsText,
                prompt: Text("可选，用逗号分隔，例如 Uber, Uber Eats"),
                axis: .vertical
            )
            .lineLimit(1...4)
            .labelsHidden()
        }
    }

    private var validitySection: some View {
        Section {
            Toggle("设置开始日期", isOn: $draft.hasValidFrom)
            if draft.hasValidFrom {
                DatePicker("开始日期", selection: $draft.validFrom, displayedComponents: .date)
            }
            Toggle("设置结束日期", isOn: $draft.hasValidUntil)
            if draft.hasValidUntil {
                DatePicker("结束日期（含当天）", selection: $draft.validUntil, displayedComponents: .date)
            }
        } header: {
            Text("有效期")
        } footer: {
            Text("不设置表示长期有效。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var conditionSection: some View {
        Section("条件") {
            Toggle("需要登记（enroll）", isOn: $draft.enrollmentRequired)
            if draft.enrollmentRequired {
                Toggle("我已登记", isOn: $isEnrolled)
            }
            Toggle("有使用条件（如消费门槛）", isOn: $draft.conditional)
            TextField(
                "说明",
                text: $draft.notes,
                prompt: Text("可选，例如 需先在 App 中绑定这张卡"),
                axis: .vertical
            )
            .lineLimit(2...5)
        }
    }

    private func personalSection(isNew: Bool) -> some View {
        Section {
            if !isNew {
                Toggle("隐藏这项福利", isOn: $isHidden)
            }
            TextField(
                "我的备注",
                text: $userNote,
                prompt: Text("可选，例如 已选择 United 作为航空公司"),
                axis: .vertical
            )
            .lineLimit(1...4)
        } header: {
            Text("我的")
        } footer: {
            if !isNew {
                Text("隐藏后不再提醒，也不计入统计，可在卡片详情的「已隐藏的福利」中找回。福利目录更新不会覆盖「我的备注」。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Buttons

    private func buttons(card: UserCard, existing: Credit?, canSave: Bool) -> some View {
        HStack {
            if let existing {
                if existing.isCustomized && model.catalogCredit(for: existing, in: card) != nil {
                    Button("恢复目录默认") {
                        model.restoreCatalogDefaults(creditID: existing.id, cardID: card.id)
                        dismiss()
                    }
                    .help("放弃修改，恢复为福利目录中的定义；使用记录会保留。")
                }
                if model.canDelete(existing) {
                    Button("删除福利…", role: .destructive) { confirmDelete = true }
                }
            }
            Spacer()
            Button("取消", role: .cancel) { dismiss() }
                .keyboardShortcut(.cancelAction)
            Button(existing == nil ? "添加" : "保存") { save(card: card, existing: existing) }
                .keyboardShortcut(.defaultAction)
                .disabled(!canSave)
        }
        .padding(16)
    }

    private func deleteMessage(_ existing: Credit?) -> String {
        let count = existing?.usages.count ?? 0
        if count > 0 {
            return "这项福利的 \(count) 条使用记录也会一起删除。可通过“编辑 › 撤销”恢复。"
        }
        return "可通过“编辑 › 撤销”恢复。"
    }

    // MARK: - Validation

    private var isComplete: Bool {
        guard !trimmed(draft.name).isEmpty,
              let amount = Amount.parse(trimmed(draft.amountText)) else { return false }
        return amount.isPositive
    }

    /// Empty required fields only produce a message when editing; a new form just keeps 添加 disabled.
    private func notices(card: UserCard, existing: Credit?) -> [Notice] {
        var result: [Notice] = []
        let isNew = existing == nil
        let isCount = draft.unit == .count

        if !isNew && trimmed(draft.name).isEmpty {
            result.append(Notice(kind: .error, text: "请填写福利名称"))
        }

        let amountText = trimmed(draft.amountText)
        if amountText.isEmpty {
            if !isNew {
                result.append(Notice(kind: .error, text: isCount ? "请填写数量" : "请填写面值"))
            }
        } else if let amount = Amount.parse(amountText) {
            if !amount.isPositive {
                result.append(Notice(kind: .error, text: isCount ? "数量必须大于 0" : "金额必须大于 0"))
            }
        } else {
            result.append(Notice(
                kind: .error,
                text: isCount ? "无法识别的数量，请输入数字，例如 1" : "无法识别的金额，请输入数字，例如 12.50"
            ))
        }

        if draft.period == .monthly {
            let badMonths = (0..<12).filter { index in
                let text = trimmed(draft.monthTexts[index])
                return !text.isEmpty && Amount.parse(text) == nil
            }
            if !badMonths.isEmpty {
                let names = badMonths.map { "\($0 + 1)月" }.joined(separator: "、")
                result.append(Notice(kind: .error, text: "以下月份的金额无法识别：\(names)"))
            }
        }

        if draft.hasValidFrom && draft.hasValidUntil
            && model.engine.startOfDay(draft.validUntil) < model.engine.startOfDay(draft.validFrom) {
            result.append(Notice(kind: .error, text: "结束日期不能早于开始日期"))
        }

        if draft.period == .cardmemberYear && card.openDate == nil {
            result.append(Notice(
                kind: .warning,
                text: "这张卡还没有填写开卡日期，「每会员年」福利会暂按自然年重置，可在「编辑卡片」中填写。"
            ))
        }

        if let existing, let original {
            if existing.isFromCatalog && !existing.isCustomized && draft != original {
                result.append(Notice(kind: .info, text: "保存后这项福利会标记为「已自定义」，之后福利目录更新不会覆盖你的修改。"))
            }
            let periodChanged = draft.period != original.period
                || (draft.period == .multiYear && draft.years != original.years)
            if periodChanged && !existing.usages.isEmpty {
                result.append(Notice(
                    kind: .info,
                    text: "更改周期后，已有的 \(existing.usages.count) 条使用记录会按新周期重新计算。"
                ))
            }
        }
        if let existing, existing.removedFromCatalog {
            result.append(Notice(kind: .info, text: "福利目录中已没有这项福利，如不再需要可以删除。"))
        }
        return result
    }

    // MARK: - Load & save

    private func load(existing: Credit?) {
        guard !loaded else { return }
        loaded = true
        if let existing {
            let loadedDraft = CreditDraft(credit: existing, fallbackDate: model.now)
            draft = loadedDraft
            original = loadedDraft
            isEnrolled = existing.isEnrolled
            isHidden = existing.isHidden
            userNote = existing.userNote
            showMonths = !existing.monthOverrides.isEmpty
        } else {
            var fresh = CreditDraft()
            fresh.validFrom = model.now
            fresh.validUntil = model.now
            draft = fresh
            original = nil
        }
    }

    private func save(card: UserCard, existing: Credit?) {
        guard let amount = Amount.parse(trimmed(draft.amountText)), amount.isPositive else { return }
        var credit = existing ?? Credit(name: trimmed(draft.name), amount: amount)
        // Only rewrite the definition when the form changed, so an untouched catalog credit stays un-customized.
        if original == nil || draft != original {
            credit.name = trimmed(draft.name)
            credit.category = draft.category
            credit.period = draft.period
            credit.periodYears = draft.period == .multiYear ? draft.years : nil
            credit.unit = draft.unit
            let label = trimmed(draft.unitLabel)
            credit.unitLabel = draft.unit == .count && !label.isEmpty ? label : nil
            credit.amount = amount
            credit.monthOverrides = draft.period == .monthly ? parsedMonthOverrides() : [:]
            credit.merchants = splitMerchants(draft.merchantsText)
            credit.enrollmentRequired = draft.enrollmentRequired
            credit.conditional = draft.conditional
            credit.notes = trimmed(draft.notes)
            credit.validFrom = draft.hasValidFrom ? model.engine.startOfDay(draft.validFrom) : nil
            credit.validUntil = draft.hasValidUntil ? model.engine.startOfDay(draft.validUntil) : nil
        }
        credit.isEnrolled = isEnrolled
        credit.isHidden = isHidden
        credit.userNote = trimmed(userNote)
        if credit != existing {
            model.upsertCredit(credit, cardID: card.id)
        }
        dismiss()
    }

    private func parsedMonthOverrides() -> [Int: Amount] {
        var result: [Int: Amount] = [:]
        for (index, text) in draft.monthTexts.enumerated() {
            let value = trimmed(text)
            if !value.isEmpty, let amount = Amount.parse(value) {
                result[index + 1] = amount
            }
        }
        return result
    }
}

private struct CreditDraft: Equatable {
    var name = ""
    var category: CreditCategory = .other
    var period: CreditPeriod = .annual
    var years = 4
    var unit: CreditUnit = .usd
    var unitLabel = ""
    var amountText = ""
    var monthTexts = Array(repeating: "", count: 12)
    var merchantsText = ""
    var enrollmentRequired = false
    var conditional = false
    var notes = ""
    var hasValidFrom = false
    var validFrom = Date()
    var hasValidUntil = false
    var validUntil = Date()

    init() {}

    init(credit: Credit, fallbackDate: Date) {
        name = credit.name
        category = credit.category
        period = credit.period
        years = min(max(credit.periodYears ?? 4, 2), 10)
        unit = credit.unit
        unitLabel = credit.unitLabel ?? ""
        amountText = credit.amount.plainNumberString
        monthTexts = (1...12).map { credit.monthOverrides[$0]?.plainNumberString ?? "" }
        merchantsText = credit.merchants.joined(separator: ", ")
        enrollmentRequired = credit.enrollmentRequired
        conditional = credit.conditional
        notes = credit.notes
        hasValidFrom = credit.validFrom != nil
        validFrom = credit.validFrom ?? fallbackDate
        hasValidUntil = credit.validUntil != nil
        validUntil = credit.validUntil ?? fallbackDate
    }
}

private func splitMerchants(_ text: String) -> [String] {
    text.split(whereSeparator: { ",，、;；\n".contains($0) })
        .map { trimmed(String($0)) }
        .filter { !$0.isEmpty }
}

private struct NoticeList: View {
    let notices: [Notice]

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(notices, id: \.self) { notice in
                Label(notice.text, systemImage: notice.kind.symbol)
                    .foregroundStyle(notice.kind.color)
            }
        }
        .font(.callout)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.top, 12)
    }
}

private func trimmed(_ text: String) -> String {
    text.trimmingCharacters(in: .whitespacesAndNewlines)
}

private struct Notice: Hashable {
    enum Kind: Hashable {
        case error, warning, info

        var symbol: String {
            switch self {
            case .error: "xmark.octagon.fill"
            case .warning: "exclamationmark.triangle.fill"
            case .info: "info.circle"
            }
        }

        var color: Color {
            switch self {
            case .error: .red
            case .warning: .orange
            case .info: .secondary
            }
        }
    }

    let kind: Kind
    let text: String
}
