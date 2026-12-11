import AppKit
import Combine
import CouponBookCore
import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.undoManager) private var undoManager

    var body: some View {
        @Bindable var model = model
        NavigationSplitView {
            SidebarView()
                .navigationSplitViewColumnWidth(min: 220, ideal: 250, max: 340)
        } detail: {
            detail
                .safeAreaInset(edge: .top, spacing: 0) { BannerStack() }
                .background(Theme.canvas)
                .walletText()
        }
        .sheet(item: $model.activeSheet) { kind in
            SheetHost(kind: kind)
                .environment(model)
                .environment(\.locale, CouponBookApp.locale)
        }
        .onAppear { model.undoManager = undoManager }
        .onChange(of: undoManager) { _, newValue in model.undoManager = newValue }
        .onReceive(
            NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)
        ) { _ in model.refreshNow() }
        .onReceive(
            NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification).receive(on: RunLoop.main)
        ) { _ in model.refreshNow() }
    }

    @ViewBuilder private var detail: some View {
        switch model.selection ?? .dashboard {
        case .dashboard:
            DashboardView()
        case .categories:
            CategoryView()
        case .stats:
            StatsView()
        case .card(let id):
            if model.card(id) != nil {
                CardDetailView(cardID: id).id(id)
            } else {
                ContentUnavailableView("卡片不存在", systemImage: "creditcard", description: Text("这张卡片可能已被删除。"))
            }
        }
    }
}

struct SidebarView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        let counts = model.expiringCounts()
        List(selection: $model.selection) {
            Section {
                Label("概览", systemImage: "square.grid.2x2").tag(SidebarItem.dashboard)
                Label("按类别", systemImage: "square.stack.3d.up").tag(SidebarItem.categories)
                Label("年度统计", systemImage: "chart.bar.xaxis").tag(SidebarItem.stats)
            }
            Section("我的卡片") {
                if model.activeCards.isEmpty {
                    Text("还没有卡片，点下方“添加卡片”开始。")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                ForEach(model.activeCards, id: \.id) { card in
                    SidebarCardRow(card: card, expiring: counts[card.id] ?? 0)
                        .tag(SidebarItem.card(card.id))
                        .contextMenu { cardMenu(card) }
                }
            }
            if !model.archivedCards.isEmpty {
                Section("已归档") {
                    ForEach(model.archivedCards, id: \.id) { card in
                        SidebarCardRow(card: card, expiring: 0)
                            .tag(SidebarItem.card(card.id))
                            .contextMenu { cardMenu(card) }
                    }
                }
            }
        }
        .listStyle(.sidebar)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            HStack {
                Button {
                    model.activeSheet = .addCard
                } label: {
                    Label("添加卡片", systemImage: "plus")
                }
                .buttonStyle(.wallet)
                .controlSize(.small)
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(.bar)
        }
    }

    @ViewBuilder private func cardMenu(_ card: UserCard) -> some View {
        Button("编辑卡片…") { model.activeSheet = .editCard(card.id) }
        Button(card.isArchived ? "取消归档" : "归档") { model.setArchived(!card.isArchived, cardID: card.id) }
        if let url = model.guideURL(for: card) {
            Divider()
            Button("在北美信用卡指南中打开") { model.open(url) }
        }
    }
}

private struct SidebarCardRow: View {
    @Environment(AppModel.self) private var model
    let card: UserCard
    let expiring: Int

    var body: some View {
        HStack(spacing: 8) {
            CardThumb(source: model.artSource(for: card), hex: card.colorHex, width: 30)
            VStack(alignment: .leading, spacing: 1) {
                Text(card.displayName).lineLimit(1)
                if !card.last4.isEmpty {
                    Text("•••• \(card.last4)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .badge(expiring)
        .help(expiring > 0 ? "\(expiring) 项福利 7 天内到期" : card.displayNameWithLast4)
    }
}

struct BannerStack: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if !model.banners.isEmpty {
            VStack(spacing: 6) {
                ForEach(model.banners) { banner in
                    BannerRow(banner: banner)
                }
                if model.banners.filter(\.dismissible).count > 1 {
                    HStack {
                        Spacer()
                        Button("全部关闭") { model.banners.removeAll(where: \.dismissible) }
                            .walletLink()
                            .font(.caption)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(.bar)
        }
    }
}

struct BannerRow: View {
    @Environment(AppModel.self) private var model
    let banner: Banner

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: icon).foregroundStyle(tint)
            Text(banner.text)
                .font(.callout)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let url = banner.revealURL {
                Button("在访达中显示") { model.reveal(url) }
                    .walletLink()
                    .font(.callout)
            }
            if banner.dismissible {
                Button {
                    model.dismissBanner(banner.id)
                } label: {
                    Image(systemName: "xmark.circle.fill")
                }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
                .help("关闭")
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(tint.opacity(0.10), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(tint.opacity(0.25), lineWidth: 1))
    }

    private var icon: String {
        switch banner.kind {
        case .info: "info.circle.fill"
        case .warning: "exclamationmark.triangle.fill"
        case .error: "xmark.octagon.fill"
        }
    }

    private var tint: Color {
        switch banner.kind {
        case .info: Theme.secondaryLabel
        case .warning: Theme.warning
        case .error: Theme.critical
        }
    }
}

struct SheetHost: View {
    let kind: SheetKind

    var body: some View {
        switch kind {
        case .addCard:
            AddCardSheet()
        case .editCard(let id):
            CardEditorSheet(cardID: id)
        case .editCredit(let cardID, let creditID):
            CreditEditorSheet(cardID: cardID, creditID: creditID)
        case .usage(let cardID, let creditID, let usageID, let suggestedDate):
            UsageSheet(cardID: cardID, creditID: creditID, usageID: usageID, suggestedDate: suggestedDate)
        }
    }
}
