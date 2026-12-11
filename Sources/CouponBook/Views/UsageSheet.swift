import CouponBookCore
import SwiftUI

/// Records a new usage of a credit, or edits / deletes an existing one.
struct UsageSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    let cardID: UUID
    let creditID: UUID
    let usageID: UUID?
    let suggestedDate: Date?

    @LocalState private var date = Date()
    @LocalState private var amountText = ""
    /// The amount last filled in automatically; while the field still holds it, changing the date refreshes it.
    @LocalState private var autoAmountText = ""
    @LocalState private var note = ""
    @LocalState private var loaded = false
    @FocusState private var amountFocused: Bool

    var body: some View {
        if let card = model.card(cardID), let credit = card.credit(id: creditID) {
            content(card: card, credit: credit)
                .frame(width: 460)
        } else {
            VStack(spacing: 12) {
                ContentUnavailableView("找不到这项福利", systemImage: "questionmark.circle", description: Text("卡片或福利可能已被删除。"))
                Button("关闭") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(20)
            .frame(width: 360, height: 240)
        }
    }

    private var isEditing: Bool { usageID != nil }

    private var parsedAmount: Amount? { Amount.parse(amountText) }

    private var canSave: Bool { parsedAmount?.isPositive == true }

    private func content(card: UserCard, credit: Credit) -> some View {
        let status = periodStatus(card: card, credit: credit, on: date)
        return VStack(spacing: 0) {
            header(card: card, credit: credit)
            Form {
                Section {
                    LabeledContent("所属周期", value: periodText(credit: credit, status: status))
                    if status.interval != nil {
                        LabeledContent("本期剩余", value: "\(credit.format(status.remaining)) / \(credit.format(status.periodAmount))")
                    }
                }
                Section {
                    LabeledContent("日期") {
                        HStack(spacing: 8) {
                            DatePicker("日期", selection: $date, displayedComponents: .date)
                                .labelsHidden()
                            Button("今天") { date = model.now }
                                .controlSize(.small)
                                .disabled(model.engine.daysBetween(date, model.now) == 0)
                        }
                    }
                    LabeledContent(amountLabel(credit)) {
                        HStack(spacing: 8) {
                            TextField(amountLabel(credit), text: $amountText, prompt: Text(credit.unit == .usd ? "0.00" : "1"))
                                .labelsHidden()
                                .textFieldStyle(.roundedBorder)
                                .multilineTextAlignment(.trailing)
                                .monospacedDigit()
                                .frame(width: 110)
                                .focused($amountFocused)
                            if status.remaining.isPositive {
                                Button("全部剩余") { amountText = status.remaining.plainNumberString }
                                    .controlSize(.small)
                                    .help("填入本期剩余的 \(credit.format(status.remaining))")
                            }
                        }
                    }
                    TextField("备注", text: $note, prompt: Text("可选，例如商家、订单号"))
                }
                let notices = notices(credit: credit, status: status)
                if !notices.isEmpty {
                    Section {
                        ForEach(notices, id: \.self) { notice in
                            Label(notice.text, systemImage: notice.kind.symbol)
                                .foregroundStyle(notice.kind.color)
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .scrollDisabled(true)
            .fixedSize(horizontal: false, vertical: true)
            Divider()
            buttons(credit: credit)
        }
        .onAppear { load(card: card, credit: credit) }
        .onChange(of: date) { _, newDate in
            guard !isEditing, amountText == autoAmountText else { return }
            let auto = defaultAmountText(card: card, credit: credit, on: newDate)
            amountText = auto
            autoAmountText = auto
        }
    }

    private func header(card: UserCard, credit: Credit) -> some View {
        HStack(alignment: .top, spacing: 12) {
            CategoryIcon(category: credit.category, size: 36)
            VStack(alignment: .leading, spacing: 3) {
                Text(isEditing ? "编辑使用记录" : "记录使用")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(credit.name)
                    .font(.title3.weight(.semibold))
                    .lineLimit(2)
                Text("\(card.displayNameWithLast4) · \(credit.scheduleDescription)")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
    }

    private func buttons(credit: Credit) -> some View {
        HStack {
            if let usageID {
                Button("删除记录", role: .destructive) {
                    model.deleteUsage(usageID, creditID: creditID, cardID: cardID)
                    dismiss()
                }
            }
            Spacer()
            Button("取消", role: .cancel) { dismiss() }
                .keyboardShortcut(.cancelAction)
            Button("保存") { save() }
                .keyboardShortcut(.defaultAction)
                .disabled(!canSave)
        }
        .padding(16)
    }

    // MARK: Logic

    private func load(card: UserCard, credit: Credit) {
        guard !loaded else { return }
        loaded = true
        if let usageID, let usage = credit.usages.first(where: { $0.id == usageID }) {
            date = usage.date
            amountText = usage.amount.plainNumberString
            note = usage.note
        } else {
            date = suggestedDate ?? model.now
            let auto = defaultAmountText(card: card, credit: credit, on: date)
            amountText = auto
            autoAmountText = auto
        }
        amountFocused = true
    }

    /// Status of the period containing `date`, ignoring the usage being edited.
    private func periodStatus(card: UserCard, credit: Credit, on date: Date) -> CreditStatus {
        var others = credit
        if let usageID {
            others.usages.removeAll { $0.id == usageID }
        }
        return model.engine.status(of: others, openDate: card.openDate, now: date)
    }

    private func defaultAmountText(card: UserCard, credit: Credit, on date: Date) -> String {
        if credit.unit == .count { return "1" }
        let remaining = periodStatus(card: card, credit: credit, on: date).remaining
        return remaining.isPositive ? remaining.plainNumberString : ""
    }

    private func amountLabel(_ credit: Credit) -> String {
        credit.unit == .usd ? "金额（美元）" : "数量（\(credit.unitLabel ?? "次")）"
    }

    private func periodText(credit: Credit, status: CreditStatus) -> String {
        let engine = model.engine
        guard let interval = status.interval else {
            return engine.periodLabel(for: credit, status: status, now: date)
        }
        return "\(engine.dotted(interval.start)) – \(engine.dotted(engine.lastDay(beforeExclusiveEnd: interval.end)))"
    }

    private func notices(credit: Credit, status: CreditStatus) -> [Notice] {
        let engine = model.engine
        var result: [Notice] = []
        let trimmed = amountText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            if let amount = parsedAmount {
                if !amount.isPositive {
                    result.append(Notice(kind: .error, text: "金额必须大于 0"))
                } else if status.interval != nil, amount > status.remaining {
                    result.append(Notice(kind: .warning, text: "超过本期剩余的 \(credit.format(status.remaining))，仍可保存"))
                }
            } else {
                result.append(Notice(kind: .error, text: "无法识别的金额，请输入数字，例如 12.50"))
            }
        }
        let outsideStart = engine.validityStart(of: credit).map { date < $0 } ?? false
        let outsideEnd = engine.validityEnd(of: credit).map { date >= $0 } ?? false
        if outsideStart || outsideEnd {
            let from = credit.validFrom.map { engine.dotted($0) } ?? "…"
            let until = credit.validUntil.map { engine.dotted($0) } ?? "…"
            result.append(Notice(kind: .warning, text: "所选日期不在有效期内（\(from) – \(until)）"))
        }
        if engine.daysBetween(model.now, date) > 0 {
            result.append(Notice(kind: .warning, text: "所选日期晚于今天"))
        }
        if credit.needsEnrollment {
            result.append(Notice(kind: .info, text: "这项福利需要先在发卡行网站或 App 中注册（enroll）"))
        }
        return result
    }

    private func save() {
        guard let amount = parsedAmount, amount.isPositive else { return }
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        model.saveUsage(Usage(id: usageID ?? UUID(), date: date, amount: amount, note: trimmedNote), creditID: creditID, cardID: cardID)
        dismiss()
    }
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
