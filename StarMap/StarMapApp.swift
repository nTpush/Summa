import SwiftUI
import UIKit
import WebKit
import CoreMotion
import Combine

@main
struct StarMapApp: App {
    @Environment(\.scenePhase) private var phase
    @StateObject private var store = SharedStore()

    var body: some Scene {
        WindowGroup {
            AppShellView(isActive: phase == .active)
                .environmentObject(store)
        }
    }
}

// MARK: - A / B mode shell

enum AppMode: String {
    case stardust
    case science
}

private struct RecallToken: Identifiable {
    let id = UUID()
    let expression: String?
    let value: String
}

private struct HistoryPush: Identifiable {
    let id = UUID()
    let entries: [[String: String]]
}

// 两种模式保持同时挂载，切换只使用轻微交叉淡化，不附加转场效果。

struct AppShellView: View {
    @EnvironmentObject var store: SharedStore
    let isActive: Bool
    @State private var mode: AppMode = .stardust
    @State private var nativeSheet: NativeSheet?
    @State private var recallToken: RecallToken?
    @State private var historyPush: HistoryPush?
    @State private var showShare = false
    @State private var shareText = ""

    private enum NativeSheet: Identifiable {
        case history, settings, about, privacy, features
        var id: String { String(describing: self) }
    }

    // 页面状态不因切换而销毁，表达式、历史与设置均会保留。

    var body: some View {
        ZStack {
            StardustHostView(
                isActive: isActive && mode == .stardust,
                onNavigate: handleNavigate,
                onWebHistory: { entries in store.syncWebHistory(entries) },
                onRecallRequest: { _ in },
                onShare: { text in
                    shareText = text
                    showShare = true
                },
                recallToken: recallToken,
                historyPush: historyPush,
                revealToken: nil
            )
            .ignoresSafeArea()
            .opacity(mode == .stardust ? 1 : 0)
            .allowsHitTesting(mode == .stardust)

            ScienceCalculatorView(store: store) { switchToStardust() }
                .opacity(mode == .science ? 1 : 0)
                .allowsHitTesting(mode == .science)

        }
        .preferredColorScheme(mode == .science ? .light : .dark)
        .sheet(item: $nativeSheet) { sheet in
            NavigationStack {
                switch sheet {
                case .history:
                    NativeHistoryView(store: store) { action in
                        if mode == .stardust {
                            switch action {
                            case .editExpression(let expression):
                                recallToken = RecallToken(expression: expression, value: "")
                            case .insertResult(let value):
                                recallToken = RecallToken(expression: nil, value: value)
                            }
                        }
                        nativeSheet = nil
                    }
                case .settings:
                    NativeSettingsView(store: store)
                case .about:
                    AboutView()
                case .privacy:
                    PrivacyPolicyView()
                case .features:
                    FeaturesView()
                }
            }
        }
        .onReceive(store.$history) { _ in
            historyPush = HistoryPush(entries: store.webHistoryPayload)
        }
        .sheet(isPresented: $showShare) {
            ActivityShareView(text: shareText)
        }
    }

    private func switchMode(to newMode: AppMode) {
        guard mode != newMode else { return }
        if UIAccessibility.isReduceMotionEnabled {
            mode = newMode
        } else {
            // 仅做轻微交叉淡化，避免瞬切生硬，不移动或缩放页面。
            withAnimation(.easeOut(duration: 0.14)) { mode = newMode }
        }
    }

    private func switchToScience() {
        switchMode(to: .science)
    }

    private func switchToStardust() {
        switchMode(to: .stardust)
    }

    private func handleNavigate(_ destination: String) {
        switch destination {
        case "science":
            switchToScience()
        case "history":
            nativeSheet = .history
        case "settings":
            nativeSheet = .settings
        case "about":
            nativeSheet = .about
        case "privacy":
            nativeSheet = .privacy
        case "features":
            nativeSheet = .features
        default:
            break
        }
    }
}

// MARK: - A mode WebView host

private struct StardustHostView: UIViewRepresentable {
    let isActive: Bool
    let onNavigate: (String) -> Void
    let onWebHistory: ([[String: Any]]) -> Void
    let onRecallRequest: (String) -> Void
    let onShare: (String) -> Void
    let recallToken: RecallToken?
    let historyPush: HistoryPush?
    let revealToken: UUID?

    func makeCoordinator() -> CalculatorBridge {
        let bridge = CalculatorBridge()
        bridge.onNavigate = onNavigate
        bridge.onWebHistory = onWebHistory
        bridge.onRecallRequest = onRecallRequest
        bridge.onShare = onShare
        return bridge
    }

    func makeUIView(context: Context) -> WKWebView {
        let bridge = context.coordinator
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        config.preferences.javaScriptCanOpenWindowsAutomatically = false
        config.userContentController.add(bridge, name: "starMap")
        let boot = WKUserScript(
            source: "window.StarMapDevice = \(bridge.settingsJSON);",
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        )
        config.userContentController.addUserScript(boot)

        let view = WKWebView(frame: .zero, configuration: config)
        view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        let placeholder = StardustPlaceholderView(frame: .zero)
        placeholder.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        placeholder.isUserInteractionEnabled = false
        view.addSubview(placeholder)
        bridge.setPlaceholder(placeholder)
        view.isOpaque = false
        view.backgroundColor = UIColor(named: "Space")
        view.scrollView.backgroundColor = .clear
        view.scrollView.contentInsetAdjustmentBehavior = .never
        view.scrollView.bounces = false
        view.allowsLinkPreview = false
        view.allowsBackForwardNavigationGestures = false
        view.accessibilityLanguage = "zh-Hans"
        bridge.attach(to: view, active: isActive)
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {
        let bridge = context.coordinator
        bridge.onNavigate = onNavigate
        bridge.onWebHistory = onWebHistory
        bridge.onRecallRequest = onRecallRequest
        bridge.onShare = onShare
        bridge.setActive(isActive)
        bridge.ensureLoadedIfNeeded()
        if let token = recallToken, bridge.lastRecallID != token.id {
            bridge.lastRecallID = token.id
            bridge.pushRecall(token)
        }
        if let push = historyPush, bridge.lastHistoryPushID != push.id {
            bridge.lastHistoryPushID = push.id
            bridge.pushHistory(push.entries)
        }
        if let token = revealToken, bridge.lastRevealID != token {
            bridge.lastRevealID = token
            bridge.playReveal(full: true)
        }
    }

    static func dismantleUIView(_ view: WKWebView, coordinator: CalculatorBridge) {
        view.stopLoading()
        view.navigationDelegate = nil
        view.configuration.userContentController.removeScriptMessageHandler(forName: "starMap")
        coordinator.detach()
    }
}

@MainActor
private final class CalculatorBridge: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
    private let source = Bundle.main.url(forResource: "StarMap", withExtension: "html")
    private weak var view: WKWebView?
    private let motion = CMMotionManager()
    private var enabled = false
    private var active = false
    private weak var placeholder: UIView?
    private var loaded = false
    private var loadRetries = 0
    private var loadWatchdog: Timer?
    private var sensorFailed = false
    private var initialGravity: (Double, Double)?
    private var orientation = UIInterfaceOrientation.unknown
    private var lastX = 0.0
    private var lastY = 0.0

    var onNavigate: ((String) -> Void)?
    var onWebHistory: ([[String: Any]]) -> Void = { _ in }
    var onRecallRequest: (String) -> Void = { _ in }
    var onShare: (String) -> Void = { _ in }
    var lastRecallID: UUID?
    var lastHistoryPushID: UUID?
    var lastRevealID: UUID?
    private var pendingReveal = false

    private var lowPower: Bool { ProcessInfo.processInfo.isLowPowerModeEnabled }
    private var reduceMotion: Bool { UIAccessibility.isReduceMotionEnabled }
    private var available: Bool { motion.isDeviceMotionAvailable && !sensorFailed }

    var settingsJSON: String {
        let scale = UIFont.preferredFont(forTextStyle: .body).pointSize / 17
        return """
        {"lowPower":\(lowPower),"reduceMotion":\(reduceMotion),"motionAvailable":\(available),"textScale":\(scale)}
        """
    }

    func setPlaceholder(_ view: UIView) {
        placeholder = view
    }

    func attach(to webView: WKWebView, active: Bool) {
        self.active = active
        view = webView
        webView.navigationDelegate = self
        let events: [Notification.Name] = [
            UIAccessibility.reduceMotionStatusDidChangeNotification,
            .NSProcessInfoPowerStateDidChange,
            UIContentSizeCategory.didChangeNotification
        ]
        for event in events {
            NotificationCenter.default.addObserver(
                self, selector: #selector(deviceChanged(_:)), name: event, object: nil
            )
        }
        loadPage()
    }

    func detach() {
        NotificationCenter.default.removeObserver(self)
        loadWatchdog?.invalidate()
        loadWatchdog = nil
        motion.stopDeviceMotionUpdates()
        view = nil
    }

    func ensureLoadedIfNeeded() {
        guard !loaded, view?.url == nil else { return }
        loadPage()
    }

    private func scheduleLoadRetry() {
        guard !loaded, loadRetries < 2, loadWatchdog == nil else { return }
        loadWatchdog = Timer.scheduledTimer(withTimeInterval: 3.5, repeats: false) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.loadWatchdog = nil
                guard !self.loaded, let webView = self.view else { return }
                self.loadRetries += 1
                if webView.url == nil {
                    self.loadPage()
                } else {
                    webView.reload()
                }
            }
        }
    }

    private func loadPage() {
        loaded = false
        enabled = false
        loadWatchdog?.invalidate()
        loadWatchdog = nil
        syncMotion()
        guard let source else {
            let error = UILabel()
            error.text = "找不到计算器文件，请重新安装应用。"
            error.font = .preferredFont(forTextStyle: .body)
            error.textColor = .white
            error.textAlignment = .center
            error.numberOfLines = 0
            error.frame = view?.bounds ?? .zero
            error.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            view?.addSubview(error)
            return
        }
        if let placeholder, let view {
            placeholder.isHidden = false
            placeholder.frame = view.bounds
            view.bringSubviewToFront(placeholder)
        }
        view?.loadFileURL(source, allowingReadAccessTo: source)
        scheduleLoadRetry()
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard let source, action.targetFrame?.isMainFrame == true,
              action.request.url?.standardizedFileURL == source.standardizedFileURL else {
            return .cancel
        }
        return .allow
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        loaded = true
        placeholder?.isHidden = true
        loadRetries = 0
        loadWatchdog?.invalidate()
        loadWatchdog = nil
        publishSettings()
        if pendingReveal {
            pendingReveal = false
            playReveal(full: true)
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        scheduleLoadRetry()
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        loaded = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            self?.loadPage()
        }
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let source, message.webView === view, message.frameInfo.isMainFrame,
              view?.url?.standardizedFileURL == source.standardizedFileURL,
              let body = message.body as? [String: Any] else { return }
        switch body["type"] as? String {
        case "motion":
            guard let requested = body["enabled"] as? Bool else { return }
            enabled = requested
            syncMotion()
        case "navigate":
            guard let destination = body["to"] as? String else { return }
            onNavigate?(destination)
        case "history":
            guard let entries = body["entries"] as? [[String: Any]] else { return }
            onWebHistory(entries)
        case "recall":
            guard let value = body["value"] as? String else { return }
            onRecallRequest(value)
        case "share":
            guard let value = body["value"] as? String, !value.isEmpty else { return }
            onShare(value)
        default:
            break
        }
    }

    func pushRecall(_ token: RecallToken) {
        guard loaded else { return }
        let raw = token.expression ?? token.value
        let escaped = raw.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "'", with: "\\'")
        let event = token.expression == nil ? "starmap:recall" : "starmap:edit"
        let key = token.expression == nil ? "value" : "expression"
        view?.evaluateJavaScript(
            "window.dispatchEvent(new CustomEvent('\(event)',{detail:{\(key):'\(escaped)'}}));",
            completionHandler: nil
        )
    }

    func pushHistory(_ entries: [[String: String]]) {
        guard loaded else { return }
        guard let data = try? JSONSerialization.data(withJSONObject: entries),
              let json = String(data: data, encoding: .utf8) else { return }
        view?.evaluateJavaScript("window.dispatchEvent(new CustomEvent('starmap:history',{detail:\(json)}));", completionHandler: nil)
    }

    func playReveal(full: Bool) {
        guard loaded else {
            pendingReveal = full
            return
        }
        view?.evaluateJavaScript(
            "window.dispatchEvent(new CustomEvent('starmap:reveal',{detail:{full:\(full)}}));",
            completionHandler: nil
        )
    }

    func setActive(_ value: Bool) {
        guard active != value else { return }
        active = value
        publishSettings()
        if value {
            verifyContentIfActive()
        }
    }

    // 从后台返回时确认 WebView 内容仍在；若内容进程被冻结导致空白，自动恢复。
    private func verifyContentIfActive() {
        guard active, loaded, let view else { return }
        view.evaluateJavaScript("!!document.querySelector('.keys')") { [weak self] result, _ in
            guard (result as? Bool) == false else { return }
            Task { @MainActor [weak self] in
                self?.loadPage()
            }
        }
    }

    @objc private func deviceChanged(_ notification: Notification) {
        publishSettings()
    }

    private func publishSettings() {
        if active && loaded {
            let script = """
            window.StarMapDevice = \(settingsJSON);
            window.dispatchEvent(new CustomEvent('starmap:device',{detail:window.StarMapDevice}));
            """
            view?.evaluateJavaScript(script, completionHandler: nil)
        }
        syncMotion()
    }

    private var shouldRun: Bool {
        active && loaded && enabled && available && !lowPower && !reduceMotion
    }

    private func syncMotion() {
        guard shouldRun else {
            motion.stopDeviceMotionUpdates()
            initialGravity = nil
            if lastX != 0 || lastY != 0 { sendTilt(0, 0) }
            return
        }
        guard !motion.isDeviceMotionActive else { return }
        motion.deviceMotionUpdateInterval = 1.0 / 20.0
        motion.startDeviceMotionUpdates(to: .main) { [weak self] data, error in
            let gravity = error == nil ? data?.gravity : nil
            Task { @MainActor [weak self] in
                guard let self, self.shouldRun else { return }
                guard let gravity else {
                    self.sensorFailed = true
                    self.publishSettings()
                    return
                }
                self.updateTilt(gravity)
            }
        }
    }

    private func updateTilt(_ gravity: CMAcceleration) {
        guard let current = view?.window?.windowScene?.interfaceOrientation else { return }
        if current != orientation {
            orientation = current
            initialGravity = nil
            sendTilt(0, 0)
        }
        let pair: (Double, Double)
        switch current {
        case .landscapeLeft: pair = (gravity.y, gravity.x)
        case .landscapeRight: pair = (-gravity.y, -gravity.x)
        case .portraitUpsideDown: pair = (-gravity.x, gravity.y)
        default: pair = (gravity.x, -gravity.y)
        }
        guard let base = initialGravity else {
            initialGravity = pair
            return
        }
        let x = min(1, max(-1, (pair.0 - base.0) * 2.8))
        let y = min(1, max(-1, (pair.1 - base.1) * 2.8))
        guard abs(x - lastX) + abs(y - lastY) > 0.016 else { return }
        sendTilt(x, y)
    }

    private func sendTilt(_ x: Double, _ y: Double) {
        lastX = x
        lastY = y
        let script = "window.dispatchEvent(new CustomEvent('starmap:tilt',{detail:{x:\(x),y:\(y)}}));"
        view?.evaluateJavaScript(script, completionHandler: nil)
    }
}

// MARK: - Static nebula placeholder while the WebView boots

private final class StardustPlaceholderView: UIView {
    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext(), rect.width > 0, rect.height > 0 else { return }
        (UIColor(named: "Space") ?? UIColor(red: 0.012, green: 0.022, blue: 0.055, alpha: 1)).setFill()
        ctx.fill(rect)
        let rgb = CGColorSpaceCreateDeviceRGB()
        if let grad = CGGradient(colorsSpace: rgb, colors: [
            UIColor(red: 0.42, green: 0.21, blue: 0.44, alpha: 0.36).cgColor,
            UIColor(red: 0.22, green: 0.13, blue: 0.34, alpha: 0.15).cgColor,
            UIColor.clear.cgColor
        ] as CFArray, locations: [0, 0.48, 1]) {
            let center = CGPoint(x: rect.width * 0.74, y: rect.height * 0.28)
            ctx.drawRadialGradient(grad, startCenter: center, startRadius: 0,
                                   endCenter: center, endRadius: max(rect.width, rect.height) * 0.78,
                                   options: [])
        }
        if let grad = CGGradient(colorsSpace: rgb, colors: [
            UIColor(red: 0.20, green: 0.30, blue: 0.58, alpha: 0.22).cgColor,
            UIColor.clear.cgColor
        ] as CFArray, locations: [0, 1]) {
            let center = CGPoint(x: rect.width * 0.18, y: rect.height * 0.72)
            ctx.drawRadialGradient(grad, startCenter: center, startRadius: 0,
                                   endCenter: center, endRadius: rect.width * 0.85,
                                   options: [])
        }
        var seed: UInt64 = 20261227
        let span = Double(UInt64.max >> 33)
        for _ in 0..<90 {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            let x = Double(seed >> 33) / span * Double(rect.width)
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            let y = Double(seed >> 33) / span * Double(rect.height)
            let radius = seed % 4 == 0 ? 1.5 : 0.8
            let alpha = 0.18 + Double(seed % 60) / 100
            UIColor.white.withAlphaComponent(alpha).setFill()
            ctx.fillEllipse(in: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
        }
    }
}
