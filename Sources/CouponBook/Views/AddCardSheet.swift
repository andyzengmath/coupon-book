import SwiftUI
import CouponBookCore

/// Adds a card either from the bundled 北美信用卡指南 catalog (with its coupon book) or as a blank custom card.
struct AddCardSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    @LocalState private var mode: Mode = .catalog
    @LocalState private var search = ""
    @LocalState private var selectedID: String? = nil
    @LocalState private var selectedCreditIDs: Set<String> = []
    @LocalState private var artID: String? = nil
    @LocalState private var last4 = ""
    @LocalState private var nickname = ""
    @LocalState private var hasOpenDate = false
    @LocalState private var openDate = Date()
    @LocalState private var customName = ""
    @LocalState private var customIssuer = ""
    @LocalState private var customFee = ""
    @LocalState private var customColor = Color(hex: HexColor.defaultCard)
    @LocalState private var appeared = false

    private enum Mode: Hashable {
        case catalog, custom
    }

    var body: some View {
        let list = notices
        VStack(spacing: 0) {
            header
            Divider()
            Group {
                switch mode {
                case .catalog: catalogContent
                case .custom: customContent
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            if !list.isEmpty {
                NoticeList(notices: list)
            }
            footer
        }
        .frame(width: 820, height: 600)
        .onAppear(perform: setUp)
        .onChange(of: selectedID) { _, newValue in
            selectionChanged(to: newValue)
        }
    }

    // MARK: Header & footer

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: "creditcard.fill")
                .font(.title2)
                .foregroundStyle(.tint)
                .frame(width: 32)
            VStack(alignment: .leading, spacing: 3) {
                Text("添加卡片")
                    .font(.title3.weight(.semibold))
                Text(headerSubtitle)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 12)
            Picker("添加方式", selection: $mode) {
                Text("从福利目录添加").tag(Mode.catalog)
                Text("自定义卡片").tag(Mode.custom)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }

    private var headerSubtitle: String {
        switch mode {
        case .catalog:
            "从内置的北美信用卡指南目录（\(model.catalog.cards.count) 张卡）选择，自动生成这张卡的 coupon book。"
        case .custom:
            "目录里没有的卡，可以手动添加，再逐项添加福利。"
        }
    }

    private var footer: some View {
        HStack {
            Text(footerText)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Spacer()
            Button("取消", role: .cancel) { dismiss() }
                .keyboardShortcut(.cancelAction)
            Button("添加", action: add)
                .keyboardShortcut(.defaultAction)
                .disabled(!canAdd)
        }
        .padding(16)
    }

    private var footerText: String {
        "福利目录更新于 \(model.catalog.updated) · 来源：北美信用卡指南"
    }

    // MARK: Catalog mode

    private var catalogContent: some View {
        HStack(spacing: 0) {
            catalogList
                .frame(width: 300)
            Divider()
            catalogDetail
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var catalogList: some View {
        let groups = filteredGroups
        return VStack(spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("搜索", text: $search, prompt: Text("搜索卡名、中文名或发卡行"))
                    .textFieldStyle(.roundedBorder)
            }
            .padding(10)
            if groups.isEmpty {
                ContentUnavailableView(
                    "没有匹配的卡片",
                    systemImage: "magnifyingglass",
                    description: Text("换个关键词试试，或切换到「自定义卡片」手动添加。")
                )
                .frame(maxHeight: .infinity)
            } else {
                List(selection: $selectedID) {
                    ForEach(groups, id: \.issuer) { group in
                        Section(group.issuer) {
                            ForEach(group.cards, id: \.id) { card in
                                catalogRow(card)
                                    .tag(card.id)
                            }
                        }
                    }
                }
            }
        }
    }

    private func catalogRow(_ card: CatalogCard) -> some View {
        HStack(spacing: 10) {
            CardThumb(source: card.defaultArt?.source, hex: card.colorHex, width: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(card.displayName)
                    .lineLimit(1)
                if let nameZh = card.nameZh, !nameZh.isEmpty {
                    Text(nameZh)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 2) {
                Text(card.annualFee.isPositive ? card.annualFee.usdString : "无年费")
                    .font(.callout)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                if model.isCatalogCardAdded(card) {
                    Pill(text: "已添加", color: Theme.positive)
                }
            }
        }
        .padding(.vertical, 2)
    }

    @ViewBuilder
    private var catalogDetail: some View {
        if let card = selectedCard {
            catalogForm(card)
        } else {
            ContentUnavailableView(
                "选择一张卡片",
                systemImage: "creditcard",
                description: Text("从左侧列表选择要添加的信用卡。")
            )
        }
    }

    private func catalogForm(_ card: CatalogCard) -> some View {
        Form {
            Section {
                HStack {
                    Spacer()
                    CardArtFace(
                        source: chosenArt(of: card)?.source, name: card.displayName, issuer: card.issuer,
                        last4: trimmed(last4), hex: card.colorHex, width: 280
                    )
                    Spacer()
                }
                .padding(.vertical, 6)
                if let arts = card.art, arts.count > 1 {
                    Picker("卡面", selection: $artID) {
                        ForEach(arts) { art in
                            Text(art.name).tag(Optional(art.id))
                        }
                    }
                }
                LabeledContent("年费", value: card.annualFee.usdString)
                if let nameZh = card.nameZh, !nameZh.isEmpty {
                    LabeledContent("中文名", value: nameZh)
                }
                if let url = AppModel.makeURL(card.sourceURL) {
                    Link(destination: url) {
                        Label("在北美信用卡指南查看", systemImage: "safari")
                    }
                }
            }

            Section {
                if card.credits.isEmpty {
                    Text("目录中这张卡没有可追踪的福利，添加后可以自己添加。")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(card.credits, id: \.id) { item in
                        creditRow(item)
                    }
                }
            } header: {
                HStack {
                    Text(creditsHeader(card))
                    Spacer()
                    if !card.credits.isEmpty {
                        Button("全选") { selectedCreditIDs = Set(card.credits.map(\.id)) }
                        Button("全不选") { selectedCreditIDs = [] }
                    }
                }
                .buttonStyle(.borderless)
                .controlSize(.small)
            } footer: {
                Text("只勾选你想追踪的福利；金额和规则添加后都可以修改。")
            }

            Section {
                last4Field
                TextField("昵称", text: $nickname, prompt: Text("可选，例如 主卡、副卡"))
                openDateRows
            } header: {
                Text("你的卡片")
            } footer: {
                Text("「每会员年」的福利按开卡周年重置。")
            }
        }
        .formStyle(.grouped)
    }

    private func creditsHeader(_ card: CatalogCard) -> String {
        let chosen = card.credits.filter { selectedCreditIDs.contains($0.id) }.count
        return "福利（已选 \(chosen)/\(card.credits.count)）"
    }

    private func creditRow(_ item: CatalogCredit) -> some View {
        let credit = CardFactory.makeCredit(from: item, calendar: model.calendar)
        let isOn = selectedCreditIDs.contains(item.id)
        return Button {
            toggleCredit(item.id)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isOn ? Color.accentColor : Color.secondary)
                CategoryIcon(category: credit.category, size: 24)
                VStack(alignment: .leading, spacing: 2) {
                    Text(credit.name)
                        .foregroundStyle(.primary)
                    Text(credit.scheduleDescription)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                if credit.enrollmentRequired {
                    Pill(text: "需登记", color: Theme.gold)
                }
                if credit.conditional {
                    Pill(text: "有条件")
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: Custom mode

    private var customContent: some View {
        Form {
            Section {
                HStack {
                    Spacer()
                    CardFace(
                        name: trimmed(customName).isEmpty ? "卡片名称" : trimmed(customName),
                        issuer: trimmed(customIssuer),
                        last4: trimmed(last4),
                        hex: customColor.hexString,
                        width: 280
                    )
                    .cardChrome(width: 280)
                    Spacer()
                }
                .padding(.vertical, 6)
            }

            Section {
                TextField("卡片名称", text: $customName, prompt: Text("必填"))
                TextField("发卡行", text: $customIssuer, prompt: Text("可选，例如 Chase"))
                feeRow
                ColorPicker("卡面颜色", selection: $customColor, supportsOpacity: false)
            } header: {
                Text("卡片信息")
            } footer: {
                Text("添加后可在卡片详情中用「添加自定义福利…」添加福利。")
            }

            Section {
                last4Field
                TextField("昵称", text: $nickname, prompt: Text("可选"))
                openDateRows
            } header: {
                Text("你的卡片")
            } footer: {
                Text("「每会员年」的福利按开卡周年重置。")
            }
        }
        .formStyle(.grouped)
    }

    private var feeRow: some View {
        LabeledContent("年费") {
            HStack(spacing: 6) {
                Text("$").foregroundStyle(.secondary)
                TextField("年费", text: $customFee, prompt: Text("0"))
                    .labelsHidden()
                    .textFieldStyle(.roundedBorder)
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .frame(width: 110)
            }
        }
    }

    // MARK: Shared fields

    private var last4Field: some View {
        TextField("卡号后四位", text: $last4, prompt: Text("可选"))
    }

    @ViewBuilder
    private var openDateRows: some View {
        Toggle("记录开卡日期", isOn: $hasOpenDate)
        if hasOpenDate {
            LabeledContent("开卡日期") {
                HStack(spacing: 8) {
                    DatePicker("开卡日期", selection: $openDate, displayedComponents: .date)
                        .labelsHidden()
                    Button("今天") { openDate = model.now }
                        .controlSize(.small)
                }
            }
        }
    }

    // MARK: Derived state

    private var selectedCard: CatalogCard? {
        guard let selectedID else { return nil }
        return model.catalog.card(id: selectedID)
    }

    private func chosenArt(of card: CatalogCard) -> CatalogCardArt? {
        artID.flatMap(card.art(id:)) ?? card.defaultArt
    }

    private var filteredGroups: [IssuerGroup] {
        let query = trimmed(search)
        let cards = model.catalog.cards.filter { query.isEmpty || matches($0, query: query) }
        return model.catalog.issuers.compactMap { issuer in
            let matched = cards.filter { $0.issuer == issuer }
            return matched.isEmpty ? nil : IssuerGroup(issuer: issuer, cards: matched)
        }
    }

    private func matches(_ card: CatalogCard, query: String) -> Bool {
        let fields: [String?] = [card.name, card.shortName, card.nameZh, card.issuer]
        return fields.contains { $0?.localizedCaseInsensitiveContains(query) == true }
    }

    private var parsedFee: Amount? {
        let text = trimmed(customFee)
        return text.isEmpty ? .zero : Amount.parse(text)
    }

    private var notices: [Notice] {
        var errors: [Notice] = []
        var warnings: [Notice] = []
        var infos: [Notice] = []

        switch mode {
        case .catalog:
            guard let card = selectedCard else { return [] }
            let chosen = card.credits.filter { selectedCreditIDs.contains($0.id) }
            if chosen.contains(where: { $0.period == .cardmemberYear }) && !hasOpenDate {
                warnings.append(Notice(kind: .warning, text: "这张卡有按会员年重置的福利；不填开卡日期时会按自然年（1 月 1 日）重置。"))
            }
            if model.isCatalogCardAdded(card) {
                infos.append(Notice(kind: .info, text: "你已经添加过这张卡，可以再添加一张（例如副卡）。"))
            }
            if chosen.count < card.credits.count {
                infos.append(Notice(kind: .info, text: "未勾选的福利会先隐藏，之后可在卡片详情的「已隐藏的福利」中找回。"))
            }
        case .custom:
            if parsedFee == nil {
                errors.append(Notice(kind: .error, text: "无法识别的年费，请输入数字，例如 695"))
            }
        }

        if !isValidLast4(last4) {
            errors.append(Notice(kind: .error, text: "卡号后四位只能是 4–5 位数字"))
        }
        if hasOpenDate && model.engine.startOfDay(openDate) > model.engine.startOfDay(model.now) {
            warnings.append(Notice(kind: .warning, text: "开卡日期晚于今天，请确认是否填错。"))
        }
        return errors + warnings + infos
    }

    private var canAdd: Bool {
        guard !notices.contains(where: { $0.kind == .error }) else { return false }
        switch mode {
        case .catalog: return selectedCard != nil
        case .custom: return !trimmed(customName).isEmpty
        }
    }

    // MARK: Actions

    private func setUp() {
        guard !appeared else { return }
        appeared = true
        openDate = model.now
        if model.catalog.cards.isEmpty {
            mode = .custom
        }
    }

    private func selectionChanged(to id: String?) {
        if let id, let card = model.catalog.card(id: id) {
            selectedCreditIDs = Set(card.credits.map(\.id))
            artID = card.defaultArt?.id
        } else {
            selectedCreditIDs = []
            artID = nil
        }
        last4 = ""
        nickname = ""
    }

    private func toggleCredit(_ id: String) {
        if selectedCreditIDs.contains(id) {
            selectedCreditIDs.remove(id)
        } else {
            selectedCreditIDs.insert(id)
        }
    }

    private func add() {
        guard canAdd else { return }
        let date: Date? = hasOpenDate ? model.engine.startOfDay(openDate) : nil
        switch mode {
        case .catalog:
            guard let catalogCard = selectedCard else { return }
            var card = CardFactory.makeCard(
                from: catalogCard,
                selectedCreditIDs: selectedCreditIDs,
                openDate: date,
                last4: trimmed(last4),
                nickname: trimmed(nickname),
                createdAt: model.now,
                calendar: model.calendar
            )
            if let art = chosenArt(of: catalogCard), art.id != catalogCard.defaultArt?.id {
                card.faceStyle = .catalogArt(id: art.id)
            }
            model.addCard(card)
        case .custom:
            let card = UserCard(
                name: trimmed(customName),
                nickname: trimmed(nickname),
                issuer: trimmed(customIssuer),
                last4: trimmed(last4),
                annualFee: parsedFee ?? .zero,
                colorHex: customColor.hexString,
                openDate: date,
                createdAt: model.now
            )
            model.addCard(card)
        }
        dismiss()
    }
}

private struct IssuerGroup {
    let issuer: String
    let cards: [CatalogCard]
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

private func trimmed(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

private func isValidLast4(_ text: String) -> Bool {
    let value = trimmed(text)
    return value.isEmpty || ((4...5).contains(value.count) && value.allSatisfy { $0.isASCII && $0.isNumber })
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
