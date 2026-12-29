import SwiftUI

enum ScienceDrawer: String, Identifiable {
    case functions, constants, units, astro, stats, matrix, solver, radix, precision
    var id: String { rawValue }
    var title: String {
        switch self {
        case .functions: return "科学函数"
        case .constants: return "宇宙常数"
        case .units: return "单位换算"
        case .astro: return "天文尺度"
        case .stats: return "统计"
        case .matrix: return "矩阵"
        case .solver: return "方程求解"
        case .radix: return "进制与位运算"
        case .precision: return "精度与显示"
        }
    }
}

struct DrawerShell<Content: View>: View {
    let title: String
    let insert: (String) -> Void
    @ViewBuilder var content: Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                content.padding(20)
            }
            .background(WarmTheme.panel.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.light)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

// MARK: - Functions drawer

struct FunctionsDrawer: View {
    let insert: (String) -> Void
    private let groups: [(String, [String])] = [
        ("三角函数", ["sin(", "cos(", "tan(", "asin(", "acos(", "atan(", "atan2("]),
        ("双曲函数", ["sinh(", "cosh(", "tanh(", "asinh(", "acosh(", "atanh("]),
        ("指数与对数", ["ln(", "log(", "log10(", "log2(", "exp(", "sqrt(", "cbrt(", "pow("]),
        ("数论与组合", ["fact(", "nPr(", "nCr(", "gcd(", "lcm(", "mod(", "abs(", "sign("]),
        ("舍入与复数", ["floor(", "ceil(", "round(", "polar(", "arg(", "re(", "im("])
    ]
    var body: some View {
        DrawerShell(title: "科学函数", insert: insert) {
            VStack(alignment: .leading, spacing: 20) {
                Text("点选函数插入到光标处，参数写在括号内。")
                    .font(.footnote).foregroundStyle(.secondary)
                ForEach(groups, id: \.0) { title, items in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(title).font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary)
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                            ForEach(items, id: \.self) { token in
                                Button { insert(token) } label: {
                                    Text(token)
                                        .font(.system(size: 14, design: .monospaced))
                                        .frame(maxWidth: .infinity, minHeight: 40)
                                        .background(WarmTheme.digit)
                                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(WarmTheme.border, lineWidth: 1))
                                        .cornerRadius(4)
                                }
                                .buttonStyle(.plain)
                                .foregroundStyle(.primary)
                            }
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Constants drawer

struct ConstantsDrawer: View {
    let insert: (String) -> Void
    var body: some View {
        DrawerShell(title: "宇宙常数", insert: insert) {
            VStack(alignment: .leading, spacing: 12) {
                Text("以精确与物理常数算一算头顶的尺度。点选符号插入算式。")
                    .font(.footnote).foregroundStyle(.secondary)
                ForEach(CalcCatalog.constants) { c in
                    Button { insert(c.symbol) } label: {
                        HStack {
                            Text(c.symbol).font(.system(size: 16, design: .monospaced)).frame(width: 46, alignment: .leading)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(c.name).font(.system(size: 14))
                                Text(c.note.isEmpty ? "" : c.unit).font(.system(size: 11)).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(c.expression).font(.system(size: 12, design: .monospaced)).foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.primary)
                    Divider().opacity(0.3)
                }
            }
        }
    }
}

// MARK: - Unit conversion drawer

struct UnitsDrawer: View {
    let insert: (String) -> Void
    @State private var category: UnitCategory = .length
    @State private var fromSymbol = "km"
    @State private var toSymbol = "mi"
    @State private var input = "1"
    @State private var showAlert = false

    private var units: [UnitDef] { category.units }
    private var fromUnit: UnitDef { units.first { $0.symbol == fromSymbol } ?? units[0] }
    private var toUnit: UnitDef { units.first { $0.symbol == toSymbol } ?? units[1] }
    private var converted: Double? {
        guard let v = Double(input) else { return nil }
        return UnitConverter.convert(v, from: fromUnit, to: toUnit)
    }

    var body: some View {
        DrawerShell(title: "单位换算", insert: insert) {
            VStack(alignment: .leading, spacing: 16) {
                Picker("类别", selection: $category) {
                    ForEach(UnitCategory.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.menu)
                .onChange(of: category) { new in
                    let u = new.units
                    fromSymbol = u[0].symbol
                    toSymbol = u[min(1, u.count - 1)].symbol
                }
                HStack(spacing: 12) {
                    TextField("数值", text: $input)
                        .keyboardType(.decimalPad)
                        .font(.system(size: 22, design: .monospaced))
                        .textFieldStyle(.roundedBorder)
                    Picker("从", selection: $fromSymbol) {
                        ForEach(units) { Text("\($0.name) \($0.symbol)").tag($0.symbol) }
                    }.pickerStyle(.menu)
                    Picker("到", selection: $toSymbol) {
                        ForEach(units) { Text("\($0.name) \($0.symbol)").tag($0.symbol) }
                    }.pickerStyle(.menu)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("结果").font(.footnote).foregroundStyle(.secondary)
                    if let value = converted {
                        Text(CalcFormat.real(value))
                            .font(.system(size: 30, weight: .light, design: .monospaced))
                        Button("插入算式") { insert(CalcFormat.real(value)) }
                            .font(.system(size: 14))
                    } else {
                        Text("请输入有效数值").font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .padding(.top, 8)
            }
        }
    }
}

// MARK: - Astronomical scale drawer

struct AstroDrawer: View {
    let insert: (String) -> Void
    var body: some View {
        DrawerShell(title: "天文尺度", insert: insert) {
            VStack(alignment: .leading, spacing: 12) {
                Text("真实的天文数字，直接代入计算。")
                    .font(.footnote).foregroundStyle(.secondary)
                ForEach(AstroCatalog.scales) { item in
                    Button { insert(item.expression) } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text(item.name).font(.system(size: 15))
                                Spacer()
                                Text(item.expression).font(.system(size: 12, design: .monospaced)).foregroundStyle(.secondary)
                            }
                            Text(item.note + " · " + item.unit).font(.system(size: 11)).foregroundStyle(.tertiary)
                        }
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain).foregroundStyle(.primary)
                    Divider().opacity(0.3)
                }
            }
        }
    }
}

// MARK: - Statistics drawer

struct StatsDrawer: View {
    let insert: (String) -> Void
    @State private var xs = ""
    @State private var ys = ""
    @State private var useY = false
    private var summary: StatisticsSummary? {
        StatsTool.summarize(StatsTool.parse(xs), ys: useY ? StatsTool.parse(ys) : nil)
    }
    var body: some View {
        DrawerShell(title: "统计", insert: insert) {
            VStack(alignment: .leading, spacing: 14) {
                Text("输入数据，用逗号、空格或换行分隔。").font(.footnote).foregroundStyle(.secondary)
                TextField("X 数据，如 2, 4, 6, 8", text: $xs, axis: .vertical)
                    .font(.system(size: 15, design: .monospaced))
                    .textFieldStyle(.roundedBorder).lineLimit(2...5)
                Toggle("启用 Y 数据（线性回归）", isOn: $useY)
                if useY {
                    TextField("Y 数据", text: $ys, axis: .vertical)
                        .font(.system(size: 15, design: .monospaced))
                        .textFieldStyle(.roundedBorder).lineLimit(2...5)
                }
                if let s = summary {
                    VStack(alignment: .leading, spacing: 8) {
                        statRow("样本数 n", CalcFormat.real(Double(s.count)))
                        statRow("总和 Σx", CalcFormat.real(s.sum))
                        statRow("均值 x̄", CalcFormat.real(s.mean))
                        statRow("最小值 / 最大值", CalcFormat.real(s.min) + " / " + CalcFormat.real(s.max))
                        statRow("样本标准差", CalcFormat.real(s.sampleSD))
                        statRow("总体标准差", CalcFormat.real(s.populationSD))
                        if let slope = s.slope, let intercept = s.intercept {
                            Divider().opacity(0.3)
                            statRow("回归斜率", CalcFormat.real(slope))
                            statRow("回归截距", CalcFormat.real(intercept))
                            if let r = s.correlation { statRow("相关系数 r", CalcFormat.real(r)) }
                        }
                        Button("插入均值") { insert(CalcFormat.real(s.mean)) }
                            .font(.system(size: 14))
                    }
                    .padding(.top, 6)
                } else {
                    Text("尚无有效数据").font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
    }

    private func statRow(_ label: String, _ value: String) -> some View {
        HStack { Text(label).font(.system(size: 13)).foregroundStyle(.secondary); Spacer()
            Text(value).font(.system(size: 14, design: .monospaced)) }
    }
}

// MARK: - Matrix drawer

struct MatrixDrawer: View {
    let insert: (String) -> Void
    @State private var size = 2
    @State private var a = MatrixDrawer.blank(2)
    @State private var b = MatrixDrawer.blank(2)
    @State private var operation = "行列式"
    @State private var message = ""

    static func blank(_ n: Int) -> [[String]] { Array(repeating: Array(repeating: "0", count: n), count: n) }

    private func parse(_ grid: [[String]]) -> [[Double]]? {
        guard grid.count == size, grid.allSatisfy({ $0.count == size }) else { return nil }
        var out: [[Double]] = []
        for row in grid {
            var r: [Double] = []
            for cell in row { guard let v = Double(cell) else { return nil }; r.append(v) }
            out.append(r)
        }
        return out
    }

    private func compute() {
        guard let ma = parse(a) else { message = "请输入有效数字"; return }
        do {
            switch operation {
            case "行列式":
                message = "det(A) = " + CalcFormat.real(try MatrixTool.determinant(ma))
            case "转置":
                var t = Array(repeating: Array(repeating: 0.0, count: size), count: size)
                for i in 0..<size { for j in 0..<size { t[j][i] = ma[i][j] } }
                message = "Aᵀ =\n" + MatrixTool.format(t)
            case "求逆":
                message = "A⁻¹ =\n" + MatrixTool.format(try MatrixTool.inverse(ma))
            default:
                guard let mb = parse(b) else { message = "请输入矩阵 B 的有效数字"; return }
                message = "A × B =\n" + MatrixTool.format(try MatrixTool.multiply(ma, mb))
            }
        } catch { message = error.localizedDescription }
    }

    var body: some View {
        DrawerShell(title: "矩阵", insert: insert) {
            VStack(alignment: .leading, spacing: 14) {
                Picker("阶数", selection: $size) {
                    Text("2 × 2").tag(2); Text("3 × 3").tag(3)
                }.pickerStyle(.segmented)
                .onChange(of: size) { n in a = Self.blank(n); b = Self.blank(n); message = "" }
                Picker("运算", selection: $operation) {
                    ForEach(["行列式", "转置", "求逆", "A × B"], id: \.self) { Text($0).tag($0) }
                }.pickerStyle(.menu)
                matrixGrid("A", $a)
                if operation == "A × B" { matrixGrid("B", $b) }
                Button("计算") { compute() }
                    .frame(maxWidth: .infinity, minHeight: 40)
                    .background(WarmTheme.sci).foregroundStyle(WarmTheme.ink).cornerRadius(4)
                if !message.isEmpty {
                    Text(message)
                        .font(.system(size: 14, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12).background(WarmTheme.display).cornerRadius(4)
                }
            }
        }
    }

    private func matrixGrid(_ label: String, _ grid: Binding<[[String]]>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("矩阵 " + label).font(.footnote).foregroundStyle(.secondary)
            ForEach(0..<size, id: \.self) { i in
                HStack(spacing: 6) {
                    ForEach(0..<size, id: \.self) { j in
                        TextField("0", text: grid[i][j])
                            .keyboardType(.numbersAndPunctuation)
                            .font(.system(size: 14, design: .monospaced))
                            .multilineTextAlignment(.center)
                            .textFieldStyle(.roundedBorder)
                    }
                }
            }
        }
    }
}

// MARK: - Equation solver drawer

struct SolverDrawer: View {
    let insert: (String) -> Void
    @State private var a = "1"
    @State private var b = "-3"
    @State private var c = "2"
    @State private var result = ""

    var body: some View {
        DrawerShell(title: "方程求解", insert: insert) {
            VStack(alignment: .leading, spacing: 14) {
                Text("求解 ax² + bx + c = 0（a 为 0 时按一次方程处理，支持复数根）。")
                    .font(.footnote).foregroundStyle(.secondary)
                HStack(spacing: 8) {
                    solverField("a", $a); solverField("b", $b); solverField("c", $c)
                }
                Button("求解") {
                    result = SolverTool.quadratic(
                        a: Double(a) ?? 0, b: Double(b) ?? 0, c: Double(c) ?? 0
                    )
                }
                .frame(maxWidth: .infinity, minHeight: 40)
                .background(WarmTheme.sci).foregroundStyle(WarmTheme.ink).cornerRadius(4)
                if !result.isEmpty {
                    Text(result)
                        .font(.system(size: 16, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12).background(WarmTheme.display).cornerRadius(4)
                }
            }
        }
    }

    private func solverField(_ label: String, _ text: Binding<String>) -> some View {
        VStack(spacing: 4) {
            Text(label).font(.footnote).foregroundStyle(.secondary)
            TextField("0", text: text)
                .keyboardType(.numbersAndPunctuation)
                .font(.system(size: 16, design: .monospaced))
                .multilineTextAlignment(.center)
                .textFieldStyle(.roundedBorder)
        }
    }
}

// MARK: - Radix & bitwise drawer

struct RadixDrawer: View {
    let insert: (String) -> Void
    @State private var input = "42"
    @State private var operand = "15"
    @State private var bitOp = "AND"
    private var value: Int64? {
        let s = input.trimmingCharacters(in: .whitespaces)
        let radix: Int
        if s.lowercased().hasPrefix("0x") { radix = 16 }
        else if s.lowercased().hasPrefix("0b") { radix = 2 }
        else if s.lowercased().hasPrefix("0o") { radix = 8 }
        else { radix = 10 }
        let body = radix == 10 ? s : String(s.dropFirst(2))
        return Int64(body, radix: radix)
    }
    private var bitResult: String {
        guard let a = value, let b = Int64(operand) else { return "—" }
        switch bitOp {
        case "AND": return String(a & b)
        case "OR": return String(a | b)
        case "XOR": return String(a ^ b)
        case "<<": return b >= 0 && b < 64 ? String(a << b) : "移位越界"
        default: return b >= 0 && b < 64 ? String(a >> b) : "移位越界"
        }
    }

    var body: some View {
        DrawerShell(title: "进制与位运算", insert: insert) {
            VStack(alignment: .leading, spacing: 14) {
                Text("输入十进制整数，或 0x / 0b / 0o 前缀。")
                    .font(.footnote).foregroundStyle(.secondary)
                TextField("整数", text: $input)
                    .keyboardType(.numbersAndPunctuation)
                    .font(.system(size: 20, design: .monospaced))
                    .textFieldStyle(.roundedBorder)
                if let v = value {
                    VStack(alignment: .leading, spacing: 8) {
                        radixRow("DEC", String(v))
                        radixRow("HEX", String(v, radix: 16).uppercased())
                        radixRow("OCT", String(v, radix: 8))
                        radixRow("BIN", String(v, radix: 2))
                    }
                    .padding(12).background(WarmTheme.display).cornerRadius(4)
                } else {
                    Text("请输入有效整数（64 位范围）").font(.footnote).foregroundStyle(.secondary)
                }
                Divider().opacity(0.3)
                Text("位运算").font(.footnote).foregroundStyle(.secondary)
                HStack(spacing: 8) {
                    Picker("", selection: $bitOp) {
                        ForEach(["AND", "OR", "XOR", "<<", ">>"], id: \.self) { Text($0).tag($0) }
                    }.pickerStyle(.menu).frame(width: 96)
                    TextField("操作数", text: $operand)
                        .keyboardType(.numbersAndPunctuation)
                        .font(.system(size: 16, design: .monospaced))
                        .textFieldStyle(.roundedBorder)
                }
                HStack {
                    Text("= " + bitResult).font(.system(size: 18, design: .monospaced))
                    Spacer()
                    Button("插入结果") { insert(bitResult) }.font(.system(size: 14))
                }
            }
        }
    }

    private func radixRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(.system(size: 12, design: .monospaced)).foregroundStyle(.secondary).frame(width: 36, alignment: .leading)
            Text(value).font(.system(size: 14, design: .monospaced)).textSelection(.enabled)
            Spacer()
        }
    }
}
