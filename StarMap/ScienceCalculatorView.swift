import SwiftUI
import UIKit

// MARK: - Traditional warm palette for the science mode

enum WarmTheme {
    static let panel = Color(red: 0.941, green: 0.910, blue: 0.859)      // 暖米白机身
    static let display = Color(red: 0.898, green: 0.871, blue: 0.808)    // 暖砂色显示屏
    static let digit = Color(red: 0.984, green: 0.969, blue: 0.941)      // 暖白数字键
    static let function = Color(red: 0.918, green: 0.878, blue: 0.808)   // 暖灰功能键
    static let op = Color(red: 0.878, green: 0.808, blue: 0.702)         // 暖棕运算符
    static let sci = Color(red: 0.851, green: 0.749, blue: 0.588)        // 暖金 SCI
    static let accent = Color(red: 0.769, green: 0.478, blue: 0.259)     // 琥珀等号
    static let danger = Color(red: 0.741, green: 0.404, blue: 0.333)     // 陶土 AC
    static let ink = Color(red: 0.239, green: 0.184, blue: 0.137)        // 深棕文字
    static let inkSoft = Color(red: 0.475, green: 0.412, blue: 0.337)    // 次级棕
    static let border = Color(red: 0.804, green: 0.753, blue: 0.671)     // 暖色描边
    static let bracketA = UIColor(red: 0.184, green: 0.435, blue: 0.416, alpha: 1)
    static let bracketB = UIColor(red: 0.612, green: 0.353, blue: 0.118, alpha: 1)
    static let bracketBad = UIColor(red: 0.698, green: 0.227, blue: 0.180, alpha: 1)
    static let uiInk = UIColor(red: 0.239, green: 0.184, blue: 0.137, alpha: 1)
}

// MARK: - Expression field with bracket highlighting

private struct HighlightedExpressionField: UIViewRepresentable {
    let text: String
    let selection: NSRange
    var onTextChange: (String) -> Void
    var onSelectionChange: (NSRange) -> Void
    var onCommit: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> UITextView {
        let view = UITextView()
        view.backgroundColor = .clear
        view.textAlignment = .right
        view.isScrollEnabled = false
        view.textContainer.maximumNumberOfLines = 1
        view.textContainer.lineBreakMode = .byTruncatingHead
        view.textContainerInset = UIEdgeInsets(top: 3, left: 4, bottom: 3, right: 4)
        view.autocorrectionType = .no
        view.spellCheckingType = .no
        view.keyboardType = .numbersAndPunctuation
        view.returnKeyType = .done
        // 计算器自带完整按键面板：保留光标移动与硬件键盘输入，但不弹出系统软键盘。
        view.inputView = UIView(frame: .zero)
        view.delegate = context.coordinator
        return view
    }

    func updateUIView(_ view: UITextView, context: Context) {
        let coordinator = context.coordinator
        coordinator.parent = self
        coordinator.isSynchronizing = true
        defer { coordinator.isSynchronizing = false }
        if view.text != text {
            view.text = text
            Self.highlight(view)
        }
        let textLength = (text as NSString).length
        let location = selection.location == NSNotFound
            ? textLength
            : min(max(0, selection.location), textLength)
        let length = min(max(0, selection.length), textLength - location)
        let target = NSRange(location: location, length: length)
        if view.selectedRange != target {
            view.selectedRange = target
        }
    }

    private static func highlight(_ view: UITextView) {
        let ns = view.text as NSString
        var stack: [Int] = []
        var pairs: [Int: Int] = [:]
        var unmatched = Set<Int>()
        var brackets: [(Int, Bool)] = [] // (UTF-16 offset, isOpen)
        for i in 0..<ns.length {
            let scalar = ns.character(at: i)
            if scalar == 40 { // (
                brackets.append((i, true))
                stack.append(i)
            } else if scalar == 41 { // )
                brackets.append((i, false))
                if let open = stack.popLast() { pairs[open] = i; pairs[i] = open }
                else { unmatched.insert(i) }
            }
        }
        unmatched.formUnion(stack)
        // 单行完整呈现表达式：宽度不足时自动缩小字号，避免表达式被截断或换行错落
        let available = max(60, view.bounds.width - view.textContainerInset.left - view.textContainerInset.right)
        var fontSize: CGFloat = 20
        while fontSize > 12 {
            let candidate = UIFont.monospacedSystemFont(ofSize: fontSize, weight: .regular)
            if ns.size(withAttributes: [.font: candidate]).width <= available { break }
            fontSize -= 1
        }
        let baseFont = UIFont.monospacedSystemFont(ofSize: fontSize, weight: .regular)
        let bracketFont = UIFont.monospacedSystemFont(ofSize: fontSize + 1, weight: .medium)
        let attr = NSMutableAttributedString(string: view.text, attributes: [
            .font: baseFont,
            .foregroundColor: WarmTheme.uiInk
        ])
        var depth = 0
        for (i, isOpen) in brackets {
            let color: UIColor = unmatched.contains(i)
                ? WarmTheme.bracketBad
                : (pairs[i] != nil ? (depth % 2 == 0 ? WarmTheme.bracketA : WarmTheme.bracketB) : WarmTheme.bracketBad)
            let range = NSRange(location: i, length: 1)
            attr.addAttribute(.foregroundColor, value: color, range: range)
            attr.addAttribute(.font, value: bracketFont, range: range)
            depth = max(0, depth + (isOpen ? 1 : -1))
        }
        view.attributedText = attr
        view.textAlignment = .right
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: HighlightedExpressionField
        var isSynchronizing = false
        init(_ parent: HighlightedExpressionField) { self.parent = parent }
        func textViewDidChange(_ textView: UITextView) {
            guard !isSynchronizing else { return }
            let text = textView.text ?? ""
            let caret = textView.selectedRange
            isSynchronizing = true
            HighlightedExpressionField.highlight(textView)
            textView.selectedRange = caret
            isSynchronizing = false
            let change = parent.onTextChange
            let select = parent.onSelectionChange
            DispatchQueue.main.async {
                change(text)
                select(caret)
            }
        }
        func textViewDidChangeSelection(_ textView: UITextView) {
            guard !isSynchronizing else { return }
            let range = textView.selectedRange
            guard range != parent.selection else { return }
            let change = parent.onSelectionChange
            DispatchQueue.main.async { change(range) }
        }
        func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
            if text == "\n" { parent.onCommit(); return false }
            return true
        }
    }
}

private struct WarmKeyButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay {
                RoundedRectangle(cornerRadius: 5)
                    .fill(WarmTheme.ink.opacity(configuration.isPressed ? 0.12 : 0))
            }
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .offset(y: configuration.isPressed ? 1 : 0)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }
}

// MARK: - Main science calculator view

struct ScienceCalculatorView: View {
    @ObservedObject var store: SharedStore
    let onReturnToStardust: () -> Void

    @State private var expression = ""
    @State private var result = "0"
    @State private var errorMessage = ""
    @State private var errorIsPending = false
    @State private var selection = NSRange(location: 0, length: 0)
    @State private var activeDrawer: ScienceDrawer?
    @State private var showHistory = false
    @State private var showSettings = false
    @State private var showAbout = false
    @State private var showShare = false
    @State private var shareText = ""
    @State private var copied = false
    @State private var memory: Double = 0
    @State private var memoryActive = false

    private enum Key: Hashable {
        case digit(String)
        case fn(String, String)
        case action(String)
        var label: String {
            switch self {
            case .digit(let s), .fn(let s, _), .action(let s): return s
            }
        }
        var background: Color {
            switch self {
            case .digit: return WarmTheme.digit
            case .fn: return WarmTheme.function
            case .action(let s):
                switch s {
                case "=": return WarmTheme.accent
                case "AC": return WarmTheme.danger
                case "SCI": return WarmTheme.sci
                case "÷", "×", "−", "+": return WarmTheme.op
                default: return WarmTheme.function
                }
            }
        }
        var foreground: Color {
            if case .action(let s) = self, s == "=" || s == "AC" {
                return Color(red: 0.99, green: 0.965, blue: 0.925)
            }
            return WarmTheme.ink
        }
    }

    private let rows: [[Key]] = [
        [.fn("sin", "sin("), .fn("cos", "cos("), .fn("tan", "tan("), .fn("ln", "ln("), .fn("√", "sqrt(")],
        [.fn("x²", "^2"), .fn("xʸ", "^"), .fn("π", "pi"), .fn("(", "("), .fn(")", ")")],
        [.action("AC"), .action("%"), .action("⌫"), .action("÷"), .action("SCI")],
        [.digit("7"), .digit("8"), .digit("9"), .action("×"), .action("M+")],
        [.digit("4"), .digit("5"), .digit("6"), .action("−"), .action("M−")],
        [.digit("1"), .digit("2"), .digit("3"), .action("+"), .action("MR")],
        [.action("±"), .digit("0"), .digit("."), .action("="), .action("MC")]
    ]

    private func makeEngine() -> CalcEngine {
        CalcEngine(angleMode: store.settings.angleMode,
                   precision: store.settings.precision,
                   constants: CalcCatalog.constantMap,
                   answer: result == "错误" ? "0" : result)
    }

    // 内容使用 SwiftUI 原生安全区，背景单独扩展到全屏。

    var body: some View {
        ZStack {
            WarmTheme.panel.ignoresSafeArea()
            VStack(spacing: 0) {
                toolbar
                Rectangle().fill(WarmTheme.border.opacity(0.65)).frame(height: 1)
                display
                Rectangle().fill(WarmTheme.border.opacity(0.65)).frame(height: 1)
                keypad
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .sheet(item: $activeDrawer) { drawer in
            drawerContent(drawer)
        }
        .sheet(isPresented: $showHistory) {
            NavigationStack {
                NativeHistoryView(store: store) { action in
                    switch action {
                    case .editExpression(let raw):
                        let text = Self.normalizeHistoryExpression(raw)
                        expression = text
                        selection = NSRange(location: (text as NSString).length, length: 0)
                        preview()
                    case .insertResult(let value):
                        insert(value)
                    }
                    showHistory = false
                }
            }
        }
        .sheet(isPresented: $showShare) {
            ActivityShareView(text: shareText)
        }
        .sheet(isPresented: $showSettings) {
            NavigationStack { NativeSettingsView(store: store) }
        }
        .sheet(isPresented: $showAbout) {
            NavigationStack { AboutView() }
        }
        .onChange(of: expression) { _ in preview() }
        .onChange(of: store.settings.angleMode) { _ in preview() }
        .onChange(of: store.settings.precision) { _ in preview() }
    }

    // MARK: Toolbar

    private var toolbar: some View {
        HStack(spacing: 10) {
            Spacer(minLength: 0)

            // 与 A 模式「归于精确」同位置、同形态的呼应按钮
            Button { onReturnToStardust() } label: {
                HStack(spacing: 6) {
                    Image(systemName: "sparkle").font(.system(size: 13))
                    Text("望向无限")
                }
                .font(.system(size: 12, weight: .regular))
                .foregroundStyle(WarmTheme.ink)
                .frame(height: 34)
                .padding(.horizontal, 12)
                .background(WarmTheme.function)
                .cornerRadius(17)
                .overlay(Capsule().stroke(WarmTheme.border, lineWidth: 1))
                .shadow(color: Color.black.opacity(0.08), radius: 1.2, x: 0, y: 1)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("望向无限 · 返回星尘模式")

            Text(store.settings.angleMode.rawValue)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(WarmTheme.inkSoft)

            toolbarIcon("clock.arrow.circlepath", label: "历史记录") { showHistory = true }
            toolbarIcon("slider.horizontal.3", label: "设置") { showSettings = true }
            toolbarIcon("info.circle", label: "关于") { showAbout = true }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .padding(.top, 8)
    }

    private func toolbarIcon(_ name: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: name).font(.system(size: 15)).frame(width: 28, height: 28)
        }
        .buttonStyle(.plain).foregroundStyle(WarmTheme.inkSoft).accessibilityLabel(label)
    }

    // MARK: Display

    private var display: some View {
        VStack(alignment: .trailing, spacing: 4) {
            Spacer(minLength: 0)
            if store.settings.showExpression {
                HighlightedExpressionField(
                    text: expression,
                    selection: selection,
                    onTextChange: { expression = $0 },
                    onSelectionChange: { selection = $0 },
                    onCommit: { commit() }
                )
                    .frame(height: 30)
                    .padding(.horizontal, 16)
            }
            HStack(alignment: .lastTextBaseline, spacing: 8) {
                if memoryActive {
                    Text("M").font(.system(size: 11, design: .monospaced)).foregroundStyle(WarmTheme.inkSoft)
                }
                if copied {
                    Text("已复制")
                        .font(.system(size: 11))
                        .foregroundStyle(WarmTheme.inkSoft)
                        .transition(.opacity)
                }
                Spacer(minLength: 0)
                if !errorMessage.isEmpty {
                    Text(errorMessage)
                        .font(.system(size: 14))
                        .foregroundStyle(errorIsPending ? WarmTheme.inkSoft : WarmTheme.danger)
                        .lineLimit(2)
                        .multilineTextAlignment(.trailing)
                } else {
                    Text(result)
                        .font(.system(size: result.count > 14 ? 30 : 42, weight: .regular, design: .monospaced))
                        .foregroundStyle(WarmTheme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.55)
                        .textSelection(.enabled)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
            .contextMenu {
                Button {
                    copyResult()
                } label: {
                    Label("复制结果", systemImage: "doc.on.doc")
                }
                Button {
                    shareText = result
                    showShare = true
                } label: {
                    Label("分享结果", systemImage: "square.and.arrow.up")
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(WarmTheme.display)
    }

    // MARK: Keypad

    private var keypad: some View {
        VStack(spacing: 6) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 6) {
                    ForEach(row, id: \.label) { key in
                        Button { press(key) } label: {
                            Text(key.label)
                                .font(.system(size: key.label.count > 3 ? 14 : 19, weight: .regular, design: .monospaced))
                                .frame(maxWidth: .infinity, minHeight: 46)
                                .background(key.background)
                                .overlay(RoundedRectangle(cornerRadius: 5).stroke(WarmTheme.border, lineWidth: 1))
                                .cornerRadius(5)
                                .shadow(color: Color.black.opacity(0.10), radius: 1.2, x: 0, y: 1)
                        }
                        .buttonStyle(WarmKeyButtonStyle())
                        .foregroundStyle(key.foreground)
                    }
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 10)
        .padding(.bottom, 12)
    }

    // MARK: Drawers

    @ViewBuilder
    private func drawerContent(_ drawer: ScienceDrawer) -> some View {
        switch drawer {
        case .functions: FunctionsDrawer { self.insert($0) }
        case .constants: ConstantsDrawer { self.insert($0) }
        case .units: UnitsDrawer { self.insert($0) }
        case .astro: AstroDrawer { self.insert($0) }
        case .stats: StatsDrawer { self.insert($0) }
        case .matrix: MatrixDrawer { self.insert($0) }
        case .solver: SolverDrawer { self.insert($0) }
        case .radix: RadixDrawer { self.insert($0) }
        case .precision:
            DrawerShell(title: "精度与显示", insert: { self.insert($0) }) {
                NativeSettingsView(store: store)
            }
        }
    }

    // MARK: Logic

    private static func normalizeHistoryExpression(_ raw: String) -> String {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        while text.hasSuffix("=") {
            text = String(text.dropLast()).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return text
    }

    private func copyResult() {
        guard errorMessage.isEmpty else { return }
        UIPasteboard.general.string = result
        feedback()
        withAnimation(.easeOut(duration: 0.15)) { copied = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation(.easeOut(duration: 0.2)) { copied = false }
        }
    }

    private func feedback() {
        guard store.settings.haptics else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func insert(_ token: String) {
        let source = expression as NSString
        let location = selection.location == NSNotFound
            ? source.length
            : min(max(0, selection.location), source.length)
        let length = min(max(0, selection.length), source.length - location)
        expression = source.replacingCharacters(
            in: NSRange(location: location, length: length),
            with: token
        )
        selection = NSRange(location: location + (token as NSString).length, length: 0)
        feedback()
    }

    private func show(_ error: Error) {
        if let e = error as? CalcError, case .syntax = e {
            // 输入过程中的语法不完整只是提示，不当成红色错误
            errorIsPending = true
            errorMessage = e.description
        } else {
            errorIsPending = false
            errorMessage = error.localizedDescription
        }
    }

    private func preview() {
        guard !expression.isEmpty else {
            result = "0"; errorMessage = ""; errorIsPending = false; return
        }
        do {
            let engine = makeEngine()
            let value = try engine.evaluate(expression)
            let text = CalcFormat.string(value, precision: store.settings.precision)
            if text == "错误" || text.contains("nan") || text.contains("inf") {
                errorIsPending = false
                errorMessage = "结果超出范围"; result = "0"
            } else {
                errorMessage = ""
                errorIsPending = false
                result = text
            }
        } catch {
            show(error)
        }
    }

    private func commit() {
        guard !expression.isEmpty else { return }
        do {
            let engine = makeEngine()
            let value = try engine.evaluate(expression)
            let text = CalcFormat.string(value, precision: store.settings.precision)
            guard text != "错误" else {
                errorIsPending = false
                errorMessage = "无法计算"
                return
            }
            result = text
            errorMessage = ""
            errorIsPending = false
            store.add(expression: expression, value: text, mode: "science")
            feedback()
        } catch {
            show(error)
        }
    }

    private func press(_ key: Key) {
        feedback()
        switch key {
        case .digit(let s), .fn(_, let s):
            insert(s)
        case .action(let s):
            switch s {
            case "AC":
                expression = ""; selection = NSRange(location: 0, length: 0)
                result = "0"; errorMessage = ""; errorIsPending = false
            case "⌫":
                if !expression.isEmpty {
                    expression.removeLast()
                    preview()
                }
            case "±":
                if expression.isEmpty { insert("-") }
                else {
                    if expression.hasPrefix("-") { expression.removeFirst() }
                    else { expression = "-" + expression }
                    preview()
                }
            case "%":
                insert("%")
            case "÷": insert("/")
            case "×": insert("*")
            case "−": insert("-")
            case "+": insert("+")
            case "=":
                commit()
            case "SCI":
                activeDrawer = .functions
            case "M+":
                let engine = makeEngine()
                let v = (try? engine.evaluate(expression.isEmpty ? "0" : expression)) ?? .rational(0, 1)
                memory += CalcFormat.double(v)
                memoryActive = true
            case "M−":
                let engine = makeEngine()
                let v = (try? engine.evaluate(expression.isEmpty ? "0" : expression)) ?? .rational(0, 1)
                memory -= CalcFormat.double(v)
                memoryActive = true
            case "MR":
                insert(CalcFormat.real(memory))
            case "MC":
                memory = 0; memoryActive = false
            default:
                break
            }
        }
    }
}
