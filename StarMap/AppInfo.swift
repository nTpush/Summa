import Foundation
import SwiftUI
import UIKit

// MARK: - Product identity & contact

enum AppInfo {
    static let name = "Summa"
    static let chineseName = "星尘计算器"
    static let taglineCN = "归于精确，望向无限"
    static let taglineEN = "Return to precision. Look toward the infinite."
    static let taglineLong = "回归与展望，无限遐想"

    /// App Store 联系邮箱与隐私政策联系邮箱；如需更换，只需改这一处。
    static let contactEmail = "1095950397@qq.com"

    static let privacyPolicyURL = "https://ntpush.github.io/Summa/privacy.html"
    static let repositoryURL = "https://github.com/nTpush/Summa"

    static var versionText: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}

// MARK: - Copyable contact row

struct CopyableEmailRow: View {
    let email: String
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Button {
                    UIPasteboard.general.string = email
                    withAnimation(.easeOut(duration: 0.16)) { copied = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                        withAnimation(.easeOut(duration: 0.16)) { copied = false }
                    }
                } label: {
                    HStack(spacing: 8) {
                        Text(email)
                            .font(.system(size: 14, design: .monospaced))
                            .foregroundStyle(.primary)
                            .textSelection(.enabled)
                        Image(systemName: copied ? "checkmark.circle.fill" : "doc.on.doc")
                            .font(.system(size: 14))
                            .foregroundStyle(copied ? .green : .secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 10)
                    .padding(.horizontal, 12)
                    .background(Color.secondary.opacity(0.08))
                    .cornerRadius(10)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("复制联系邮箱 \(email)")

                if let url = URL(string: "mailto:\(email)"), UIApplication.shared.canOpenURL(url) {
                    Button {
                        UIApplication.shared.open(url)
                    } label: {
                        Image(systemName: "envelope")
                            .font(.system(size: 15))
                            .frame(width: 42, height: 42)
                            .background(Color.secondary.opacity(0.08))
                            .cornerRadius(10)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("发送邮件至 \(email)")
                }
            }

            Text(copied ? "邮箱已复制，可粘贴到邮件或任意位置" : "轻点邮箱一键复制，或用右侧按钮直接写信")
                .font(.system(size: 11, weight: .light))
                .foregroundStyle(copied ? Color.green : Color.secondary.opacity(0.6))
        }
    }
}

// MARK: - Privacy Policy

struct PrivacyPolicyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("隐私政策")
                        .font(.system(size: 28, weight: .light, design: .serif))
                    Text("生效日期：2026 年 12 月 29 日 · 版本 1.0")
                        .font(.system(size: 12, weight: .light))
                        .foregroundStyle(.tertiary)
                }

                policySection("一、概述") {
                    "Summa（星尘计算器）是一款完全离线运行的计算器。我们不收集、不保存、不上传任何个人信息或计算内容，也不需要注册账号。本政策说明应用在设备本机保存了哪些数据，以及您如何管理它们。"
                }

                policySection("二、我们不收集的信息") {
                    "不收集姓名、电话、邮箱、账号密码、通讯录、照片、精确位置、设备唯一标识或广告标识符；不接入任何第三方统计、崩溃上报、广告或分析 SDK；应用内无网络请求，也不需要联网即可完成全部计算功能。仅当您主动使用系统分享面板或邮件客户端时，才会调用系统能力。"
                }

                policySection("三、仅保存在本机的数据") {
                    """
                    1. 偏好设置：角度单位、计算精度、显示表达式、触觉反馈，以及星尘模式的配色、按键音、视差与动效开关，保存在系统 UserDefaults 中。
                    2. 计算历史：最多 50 条，每条仅包含算式、结果与模式标识，保存在本机 UserDefaults，并在星尘模式与科学模式之间共享。
                    3. 星尘模式网页本地存储：同一份偏好与历史会以浏览器本地存储（localStorage）形式保存在本应用的私有 WebView 容器中，不与 Safari 或其他应用互通。
                    4. 删除方式：在任一模式打开「历史记录」，点「清空」并确认，即可删除全部计算记录；卸载应用会一并删除所有本机数据。应用未启用 iCloud 同步或云端备份。
                    """
                }

                policySection("四、设备传感器与权限") {
                    "星尘模式可在设置中开启「随设备倾斜」，此时会读取设备运动与方向数据，仅用于背景与星体的实时视差效果，不写入记录、不上传、不用于身份识别。开启低电量模式或系统「减少动态效果」时会自动停止读取。应用不申请位置、相机、麦克风、照片或通讯录权限。"
                }

                policySection("五、剪贴板与分享") {
                    "只有您主动点「复制结果」或长按结果选择「复制结果」时，才会写入系统剪贴板；只有主动选择「分享结果」时，才会调起系统分享面板。应用不会在后台读取剪贴板内容。"
                }

                policySection("六、第三方服务与儿童隐私") {
                    "应用不含第三方 SDK、广告、应用内购买或外部追踪链接，不面向 13 岁以下儿童，也不会有意收集任何儿童信息。系统分享面板与邮件客户端由操作系统提供，其数据处理遵循对应系统的隐私规则。"
                }

                policySection("七、政策更新与联系我们") {
                    "若未来版本改变数据处理方式，我们会同步更新本页内容与生效日期，不会在未经说明的情况下扩大数据使用范围。如对本隐私政策有任何疑问、意见或数据处理请求，请通过下方邮箱联系，我们会在收到后尽快回复。"
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("联系邮箱")
                        .font(.system(size: 15, weight: .medium))
                    CopyableEmailRow(email: AppInfo.contactEmail)
                }

                Divider()

                Text("星尘模式中的星座图形为艺术演绎，不作为天文定位依据。")
                    .font(.system(size: 12, weight: .light))
                    .foregroundStyle(.tertiary)
            }
            .padding(24)
        }
        .navigationTitle("隐私政策")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func policySection(_ title: String, content: () -> String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 16, weight: .medium))
            Text(content())
                .font(.system(size: 13.5, weight: .light))
                .foregroundStyle(.secondary)
                .lineSpacing(5)
        }
    }
}

// MARK: - Features guide

struct FeaturesView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("功能介绍")
                        .font(.system(size: 28, weight: .light, design: .serif))
                    Text("\(AppInfo.taglineCN) · \(AppInfo.taglineEN)")
                        .font(.system(size: 12, weight: .light))
                        .foregroundStyle(.secondary)
                }

                featureBlock("两种表情，一次轻触", items: [
                    "星尘模式：慢动作星尘与透明玻璃按键，连续输入不被打断；每按一次数字，星尘在夜空里连出一段艺术化星座。",
                    "科学模式：传统暖色调的原生科学计算器，按键规整、响应即时、功能完备。",
                    "星尘模式点右上角「归于精确」进入科学模式；科学模式点「望向无限」回到星空。切换不重置表达式与历史。"
                ])

                featureBlock("星尘模式", items: [
                    "三套星空配色、按键星座底纹、余辉、光爆星尘、背景视差与随设备倾斜，均可在设置中独立开关。",
                    "按键音默认开启，首次轻触后激活；静置 30 秒星尘变暗休眠，轻触唤醒。",
                    "支持硬件键盘、结果复制与系统分享；遵循系统动态字体与「减少动态效果」设置。"
                ])

                featureBlock("科学模式", items: [
                    "整行表达式编辑与光标定位、括号配对高亮、隐式乘法与实时预览。",
                    "精确分数与浮点并行：有理数运算尽量保留精确分数，超越函数自动切换浮点，可在设置中选择 15 位或 30 位精度。",
                    "SCI 抽屉：三角与反三角、双曲、对数、指数、幂与根、阶乘、排列组合、取模与取整。",
                    "工具抽屉：宇宙常数与天文尺度、单位换算、统计、矩阵、方程求解、进制与位运算、复数、DEG/RAD 切换与存储键。"
                ])

                featureBlock("计算轨迹与共享", items: [
                    "两种模式共享最多 50 条本机历史；点算式可载入继续编辑重算，点「用结果」可把该结果插入当前计算。",
                    "长按结果或点复制按钮，可一键复制；也可通过系统分享面板发送给其他应用。",
                    "所有偏好与历史仅保存在本机，可在历史页一键清空。"
                ])

                Divider()

                Text("完全离线运行 · 无账号 · 无广告 · 无追踪")
                    .font(.system(size: 12, weight: .light))
                    .foregroundStyle(.tertiary)
            }
            .padding(24)
        }
        .navigationTitle("功能介绍")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func featureBlock(_ title: String, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 16, weight: .medium))
            ForEach(items, id: \.self) { item in
                HStack(alignment: .top, spacing: 8) {
                    Text("·")
                        .font(.system(size: 14, weight: .light))
                        .foregroundStyle(.secondary)
                    Text(item)
                        .font(.system(size: 13.5, weight: .light))
                        .foregroundStyle(.secondary)
                        .lineSpacing(4)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
}
