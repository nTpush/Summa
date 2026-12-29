import Foundation
import SwiftUI
import UIKit

// MARK: - Shared model between the Stardust (A) and Science (B) modes

enum HistoryAction {
    case editExpression(String)
    case insertResult(String)
}

struct ActivityShareView: UIViewControllerRepresentable {
    let text: String
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [text], applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct HistoryItem: Codable, Identifiable, Hashable {
    let id: UUID
    let expression: String
    let value: String
    let mode: String

    init(expression: String, value: String, mode: String) {
        self.id = UUID()
        self.expression = expression
        self.value = value
        self.mode = mode
    }
}

enum AngleMode: String, Codable, CaseIterable {
    case deg = "DEG"
    case rad = "RAD"
}

enum PrecisionMode: String, Codable, CaseIterable {
    case standard = "15 位"
    case high = "30 位"
}

struct AppSettings: Codable {
    var angleMode: AngleMode = .deg
    var precision: PrecisionMode = .standard
    var haptics: Bool = true
    var showExpression: Bool = true
}

@MainActor
final class SharedStore: ObservableObject {
    @Published private(set) var history: [HistoryItem] = []
    @Published var settings: AppSettings {
        didSet { saveSettings() }
    }

    private let defaults = UserDefaults.standard
    private let historyKey = "stardust.history.v1"
    private let settingsKey = "stardust.settings.v1"

    init() {
        if let data = defaults.data(forKey: settingsKey),
           let decoded = try? JSONDecoder().decode(AppSettings.self, from: data) {
            settings = decoded
        } else {
            settings = AppSettings()
        }
        if let data = defaults.data(forKey: historyKey),
           let decoded = try? JSONDecoder().decode([HistoryItem].self, from: data) {
            history = decoded
        }
    }

    private func saveSettings() {
        if let data = try? JSONEncoder().encode(settings) {
            defaults.set(data, forKey: settingsKey)
        }
    }

    /// Replaces history with the records coming from the web mode (A), deduplicating by content.
    func syncWebHistory(_ entries: [[String: Any]]) {
        var merged: [HistoryItem] = []
        var seen = Set<String>()
        for item in entries {
            guard let expression = item["expression"] as? String,
                  let value = item["value"] as? String else { continue }
            let key = expression + "✈" + value
            guard seen.insert(key).inserted else { continue }
            merged.append(HistoryItem(expression: expression, value: value, mode: "stardust"))
        }
        // Keep local science entries that are not in the web list, newest first.
        for item in history where item.mode != "stardust" {
            let key = item.expression + "✈" + item.value
            if seen.insert(key).inserted { merged.append(item) }
        }
        history = Array(merged.prefix(50))
        persist()
    }

    func add(expression: String, value: String, mode: String) {
        guard !value.isEmpty else { return }
        history.removeAll { $0.expression == expression && $0.value == value }
        history.insert(HistoryItem(expression: expression, value: value, mode: mode), at: 0)
        if history.count > 50 { history = Array(history.prefix(50)) }
        persist()
    }

    func clearHistory() {
        history.removeAll()
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(history) {
            defaults.set(data, forKey: historyKey)
        }
    }

    var webHistoryPayload: [[String: String]] {
        history.filter { $0.mode == "stardust" }.map {
            ["expression": $0.expression, "value": $0.value]
        }
    }
}

// MARK: - Native About / Settings / History pages

struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(AppInfo.name)
                        .font(.system(size: 34, weight: .light, design: .serif))
                    Text(AppInfo.chineseName)
                        .font(.system(size: 16, weight: .light))
                    Text(AppInfo.taglineLong)
                        .font(.system(size: 13, weight: .light))
                        .foregroundStyle(.secondary)
                    Text(AppInfo.taglineEN)
                        .font(.system(size: 12, weight: .light, design: .serif))
                        .foregroundStyle(.tertiary)
                }
                Divider()
                VStack(alignment: .leading, spacing: 12) {
                    Text(AppInfo.taglineCN)
                        .font(.system(size: 17, weight: .medium))
                    Text("从星尘点「归于精确」，是一台按键规整、响应即时、功能完备的科学计算器；从科学点「望向无限」，是一片没有边界的夜空。归于精确与望向无限之间，只隔一次轻触。")
                        .font(.system(size: 14, weight: .light))
                        .foregroundStyle(.secondary)
                        .lineSpacing(5)
                }
                Divider()
                VStack(alignment: .leading, spacing: 2) {
                    NavigationLink { FeaturesView() } label: {
                        AboutRow(title: "功能介绍", subtitle: "两种模式与完整科学计算能力")
                    }
                    NavigationLink { PrivacyPolicyView() } label: {
                        AboutRow(title: "隐私政策", subtitle: "离线运行、本机存储与数据删除说明")
                    }
                }
                Divider()
                VStack(alignment: .leading, spacing: 8) {
                    Text("联系我们")
                        .font(.system(size: 15, weight: .medium))
                    Text("功能建议、问题反馈或隐私相关询问，欢迎来信。")
                        .font(.system(size: 13, weight: .light))
                        .foregroundStyle(.secondary)
                    CopyableEmailRow(email: AppInfo.contactEmail)
                }
                Divider()
                HStack {
                    Text("星尘模式中的星座图形为艺术演绎，不作为天文定位依据。")
                        .font(.system(size: 12, weight: .light))
                        .foregroundStyle(.tertiary)
                    Spacer(minLength: 0)
                }
                Text("版本 \(AppInfo.versionText)")
                    .font(.system(size: 11, weight: .light, design: .monospaced))
                    .foregroundStyle(.tertiary)
            }
            .padding(24)
        }
        .navigationTitle("关于")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct AboutRow: View {
    let title: String
    let subtitle: String
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 15))
                Text(subtitle)
                    .font(.system(size: 12, weight: .light))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.system(size: 12))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }
}

struct NativeSettingsView: View {
    @ObservedObject var store: SharedStore
    var body: some View {
        Form {
            Section("科学模式") {
                Picker("角度单位", selection: $store.settings.angleMode) {
                    ForEach(AngleMode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                Picker("计算精度", selection: $store.settings.precision) {
                    ForEach(PrecisionMode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                Toggle("显示表达式行", isOn: $store.settings.showExpression)
                Toggle("按键触觉反馈", isOn: $store.settings.haptics)
            }
            Section("星尘模式") {
                Text("星空配色、底纹、视差与按键音，可在星尘模式右上角设置中调整。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("了解更多") {
                NavigationLink("功能介绍") { FeaturesView() }
                NavigationLink("隐私政策") { PrivacyPolicyView() }
            }
            Section {
                Text("所有偏好与计算记录只保存在本机。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("设置")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct NativeHistoryView: View {
    @ObservedObject var store: SharedStore
    let onRecall: (HistoryAction) -> Void
    @State private var confirming = false

    var body: some View {
        List {
            if store.history.isEmpty {
                Text("暂无计算记录")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .listRowBackground(Color.clear)
            } else {
                ForEach(store.history) { item in
                    HStack(spacing: 8) {
                        Button {
                            onRecall(.editExpression(item.expression))
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.expression)
                                    .font(.system(size: 12, weight: .light))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                Text(item.value)
                                    .font(.system(size: 20, weight: .light))
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 4)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("编辑算式 \(item.expression)")

                        Button {
                            onRecall(.insertResult(item.value))
                        } label: {
                            Text("用结果")
                                .font(.system(size: 11))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(Color.secondary.opacity(0.12))
                                .cornerRadius(12)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("插入结果 \(item.value)")
                    }
                }
            }
            if !store.history.isEmpty {
                Text("点算式载入并继续编辑；点「用结果」插入该结果继续计算。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .listRowBackground(Color.clear)
            }
        }
        .navigationTitle("历史记录")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if !store.history.isEmpty {
                    Button(confirming ? "确认清空" : "清空") {
                        if confirming {
                            store.clearHistory()
                            confirming = false
                        } else {
                            confirming = true
                        }
                    }
                    .font(.system(size: 14))
                    .foregroundStyle(confirming ? .red : .secondary)
                }
            }
        }
        .onChange(of: store.history.count) { _ in confirming = false }
    }
}
