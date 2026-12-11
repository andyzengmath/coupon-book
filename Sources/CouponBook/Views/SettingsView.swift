import CouponBookCore
import SwiftUI

/// The app's Settings window (⌘,).
struct SettingsView: View {
    var body: some View {
        TabView {
            GeneralSettingsTab()
                .tabItem { Label("通用", systemImage: "gearshape") }
            ReminderSettingsTab()
                .tabItem { Label("提醒", systemImage: "bell") }
            DataSettingsTab()
                .tabItem { Label("数据", systemImage: "externaldrive") }
        }
        .frame(width: 580, height: 520)
    }
}

private struct GeneralSettingsTab: View {
    @Environment(AppModel.self) private var model

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        guard let version = info?["CFBundleShortVersionString"] as? String else { return "开发版（swift run）" }
        if let build = info?["CFBundleVersion"] as? String { return "\(version)（\(build)）" }
        return version
    }

    var body: some View {
        @Bindable var model = model
        Form {
            Section {
                Toggle("在菜单栏显示", isOn: $model.showMenuBarExtra)
            } footer: {
                Text("菜单栏会显示本期可用和 7 天内到期的金额，并列出最快到期的福利，可一键标记用完。")
                    .settingsFootnote()
            }

            Section("关于") {
                LabeledContent("Coupon Book", value: appVersion)
                LabeledContent("福利目录") {
                    Text(verbatim: "\(model.catalog.cards.count) 张卡 · 更新于 \(model.catalog.updated)")
                }
                LabeledContent("卡片") {
                    Text(verbatim: "使用中 \(model.activeCards.count) 张 · 已归档 \(model.archivedCards.count) 张")
                }
                Text("福利信息整理自北美信用卡指南和各发卡行官网，可能随时变化；以发卡行条款为准。")
                    .settingsFootnote()
            }
        }
        .formStyle(.grouped)
    }
}

private struct ReminderSettingsTab: View {
    @Environment(AppModel.self) private var model

    private static let notificationSettingsURL = URL(
        string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension"
    )

    var body: some View {
        @Bindable var model = model
        Form {
            Section {
                Toggle("启用到期提醒", isOn: $model.remindersEnabled)
                Group {
                    Stepper(value: $model.reminderDaysBefore, in: 1...30) {
                        Text(verbatim: "剩 \(model.reminderDaysBefore) 天时提醒")
                    }
                    Toggle("最后一天早上再提醒一次", isOn: $model.remindOnLastDay)
                    Picker("提醒时间", selection: $model.reminderHour) {
                        ForEach(0..<24, id: \.self) { hour in
                            Text(verbatim: Self.hourText(hour)).tag(hour)
                        }
                    }
                }
                .disabled(!model.remindersEnabled)
            } footer: {
                Text("天数含最后一天：设为 3 时，12 月 31 日到期的福利会在 12 月 29 日提醒。只提醒还有余额的福利；同一天的提醒会合并成一条通知。")
                    .settingsFootnote()
            }

            Section("通知权限") {
                LabeledContent("状态") {
                    Text(model.notificationStatus.displayText)
                        .foregroundStyle(model.notificationStatus == .authorized ? Color.secondary : Color.orange)
                }
                if model.notificationStatus != .unavailable {
                    Button("打开系统通知设置…") {
                        model.open(Self.notificationSettingsURL)
                    }
                }
            }

            Section("即将发送的提醒") {
                previewRows
            }
        }
        .formStyle(.grouped)
        .onAppear { model.refreshNow() }
    }

    @ViewBuilder
    private var previewRows: some View {
        if !model.remindersEnabled {
            Text("提醒已关闭。")
                .foregroundStyle(.secondary)
        } else {
            let reminders = model.reminderPreview()
            if reminders.isEmpty {
                Text("未来 100 天内没有需要提醒的福利。")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(reminders) { reminder in
                    reminderRow(reminder)
                }
            }
        }
    }

    private func reminderRow(_ reminder: PlannedReminder) -> some View {
        let calendar = model.calendar
        let hour = calendar.component(.hour, from: reminder.fireDate)
        return VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(reminder.title)
                    .fontWeight(.medium)
                Spacer()
                Text(verbatim: "\(DayString.full(reminder.fireDate, calendar: calendar)) \(Self.hourText(hour))")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            ForEach(Array(reminder.entries.enumerated()), id: \.offset) { _, entry in
                Text(verbatim: "\(entry.cardName) · \(entry.creditName) · 剩 \(entry.remainingText) · 最后一天 \(model.engine.dotted(entry.lastDay))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
        }
        .padding(.vertical, 2)
    }

    private static func hourText(_ hour: Int) -> String {
        "\(hour < 10 ? "0" : "")\(hour):00"
    }
}

private struct DataSettingsTab: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Form {
            Section {
                LabeledContent("数据文件") {
                    Text(model.store.dataURL.path)
                        .font(.system(.caption, design: .monospaced))
                        .textSelection(.enabled)
                        .lineLimit(2)
                        .truncationMode(.middle)
                        .multilineTextAlignment(.trailing)
                }
                HStack {
                    Spacer()
                    Button("在访达中显示") { model.reveal(model.store.dataURL) }
                }
                if model.isReadOnly {
                    Label("本次以只读模式运行，修改不会被保存。请检查数据文件后重新打开 App。", systemImage: "lock.fill")
                        .foregroundStyle(.orange)
                }
            } header: {
                Text("存储")
            } footer: {
                Text("所有数据只保存在这台 Mac 上。每次保存时上一版会保留为 data.json.bak；文件损坏时会自动从备份恢复。")
                    .settingsFootnote()
            }

            Section {
                HStack {
                    Button("导出…") { model.exportData() }
                    Button("导入…") { model.importData() }
                        .disabled(model.isReadOnly)
                    Spacer()
                }
            } header: {
                Text("备份与迁移")
            } footer: {
                Text("导出为一个 JSON 文件。导入会替换当前全部数据，可用“编辑 › 撤销”恢复。")
                    .settingsFootnote()
            }

            Section {
                HStack {
                    Button("重新下载卡面") { model.art.clearDownloads() }
                    Spacer()
                    Button("在访达中显示") { model.reveal(model.art.directory) }
                }
            } header: {
                Text("卡面图片")
            } footer: {
                Text("官方卡面在第一次显示时从发卡行网站下载，之后保存在数据文件夹的 CardArt 里，离线也能显示。导入的自定义卡面也放在这里。")
                    .settingsFootnote()
            }

            Section {
                LabeledContent("版本") { Text(verbatim: String(model.catalog.version)) }
                LabeledContent("更新日期") { Text(verbatim: model.catalog.updated) }
                LabeledContent("内容") {
                    Text(verbatim: "\(model.catalog.cards.count) 张卡 · \(model.catalog.cards.reduce(0) { $0 + $1.credits.count }) 项福利")
                }
                LabeledContent("来源") {
                    if let url = model.catalogSourceURL {
                        Link(model.catalog.source, destination: url)
                    } else {
                        Text(model.catalog.source)
                    }
                }
                if model.catalogIsOverride {
                    Label("正在使用数据文件夹里的 catalog.json，而不是 App 内置的目录。", systemImage: "doc.badge.gearshape")
                        .foregroundStyle(.orange)
                    HStack {
                        Spacer()
                        Button("显示 catalog.json") { model.reveal(model.store.catalogOverrideURL) }
                    }
                }
            } header: {
                Text("福利目录")
            } footer: {
                Text("把格式相同的 catalog.json 放进数据文件夹即可覆盖内置目录（重新打开 App 后生效）。目录更新时，你记录的使用情况、备注和自定义修改都会保留。")
                    .settingsFootnote()
            }
        }
        .formStyle(.grouped)
    }
}

private extension View {
    func settingsFootnote() -> some View {
        font(.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
