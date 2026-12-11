import AppKit
import CouponBookCore
import SwiftUI

/// Compact menu-bar panel: what's available now and what expires soon.
struct MenuBarView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        let items = model.items
        let summary = Dashboard.summary(items)
        let top = Array(items.filter(\.status.isActionable).prefix(8))
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "creditcard.fill")
                    .font(.title2)
                    .foregroundStyle(Theme.gold)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: "Coupon Book")
                        .font(.headline)
                    Text(verbatim: "本期可用 \(summary.availableTotal.usdString) · 7 天内到期 \(summary.expiringTotal.usdString)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Divider()
            if top.isEmpty {
                Text(model.activeCards.isEmpty ? "还没有卡片" : "本期福利都已用完")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            } else {
                VStack(spacing: 8) {
                    ForEach(top) { MenuBarCreditRow(item: $0) }
                }
                let more = items.filter(\.status.isActionable).count - top.count
                if more > 0 {
                    Text(verbatim: "还有 \(more) 项可用福利…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Divider()
            HStack {
                Button("打开 Coupon Book") { openMainWindow(.dashboard) }
                    .buttonStyle(.walletProminent)
                Spacer()
                SettingsLink {
                    Image(systemName: "gearshape")
                }
                .buttonStyle(.wallet)
                .help("设置")
                Button("退出") { NSApp.terminate(nil) }
                    .buttonStyle(.wallet)
            }
            .controlSize(.small)
        }
        .padding(12)
        .frame(width: 360)
    }

    private func openMainWindow(_ selection: SidebarItem) {
        openWindow(id: AppModel.mainWindowID)
        model.selection = selection
        NSApp.activate()
    }
}

private struct MenuBarCreditRow: View {
    @Environment(AppModel.self) private var model
    let item: CreditItem

    var body: some View {
        HStack(spacing: 8) {
            CardThumb(source: model.artSource(cardID: item.cardID), hex: item.cardColorHex, width: 20)
            VStack(alignment: .leading, spacing: 1) {
                Text(item.credit.name)
                    .lineLimit(1)
                Text(item.cardName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 1) {
                Text(item.credit.format(item.status.remaining))
                    .monospacedDigit()
                if let daysLeft = item.status.daysLeft {
                    DeadlineBadge(daysLeft: daysLeft)
                }
            }
            Button("用完") { model.markRemainingUsed(creditID: item.credit.id, cardID: item.cardID) }
                .buttonStyle(.wallet)
                .controlSize(.small)
                .help("把本期剩余的 \(item.credit.format(item.status.remaining)) 记为已使用")
        }
    }
}
