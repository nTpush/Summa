import Foundation

// MARK: - Cosmological & physical constants

struct ScienceConstant: Identifiable {
    let symbol: String
    let name: String
    let expression: String
    let unit: String
    let note: String
    init(symbol: String, name: String, expression: String, unit: String, note: String = "") {
        self.symbol = symbol; self.name = name; self.expression = expression
        self.unit = unit; self.note = note
    }
    var id: String { symbol }
}

enum CalcCatalog {
    static let constants: [ScienceConstant] = [
        ScienceConstant(symbol: "c", name: "真空光速", expression: "299792458", unit: "m/s"),
        ScienceConstant(symbol: "G", name: "万有引力常数", expression: "6.67430e-11", unit: "m³·kg⁻¹·s⁻²"),
        ScienceConstant(symbol: "h", name: "普朗克常数", expression: "6.62607015e-34", unit: "J·s"),
        ScienceConstant(symbol: "k", name: "玻尔兹曼常数", expression: "1.380649e-23", unit: "J/K"),
        ScienceConstant(symbol: "na", name: "阿伏伽德罗常数", expression: "6.02214076e23", unit: "mol⁻¹"),
        ScienceConstant(symbol: "h0", name: "哈勃常数", expression: "67.4", unit: "km·s⁻¹·Mpc⁻¹"),
        ScienceConstant(symbol: "g0", name: "地表重力加速度", expression: "9.80665", unit: "m/s²"),
        ScienceConstant(symbol: "me", name: "电子质量", expression: "9.1093837015e-31", unit: "kg"),
        ScienceConstant(symbol: "mp", name: "质子质量", expression: "1.67262192369e-27", unit: "kg"),
        ScienceConstant(symbol: "e0", name: "元电荷", expression: "1.602176634e-19", unit: "C"),
        ScienceConstant(symbol: "ly", name: "一光年", expression: "9.4607304725808e12", unit: "km"),
        ScienceConstant(symbol: "au", name: "天文单位", expression: "149597870.7", unit: "km"),
        ScienceConstant(symbol: "pc", name: "一秒差距", expression: "3.0856775814913673e13", unit: "km"),
        ScienceConstant(symbol: "sigma", name: "斯特藩–玻尔兹曼常数", expression: "5.670374419e-8", unit: "W·m⁻²·K⁻⁴")
    ]

    static var constantMap: [String: String] {
        var map: [String: String] = [:]
        for c in constants { map[c.symbol.lowercased()] = c.expression }
        return map
    }

    static let scientificFunctions: [String] = [
        "sin", "cos", "tan", "asin", "acos", "atan",
        "sinh", "cosh", "tanh", "asinh", "acosh", "atanh",
        "ln", "log", "log10", "log2", "exp", "sqrt", "cbrt",
        "abs", "floor", "ceil", "round", "sign", "fact", "sq", "inv",
        "npr", "ncr", "gcd", "lcm", "pow", "mod", "atan2", "polar", "arg", "re", "im"
    ]

    static let quickFunctions: [(String, String)] = [
        ("sin", "sin"), ("cos", "cos"), ("tan", "tan"),
        ("ln", "ln"), ("log", "log"), ("√", "√("),
        ("x²", "²"), ("xʸ", "^"), ("x!", "!"),
        ("nPr", "nPr("), ("nCr", "nCr("), ("|x|", "abs(")
    ]
}

// MARK: - Unit conversion

enum UnitCategory: String, CaseIterable {
    case length = "长度"
    case mass = "质量"
    case temperature = "温度"
    case time = "时间"
    case data = "数据"
    case angle = "角度"
    case area = "面积"
    case volume = "体积"
    case speed = "速度"
    case energy = "能量"
    case pressure = "压强"

    var units: [UnitDef] {
        switch self {
        case .length: return [
            UnitDef("千米", "km", 1000), UnitDef("米", "m", 1), UnitDef("厘米", "cm", 0.01),
            UnitDef("毫米", "mm", 0.001), UnitDef("英里", "mi", 1609.344),
            UnitDef("英尺", "ft", 0.3048), UnitDef("英寸", "in", 0.0254),
            UnitDef("海里", "nmi", 1852)
        ]
        case .mass: return [
            UnitDef("千克", "kg", 1), UnitDef("克", "g", 0.001), UnitDef("吨", "t", 1000),
            UnitDef("磅", "lb", 0.45359237), UnitDef("盎司", "oz", 0.028349523125)
        ]
        case .temperature: return [
            UnitDef("摄氏度", "°C", 1, 273.15), UnitDef("开尔文", "K", 1, 0),
            UnitDef("华氏度", "°F", 5.0 / 9.0, 459.67)
        ]
        case .time: return [
            UnitDef("秒", "s", 1), UnitDef("分钟", "min", 60), UnitDef("小时", "h", 3600),
            UnitDef("天", "d", 86400), UnitDef("年", "yr", 31557600)
        ]
        case .data: return [
            UnitDef("字节", "B", 1), UnitDef("千字节", "KB", 1000), UnitDef("兆字节", "MB", 1e6),
            UnitDef("吉字节", "GB", 1e9), UnitDef("太字节", "TB", 1e12),
            UnitDef("Kib", "KiB", 1024), UnitDef("Mib", "MiB", 1048576), UnitDef("Gib", "GiB", 1073741824)
        ]
        case .angle: return [
            UnitDef("度", "°", 1), UnitDef("弧度", "rad", 180 / .pi), UnitDef("梯度", "gon", 0.9)
        ]
        case .area: return [
            UnitDef("平方米", "m²", 1), UnitDef("平方千米", "km²", 1e6),
            UnitDef("公顷", "ha", 10000), UnitDef("亩", "亩", 2000.0 / 3.0),
            UnitDef("平方英尺", "ft²", 0.09290304)
        ]
        case .volume: return [
            UnitDef("升", "L", 1), UnitDef("立方米", "m³", 1000),
            UnitDef("毫升", "mL", 0.001), UnitDef("加仑(美)", "gal", 3.785411784)
        ]
        case .speed: return [
            UnitDef("米/秒", "m/s", 1), UnitDef("千米/时", "km/h", 1.0 / 3.6),
            UnitDef("英里/时", "mph", 0.44704), UnitDef("节", "kn", 0.514444)
        ]
        case .energy: return [
            UnitDef("焦耳", "J", 1), UnitDef("千焦", "kJ", 1000),
            UnitDef("卡路里", "cal", 4.184), UnitDef("千瓦时", "kWh", 3.6e6),
            UnitDef("电子伏", "eV", 1.602176634e-19)
        ]
        case .pressure: return [
            UnitDef("帕", "Pa", 1), UnitDef("千帕", "kPa", 1000),
            UnitDef("标准大气压", "atm", 101325), UnitDef("毫米汞柱", "mmHg", 133.322387415),
            UnitDef("巴", "bar", 1e5)
        ]
        }
    }
}

struct UnitDef: Identifiable {
    let name: String
    let symbol: String
    let factor: Double
    let offset: Double
    init(_ name: String, _ symbol: String, _ factor: Double, _ offset: Double = 0) {
        self.name = name; self.symbol = symbol; self.factor = factor; self.offset = offset
    }
    var id: String { symbol }
}

enum UnitConverter {
    static func convert(_ value: Double, from: UnitDef, to: UnitDef) -> Double {
        let base = (value + from.offset) * from.factor
        return base / to.factor - to.offset
    }
}

// MARK: - Astronomical scale conversion

struct AstroScale: Identifiable {
    let name: String
    let expression: String   // expression in km or kg or m
    let unit: String
    let note: String
    var id: String { name }
}

enum AstroCatalog {
    static let scales: [AstroScale] = [
        AstroScale(name: "一光年", expression: "9.4607304725808e12", unit: "km", note: "光在儒略年里走过的距离"),
        AstroScale(name: "一天文单位", expression: "149597870.7", unit: "km", note: "地球到太阳的平均距离"),
        AstroScale(name: "一秒差距", expression: "3.0856775814913673e13", unit: "km", note: "约 3.26 光年"),
        AstroScale(name: "一光秒", expression: "299792.458", unit: "km", note: "光走一秒"),
        AstroScale(name: "地球质量", expression: "5.9722e24", unit: "kg", note: "5.97 × 10²⁴ kg"),
        AstroScale(name: "太阳质量", expression: "1.98847e30", unit: "kg", note: "约 33 万倍地球质量"),
        AstroScale(name: "可观测宇宙直径", expression: "8.8e26", unit: "m", note: "约 930 亿光年"),
        AstroScale(name: "银河系直径", expression: "1e21", unit: "m", note: "约 10 万光年")
    ]
}

// MARK: - Statistics

struct StatisticsSummary {
    let count: Int
    let sum: Double
    let mean: Double
    let min: Double
    let max: Double
    let sampleSD: Double
    let populationSD: Double
    let slope: Double?
    let intercept: Double?
    let correlation: Double?
}

enum StatsTool {
    static func parse(_ text: String) -> [Double] {
        let separators = CharacterSet(charactersIn: ",;，；\n\t ").union(.whitespaces)
        return text.components(separatedBy: separators).compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
    }

    static func summarize(_ xs: [Double], ys: [Double]? = nil) -> StatisticsSummary? {
        guard !xs.isEmpty else { return nil }
        let n = xs.count, sum = xs.reduce(0, +), mean = sum / Double(n)
        let min = xs.min()!, max = xs.max()!
        let ss = xs.reduce(0) { $0 + ($1 - mean) * ($1 - mean) }
        let sampleSD = n > 1 ? sqrt(ss / Double(n - 1)) : 0
        let popSD = sqrt(ss / Double(n))
        var slope: Double?, intercept: Double?, corr: Double?
        if let ys, ys.count == n, n > 1 {
            let my = ys.reduce(0, +) / Double(n)
            let sxx = xs.reduce(0) { $0 + ($1 - mean) * ($1 - mean) }
            let syy = ys.reduce(0) { $0 + ($1 - my) * ($1 - my) }
            let sxy = zip(xs, ys).reduce(0) { $0 + ($1.0 - mean) * ($1.1 - my) }
            if sxx != 0 {
                let b = sxy / sxx
                slope = b
                intercept = my - b * mean
                if syy != 0 { corr = sxy / sqrt(sxx * syy) }
            }
        }
        return StatisticsSummary(count: n, sum: sum, mean: mean, min: min, max: max,
                                 sampleSD: sampleSD, populationSD: popSD,
                                 slope: slope, intercept: intercept, correlation: corr)
    }
}

// MARK: - Matrix operations (2x2 / 3x3)

enum MatrixTool {
    static func determinant(_ m: [[Double]]) throws -> Double {
        guard (m.count == 2 || m.count == 3), m.allSatisfy({ $0.count == m.count }) else {
            throw CalcError.math("矩阵需为 2×2 或 3×3")
        }
        if m.count == 2 { return m[0][0] * m[1][1] - m[0][1] * m[1][0] }
        return m[0][0] * (m[1][1] * m[2][2] - m[1][2] * m[2][1])
            - m[0][1] * (m[1][0] * m[2][2] - m[1][2] * m[2][0])
            + m[0][2] * (m[1][0] * m[2][1] - m[1][1] * m[2][0])
    }

    static func inverse(_ m: [[Double]]) throws -> [[Double]] {
        let det = try determinant(m)
        guard abs(det) > 1e-15 else { throw CalcError.math("矩阵不可逆（行列式为零）") }
        let n = m.count
        if n == 2 {
            return [[m[1][1] / det, -m[0][1] / det], [-m[1][0] / det, m[0][0] / det]]
        }
        let c00 = m[1][1] * m[2][2] - m[1][2] * m[2][1]
        let c01 = -(m[1][0] * m[2][2] - m[1][2] * m[2][0])
        let c02 = m[1][0] * m[2][1] - m[1][1] * m[2][0]
        let c10 = -(m[0][1] * m[2][2] - m[0][2] * m[2][1])
        let c11 = m[0][0] * m[2][2] - m[0][2] * m[2][0]
        let c12 = -(m[0][0] * m[2][1] - m[0][1] * m[2][0])
        let c20 = m[0][1] * m[1][2] - m[0][2] * m[1][1]
        let c21 = -(m[0][0] * m[1][2] - m[0][2] * m[1][0])
        let c22 = m[0][0] * m[1][1] - m[0][1] * m[1][0]
        // adjugate = transpose of cofactor matrix
        return [[c00, c10, c20], [c01, c11, c21], [c02, c12, c22]].map { row in row.map { $0 / det } }
    }

    static func multiply(_ a: [[Double]], _ b: [[Double]]) throws -> [[Double]] {
        guard a.count == b.count, a.allSatisfy({ $0.count == a.count }), b.allSatisfy({ $0.count == b.count }) else {
            throw CalcError.math("矩阵乘法要求同为 2×2 或 3×3")
        }
        let n = a.count
        var result = Array(repeating: Array(repeating: 0.0, count: n), count: n)
        for i in 0..<n { for j in 0..<n { for k in 0..<n { result[i][j] += a[i][k] * b[k][j] } } }
        return result
    }

    static func format(_ m: [[Double]]) -> String {
        m.map { row in "[ " + row.map { CalcFormat.real($0) }.joined(separator: "  ") + " ]" }
            .joined(separator: "\n")
    }
}

// MARK: - Equation solver

enum SolverTool {
    static func quadratic(a: Double, b: Double, c: Double) -> String {
        if abs(a) < 1e-15 {
            if abs(b) < 1e-15 { return c == 0 ? "任意实数" : "无解" }
            return "x = " + CalcFormat.real(-c / b)
        }
        let disc = b * b - 4 * a * c
        if disc >= 0 {
            let s = sqrt(disc)
            if abs(disc) < 1e-14 { return "x = " + CalcFormat.real(-b / (2 * a)) }
            let x1 = (-b + s) / (2 * a), x2 = (-b - s) / (2 * a)
            return "x₁ = " + CalcFormat.real(x1) + "\nx₂ = " + CalcFormat.real(x2)
        }
        let re = -b / (2 * a), im = sqrt(-disc) / (2 * abs(a))
        return "x₁ = " + CalcFormat.real(re) + " + " + CalcFormat.real(im) + "i"
            + "\nx₂ = " + CalcFormat.real(re) + " − " + CalcFormat.real(im) + "i"
    }
}
