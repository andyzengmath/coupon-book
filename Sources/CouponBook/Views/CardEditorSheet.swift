import AppKit
import CouponBookCore
import SwiftUI
import UniformTypeIdentifiers

/// Edits a card's own details. Credits are edited one at a time in `CreditEditorSheet`.
struct CardEditorSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    let cardID: UUID

    @LocalState private var name = ""
    @LocalState private var issuer = ""
    @LocalState private var nickname = ""
    @LocalState private var last4 = ""
    @LocalState private var feeText = ""
    @LocalState private var color = Color(hex: HexColor.defaultCard)
    @LocalState private var hasOpenDate = false
    @LocalState private var openDate = Date()
    @LocalState private var notes = ""
    @LocalState private var face: FaceChoice = .color
    @LocalState private var customFileName: String? = nil
    @LocalState private var importError: String? = nil
    @LocalState private var loaded = false

    private enum FaceChoice: Hashable {
        case art(String)
        case custom
        case color
    }

    var body: some View {
        if let card = model.card(cardID) {
            content(card: card)
                .frame(width: 480, height: 660)
        } else if loaded {
            Color.clear.frame(width: 480, height: 660)
        } else {
            VStack(spacing: 12) {
                ContentUnavailableView("找不到这张卡片", systemImage: "questionmark.circle", description: Text("卡片可能已被删除。"))
                Button("关闭") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(20)
            .frame(width: 360, height: 240)
        }
    }

    private func content(card: UserCard) -> some View {
        let notices = notices(card: card)
        return VStack(spacing: 0) {
            header(card: card)
            Form {
                Section("卡片") {
                    if card.catalogID == nil {
                        TextField("名称", text: $name, prompt: Text("必填，例如 Citi Strata Elite"))
                        TextField("发卡行", text: $issuer, prompt: Text("例如 Citi"))
                    } else {
                        LabeledContent("名称", value: card.name)
                        LabeledContent("发卡行", value: card.issuer)
                    }
                    TextField("昵称", text: $nickname, prompt: Text("可选，例如 主卡 / 副卡"))
                    TextField("卡号后四位", text: $last4, prompt: Text("可选，Amex 可填后五位"))
                    LabeledContent("年费") {
                        HStack(spacing: 6) {
                            Text("$").foregroundStyle(.secondary)
                            TextField("年费", text: $feeText, prompt: Text("0"))
                                .labelsHidden()
                                .textFieldStyle(.roundedBorder)
                                .multilineTextAlignment(.trailing)
                                .monospacedDigit()
                                .frame(width: 110)
                        }
                    }
                }
                faceSection(card: card)
                Section {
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
                } header: {
                    Text("开卡日期")
                } footer: {
                    Text("「每会员年」的福利按开卡周年重置。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Section("备注") {
                    TextField("备注", text: $notes, prompt: Text("可选"), axis: .vertical)
                        .lineLimit(2...5)
                        .labelsHidden()
                }
            }
            .formStyle(.grouped)
            Divider()
            if !notices.isEmpty {
                NoticeList(notices: notices)
            }
            buttons(card: card, canSave: !notices.contains { $0.kind == .error })
        }
        .onAppear { load(card) }
    }

    private func faceSection(card: UserCard) -> some View {
        let arts = catalogArts(card)
        return Section {
            HStack {
                Spacer()
                CardArtFace(
                    source: chosenSource(arts: arts), name: trimmed(name).isEmpty ? card.name : trimmed(name), issuer: trimmed(issuer),
                    last4: trimmed(last4), hex: color.hexString, width: 240
                )
                Spacer()
            }
            .padding(.vertical, 4)
            Picker("卡面", selection: $face) {
                ForEach(arts) { art in
                    Text(art.name).tag(FaceChoice.art(art.id))
                }
                if customFileName != nil {
                    Text("自定义图片").tag(FaceChoice.custom)
                }
                Text("纯色").tag(FaceChoice.color)
            }
            ColorPicker("卡面颜色", selection: $color, supportsOpacity: false)
            HStack {
                Spacer()
                Button("导入图片…", action: importImage)
            }
        } header: {
            Text("卡面")
        } footer: {
            Text(arts.isEmpty
                ? "福利目录里没有这张卡的卡面图片，可以导入自己的图片（例如官网卡面或照片）。"
                : "卡面图片来自发卡行官网，首次显示时下载并缓存；没有网络时显示纯色卡面。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func header(card: UserCard) -> some View {
        HStack(alignment: .top, spacing: 12) {
            CardThumb(source: chosenSource(arts: catalogArts(card)), hex: color.hexString, width: 44)
            VStack(alignment: .leading, spacing: 3) {
                Text("编辑卡片")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(card.displayNameWithLast4)
                    .font(.title3.weight(.semibold))
                    .lineLimit(2)
                Text(subtitle(card))
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }

    private func buttons(card: UserCard, canSave: Bool) -> some View {
        HStack {
            Spacer()
            Button("取消", role: .cancel) { dismiss() }
                .keyboardShortcut(.cancelAction)
            Button("保存") { save(card) }
                .keyboardShortcut(.defaultAction)
                .disabled(!canSave)
        }
        .padding(16)
    }

    private func subtitle(_ card: UserCard) -> String {
        let source = card.catalogID == nil ? "自定义卡片" : "来自福利目录"
        return card.issuer.isEmpty ? source : "\(card.issuer) · \(source)"
    }

    private var parsedFee: Amount? {
        let text = trimmed(feeText)
        return text.isEmpty ? .zero : Amount.parse(text)
    }

    private func notices(card: UserCard) -> [Notice] {
        var result: [Notice] = []
        if card.catalogID == nil, trimmed(name).isEmpty {
            result.append(Notice(kind: .error, text: "请填写卡片名称"))
        }
        if !isValidLast4(last4) {
            result.append(Notice(kind: .error, text: "卡号后四位只能是 4–5 位数字"))
        }
        if let fee = parsedFee {
            if let catalogFee = card.catalogAnnualFee, catalogFee != fee {
                result.append(Notice(kind: .info, text: "福利目录中的年费是 \(catalogFee.usdString)"))
            }
        } else {
            result.append(Notice(kind: .error, text: "无法识别的年费，请输入数字，例如 695"))
        }
        let hasMemberYearCredit = card.visibleCredits.contains { $0.period == .cardmemberYear }
        if hasMemberYearCredit, !hasOpenDate {
            result.append(Notice(kind: .warning, text: "这张卡有按会员年重置的福利；不填开卡日期时会按自然年（1 月 1 日）重置。"))
        }
        if hasOpenDate, model.engine.startOfDay(openDate) > model.engine.startOfDay(model.now) {
            result.append(Notice(kind: .warning, text: "开卡日期晚于今天，请确认是否填错。"))
        }
        if let importError {
            result.append(Notice(kind: .warning, text: "无法导入图片：\(importError)"))
        }
        return result
    }

    private func catalogArts(_ card: UserCard) -> [CatalogCardArt] {
        model.catalogCard(for: card)?.art ?? []
    }

    private func chosenSource(arts: [CatalogCardArt]) -> CardArtSource? {
        switch face {
        case .art(let id): arts.first { $0.id == id }?.source
        case .custom: customFileName.map(CardArtSource.customFile)
        case .color: nil
        }
    }

    private func chosenStyle(card: UserCard, arts: [CatalogCardArt]) -> CardFaceStyle {
        switch face {
        case .art(let id):
            return id == arts.first?.id ? .catalogDefault : .catalogArt(id: id)
        case .custom:
            return customFileName.map { .customImage(fileName: $0) } ?? card.faceStyle
        case .color:
            // Without catalog art the default already shows the color; keeping it picks up art added later.
            if arts.isEmpty, card.faceStyle.customFileName == nil { return card.faceStyle }
            return .color
        }
    }

    private func importImage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.message = "选择一张卡面图片（横版效果最好）"
        panel.prompt = "导入"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            customFileName = try model.art.importCustomImage(from: url)
            face = .custom
            importError = nil
        } catch {
            importError = error.localizedDescription
        }
    }

    private func load(_ card: UserCard) {
        guard !loaded else { return }
        loaded = true
        name = card.name
        issuer = card.issuer
        nickname = card.nickname
        last4 = card.last4
        feeText = card.annualFee.plainNumberString
        color = Color(hex: card.colorHex)
        hasOpenDate = card.openDate != nil
        openDate = card.openDate ?? model.now
        notes = card.notes
        let arts = catalogArts(card)
        let defaultChoice = arts.first.map { FaceChoice.art($0.id) } ?? .color
        switch card.faceStyle {
        case .catalogDefault:
            face = defaultChoice
        case .catalogArt(let id):
            face = arts.contains { $0.id == id } ? .art(id) : defaultChoice
        case .customImage(let fileName):
            customFileName = fileName
            face = .custom
        case .color:
            face = .color
        }
    }

    private func save(_ card: UserCard) {
        guard let fee = parsedFee else { return }
        var updated = card
        if card.catalogID == nil {
            updated.name = trimmed(name)
            updated.issuer = trimmed(issuer)
        }
        updated.nickname = trimmed(nickname)
        updated.last4 = trimmed(last4)
        if trimmed(feeText) != card.annualFee.plainNumberString {
            updated.annualFee = fee
        }
        let hex = color.hexString
        if hex != Color(hex: card.colorHex).hexString {
            updated.colorHex = hex
        }
        updated.openDate = hasOpenDate ? model.engine.startOfDay(openDate) : nil
        updated.notes = trimmed(notes)
        updated.faceStyle = chosenStyle(card: card, arts: catalogArts(card))
        if updated != card {
            model.updateCard(updated)
        }
        dismiss()
    }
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

/// Empty, or the last 4 digits (Amex cards show 5).
private func isValidLast4(_ text: String) -> Bool {
    let value = trimmed(text)
    return value.isEmpty || ((4...5).contains(value.count) && value.allSatisfy { ("0"..."9").contains($0) })
}

private struct Notice: Hashable {
    enum Kind: Hashable {
        case error, warning, info
        var symbol: String { switch self { case .error: "xmark.octagon.fill"; case .warning: "exclamationmark.triangle.fill"; case .info: "info.circle" } }
        var color: Color { switch self { case .error: .red; case .warning: .orange; case .info: .secondary } }
    }
    let kind: Kind
    let text: String
}
