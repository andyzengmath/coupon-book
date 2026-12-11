import AppKit
import CouponBookCore
import Foundation
import Observation
import UniformTypeIdentifiers

enum SidebarItem: Hashable {
    case dashboard
    case categories
    case stats
    case card(UUID)
}

enum SheetKind: Identifiable, Hashable {
    case addCard
    case editCard(UUID)
    case editCredit(cardID: UUID, creditID: UUID?)
    case usage(cardID: UUID, creditID: UUID, usageID: UUID?, suggestedDate: Date?)

    var id: Self { self }
}

struct Banner: Identifiable {
    enum Kind { case info, warning, error }

    let id = UUID()
    var kind: Kind
    var text: String
    var revealURL: URL?
    var dismissible = true
}

@MainActor
@Observable
final class AppModel {
    static let mainWindowID = "main"

    private(set) var data: AppData
    private(set) var catalog: Catalog
    private(set) var catalogIsOverride: Bool
    private(set) var now = Date()
    private(set) var isReadOnly: Bool
    var banners: [Banner] = []
    var selection: SidebarItem? = .dashboard
    var activeSheet: SheetKind?
    private(set) var notificationStatus: NotificationAuth = .unavailable

    let engine: PeriodEngine
    let store: DataStore
    let art: CardArtStore

    private let scheduler = NotificationScheduler()
    @ObservationIgnored weak var undoManager: UndoManager?

    init() {
        var banners: [Banner] = []
        let store: DataStore
        if let dir = ProcessInfo.processInfo.environment["COUPONBOOK_DATA_DIR"], !dir.isEmpty {
            let path = (dir as NSString).expandingTildeInPath
            store = DataStore(directory: URL(fileURLWithPath: path, isDirectory: true))
        } else {
            store = DataStore()
        }

        let loaded = CatalogLoader.loadPreferred(overrideURL: store.catalogOverrideURL)
        if let warning = loaded.warning {
            banners.append(Banner(kind: .warning, text: warning, revealURL: store.catalogOverrideURL))
        }
        let catalog = loaded.catalog
        let catalogIsOverride = loaded.warning == nil
            && FileManager.default.fileExists(atPath: store.catalogOverrideURL.path)

        var data = AppData.empty
        var readOnly = false
        var needsSave = false
        var loadedNormally = false
        do {
            let result = try store.load()
            data = result.data
            switch result.outcome {
            case .fresh:
                break
            case .loaded:
                loadedNormally = true
            case .restoredFromBackup(let corruptFile):
                if let corruptFile {
                    banners.append(Banner(
                        kind: .warning,
                        text: "数据文件已损坏，已从备份恢复；损坏的文件已另存，可在访达中查看。",
                        revealURL: corruptFile
                    ))
                    needsSave = true
                } else {
                    readOnly = true
                    banners.append(AppModel.readOnlyBanner("数据文件已损坏（已从备份载入），但无法移走损坏的文件。", url: store.dataURL))
                }
            case .resetAfterCorruption(let corruptFile):
                if let corruptFile {
                    banners.append(Banner(
                        kind: .warning,
                        text: "数据文件已损坏且没有可用备份，已从空白数据开始；损坏的文件已另存。",
                        revealURL: corruptFile
                    ))
                } else {
                    readOnly = true
                    banners.append(AppModel.readOnlyBanner("数据文件已损坏，且无法移走损坏的文件。", url: store.dataURL))
                }
            }
        } catch {
            readOnly = true
            banners.append(AppModel.readOnlyBanner("无法读取数据：\(ErrorText.describe(error))", url: store.dataURL))
        }

        // An empty catalog (e.g. a broken bundle) would flag every catalog credit as removed.
        if !catalog.cards.isEmpty {
            let reports = CatalogSync.sync(cards: &data.cards, with: catalog)
            for card in data.cards {
                guard let report = reports[card.id], !report.isEmpty else { continue }
                banners.append(Banner(kind: .info, text: "目录已更新 · \(card.displayName)：\(report.summary)"))
                needsSave = true
            }
        }

        let art = CardArtStore(directory: store.directory.appendingPathComponent("CardArt", isDirectory: true))
        if loadedNormally && !readOnly {
            art.removeUnusedCustomImages(keeping: Set(data.cards.compactMap(\.faceStyle.customFileName)))
        }

        self.store = store
        self.art = art
        self.engine = PeriodEngine(calendar: .couponBook)
        self.catalog = catalog
        self.catalogIsOverride = catalogIsOverride
        self.data = data
        self.isReadOnly = readOnly
        self.banners = banners
        if needsSave { persist() }
        scheduleReminders()
    }

    static func readOnlyBanner(_ reason: String, url: URL?) -> Banner {
        Banner(
            kind: .error,
            text: "\(reason)为保护原有数据，本次以只读模式运行，所做修改不会被保存。",
            revealURL: url,
            dismissible: false
        )
    }

    // MARK: - Derived state

    var calendar: Calendar { engine.calendar }
    var currentYear: Int { calendar.component(.year, from: now) }
    var activeCards: [UserCard] { data.cards.filter { !$0.isArchived } }
    var archivedCards: [UserCard] { data.cards.filter(\.isArchived) }
    var items: [CreditItem] { Dashboard.items(cards: data.cards, now: now, engine: engine) }
    var settings: AppSettings { data.settings }
    var dataFolderURL: URL { store.dataURL.deletingLastPathComponent() }
    var catalogSourceURL: URL? { Self.makeURL(catalog.sourceURL) }

    var showMenuBarExtra: Bool {
        get { data.settings.showMenuBarExtra }
        set { updateSettings { $0.showMenuBarExtra = newValue } }
    }

    var remindersEnabled: Bool {
        get { data.settings.remindersEnabled }
        set { updateSettings { $0.remindersEnabled = newValue } }
    }

    var reminderDaysBefore: Int {
        get { data.settings.reminderDaysBefore }
        set { updateSettings { $0.reminderDaysBefore = newValue } }
    }

    var remindOnLastDay: Bool {
        get { data.settings.remindOnLastDay }
        set { updateSettings { $0.remindOnLastDay = newValue } }
    }

    var reminderHour: Int {
        get { data.settings.reminderHour }
        set { updateSettings { $0.reminderHour = newValue } }
    }

    func reminderPreview(limit: Int = 8) -> [PlannedReminder] {
        Array(ReminderPlanner.plan(cards: activeCards, settings: data.settings, now: now, engine: engine).prefix(limit))
    }

    // MARK: - Queries

    func card(_ id: UUID) -> UserCard? {
        data.cards.first { $0.id == id }
    }

    func status(of credit: Credit, in card: UserCard) -> CreditStatus {
        engine.status(of: credit, openDate: card.openDate, now: now)
    }

    func catalogCard(for card: UserCard) -> CatalogCard? {
        guard let id = card.catalogID else { return nil }
        return catalog.card(id: id)
    }

    func artSource(for card: UserCard) -> CardArtSource? {
        card.artSource(catalogCard: catalogCard(for: card))
    }

    func artSource(cardID: UUID) -> CardArtSource? {
        card(cardID).flatMap(artSource(for:))
    }

    func catalogCredit(for credit: Credit, in card: UserCard) -> CatalogCredit? {
        guard let creditID = credit.catalogCreditID, let source = catalogCard(for: card) else { return nil }
        return source.credits.first { $0.id == creditID }
    }

    func isCatalogCardAdded(_ catalogCard: CatalogCard) -> Bool {
        data.cards.contains { $0.catalogID == catalogCard.id }
    }

    func guideURL(for card: UserCard) -> URL? {
        Self.makeURL(card.sourceURL) ?? Self.makeURL(catalogCard(for: card)?.sourceURL)
    }

    /// Per card: actionable credits whose current period ends within `days` days.
    func expiringCounts(withinDays days: Int = 7) -> [UUID: Int] {
        var counts: [UUID: Int] = [:]
        for item in items where item.status.isActionable {
            guard let left = item.status.daysLeft, left <= days else { continue }
            counts[item.cardID, default: 0] += 1
        }
        return counts
    }

    static func makeURL(_ string: String?) -> URL? {
        guard let string, !string.isEmpty else { return nil }
        return URL(string: string)
    }

    // MARK: - Mutation plumbing

    func persist() {
        guard !isReadOnly else { return }
        do {
            try store.save(data)
        } catch {
            addBanner(Banner(kind: .error, text: "保存失败：\(ErrorText.describe(error))", revealURL: store.dataURL))
        }
    }

    func apply(_ newData: AppData, actionName: String, undoable: Bool = true) {
        let old = data
        data = newData
        persist()
        scheduleReminders()
        guard undoable, let undoManager else { return }
        undoManager.registerUndo(withTarget: self) { model in
            model.apply(old, actionName: actionName)
        }
        undoManager.setActionName(actionName)
    }

    func mutate(_ actionName: String, undoable: Bool = true, _ change: (inout AppData) -> Void) {
        var copy = data
        change(&copy)
        apply(copy, actionName: actionName, undoable: undoable)
    }

    func mutateCard(_ cardID: UUID, _ actionName: String, _ change: (inout UserCard) -> Void) {
        mutate(actionName) { data in
            guard let index = data.cards.firstIndex(where: { $0.id == cardID }) else { return }
            change(&data.cards[index])
        }
    }

    func mutateCredit(_ cardID: UUID, _ creditID: UUID, _ actionName: String, _ change: (inout Credit) -> Void) {
        mutateCard(cardID, actionName) { card in
            guard let index = card.credits.firstIndex(where: { $0.id == creditID }) else { return }
            change(&card.credits[index])
        }
    }

    // MARK: - Cards

    func addCard(_ card: UserCard) {
        mutate("添加卡片") { $0.cards.append(card) }
        selection = .card(card.id)
    }

    func updateCard(_ card: UserCard) {
        mutate("编辑卡片") { data in
            guard let index = data.cards.firstIndex(where: { $0.id == card.id }) else { return }
            data.cards[index] = card
        }
    }

    func setArchived(_ archived: Bool, cardID: UUID) {
        mutateCard(cardID, archived ? "归档卡片" : "取消归档") { $0.isArchived = archived }
    }

    func deleteCard(_ cardID: UUID) {
        if selection == .card(cardID) { selection = .dashboard }
        mutate("删除卡片") { $0.cards.removeAll { $0.id == cardID } }
    }

    // MARK: - Credits

    func upsertCredit(_ credit: Credit, cardID: UUID) {
        mutateCard(cardID, "编辑福利") { card in
            var credit = credit
            if let index = card.credits.firstIndex(where: { $0.id == credit.id }) {
                if credit.isFromCatalog, Self.definitionChanged(card.credits[index], credit) {
                    credit.isCustomized = true
                }
                card.credits[index] = credit
            } else {
                card.credits.append(credit)
            }
        }
    }

    private static func definitionChanged(_ a: Credit, _ b: Credit) -> Bool {
        let changes: [Bool] = [
            a.name != b.name,
            a.category != b.category,
            a.period != b.period,
            a.periodYears != b.periodYears,
            a.unit != b.unit,
            a.unitLabel != b.unitLabel,
            a.amount != b.amount,
            a.monthOverrides != b.monthOverrides,
            a.merchants != b.merchants,
            a.enrollmentRequired != b.enrollmentRequired,
            a.conditional != b.conditional,
            a.notes != b.notes,
            a.validFrom != b.validFrom,
            a.validUntil != b.validUntil,
        ]
        return changes.contains(true)
    }

    func canDelete(_ credit: Credit) -> Bool {
        !credit.isFromCatalog || credit.removedFromCatalog
    }

    func deleteCredit(_ creditID: UUID, cardID: UUID) {
        mutateCard(cardID, "删除福利") { card in
            card.credits.removeAll { $0.id == creditID && (!$0.isFromCatalog || $0.removedFromCatalog) }
        }
    }

    func setHidden(_ hidden: Bool, creditID: UUID, cardID: UUID) {
        mutateCredit(cardID, creditID, hidden ? "隐藏福利" : "显示福利") { $0.isHidden = hidden }
    }

    func setEnrolled(_ enrolled: Bool, creditID: UUID, cardID: UUID) {
        mutateCredit(cardID, creditID, enrolled ? "标记已登记" : "取消已登记") { $0.isEnrolled = enrolled }
    }

    func restoreCatalogDefaults(creditID: UUID, cardID: UUID) {
        guard let card = self.card(cardID), let credit = card.credit(id: creditID),
              let source = catalogCredit(for: credit, in: card) else { return }
        var restored = CardFactory.makeCredit(from: source, calendar: calendar)
        restored.id = credit.id
        restored.usages = credit.usages
        restored.isEnrolled = credit.isEnrolled
        restored.userNote = credit.userNote
        restored.isHidden = credit.isHidden
        restored.isCustomized = false
        mutateCredit(cardID, creditID, "恢复目录默认") { $0 = restored }
    }

    // MARK: - Usage

    func saveUsage(_ usage: Usage, creditID: UUID, cardID: UUID) {
        let normalized = Usage(
            id: usage.id, date: engine.normalizedUsageDate(usage.date), amount: usage.amount, note: usage.note
        )
        mutateCredit(cardID, creditID, "记录使用") { credit in
            if let index = credit.usages.firstIndex(where: { $0.id == normalized.id }) {
                credit.usages[index] = normalized
            } else {
                credit.usages.append(normalized)
            }
            credit.usages.sort { $0.date < $1.date }
        }
    }

    func deleteUsage(_ usageID: UUID, creditID: UUID, cardID: UUID) {
        mutateCredit(cardID, creditID, "删除使用记录") { $0.usages.removeAll { $0.id == usageID } }
    }

    func markRemainingUsed(creditID: UUID, cardID: UUID) {
        guard let card = self.card(cardID), let credit = card.credit(id: creditID) else { return }
        let current = status(of: credit, in: card)
        guard current.isActionable, current.remaining.isPositive else { return }
        saveUsage(Usage(date: now, amount: current.remaining, note: "标记已用完"), creditID: creditID, cardID: cardID)
    }

    // MARK: - Settings, refresh, reminders

    func updateSettings(_ change: (inout AppSettings) -> Void) {
        var settings = data.settings
        change(&settings)
        guard settings != data.settings else { return }
        mutate("修改设置", undoable: false) { $0.settings = settings }
    }

    func refreshNow() {
        now = Date()
        scheduleReminders()
    }

    func scheduleReminders() {
        let plan = ReminderPlanner.plan(cards: activeCards, settings: data.settings, now: now, engine: engine)
        let enabled = data.settings.remindersEnabled
        let cal = self.calendar
        Task {
            notificationStatus = await scheduler.schedule(plan, calendar: cal, enabled: enabled)
        }
    }

    // MARK: - Import / export / Finder

    func exportData() {
        let panel = NSSavePanel()
        panel.title = "导出数据"
        panel.nameFieldStringValue = "CouponBook-备份-\(DayString.string(from: now, calendar: calendar)).json"
        panel.allowedContentTypes = [.json]
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try store.export(data, to: url)
            addBanner(Banner(kind: .info, text: "已导出到「\(url.lastPathComponent)」", revealURL: url))
        } catch {
            addBanner(Banner(kind: .error, text: "导出失败：\(ErrorText.describe(error))"))
        }
    }

    func importData() {
        guard !isReadOnly else {
            addBanner(Banner(kind: .error, text: "只读模式下无法导入数据。"))
            return
        }
        let panel = NSOpenPanel()
        panel.title = "导入数据"
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            var imported = try store.importData(from: url)
            let alert = NSAlert()
            alert.messageText = "用导入的数据替换当前数据？"
            alert.informativeText = "「\(url.lastPathComponent)」包含 \(imported.cards.count) 张卡片。当前数据会被替换，可以用“编辑 › 撤销”恢复。"
            alert.addButton(withTitle: "替换")
            alert.addButton(withTitle: "取消")
            guard alert.runModal() == .alertFirstButtonReturn else { return }
            if !catalog.cards.isEmpty {
                _ = CatalogSync.sync(cards: &imported.cards, with: catalog)
            }
            apply(imported, actionName: "导入数据")
            selection = .dashboard
            addBanner(Banner(kind: .info, text: "已导入 \(imported.cards.count) 张卡片。"))
        } catch {
            addBanner(Banner(kind: .error, text: "导入失败：\(ErrorText.describe(error))"))
        }
    }

    func reveal(_ url: URL) {
        if FileManager.default.fileExists(atPath: url.path) {
            NSWorkspace.shared.activateFileViewerSelecting([url])
        } else {
            NSWorkspace.shared.open(url.hasDirectoryPath ? url : url.deletingLastPathComponent())
        }
    }

    func open(_ url: URL?) {
        guard let url else { return }
        NSWorkspace.shared.open(url)
    }

    func addBanner(_ banner: Banner) {
        guard !banners.contains(where: { $0.text == banner.text }) else { return }
        banners.append(banner)
    }

    func dismissBanner(_ id: UUID) {
        banners.removeAll { $0.id == id && $0.dismissible }
    }
}
