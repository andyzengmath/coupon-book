import CouponBookCore
import SwiftUI

/// All credits across cards, grouped by what they pay for (hotel, airline, dining…).
struct CategoryView: View {
    @Environment(AppModel.self) private var model
    @LocalState private var onlyActionable = true

    var body: some View {
        Group {
            if model.activeCards.isEmpty {
                EmptyCardsView()
            } else {
                content
            }
        }
        .navigationTitle("按类别")
        .toolbar {
            ToolbarItem {
                Toggle("只看可用", isOn: $onlyActionable)
                    .help("只显示本期还有余额的福利")
            }
        }
    }

    private var content: some View {
        let items = model.items.filter { !onlyActionable || $0.status.isActionable }
        let grouped = Dictionary(grouping: items) { $0.credit.category }
        let categories = CreditCategory.allCases.filter { grouped[$0] != nil }
        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if categories.isEmpty {
                    Label("本期所有福利都已用完或尚未开始", systemImage: "checkmark.seal.fill")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)
                }
                ForEach(categories, id: \.self) { category in
                    let list = grouped[category] ?? []
                    SectionBox(title: category.displayName, trailing: "\(list.count) 项 · 剩余 \(list.remainingUSD.usdString)") {
                        DividedRows(items: list) { CreditRow(item: $0) }
                    }
                }
            }
            .padding(20)
        }
    }
}
