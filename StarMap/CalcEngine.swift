import Foundation

// MARK: - Complex number

struct Complex: Equatable {
    var re: Double
    var im: Double
    init(_ re: Double, _ im: Double = 0) { self.re = re; self.im = im }
    var modulus: Double { hypot(re, im) }
    var argument: Double { atan2(im, re) }
    static func + (a: Complex, b: Complex) -> Complex { Complex(a.re + b.re, a.im + b.im) }
    static func - (a: Complex, b: Complex) -> Complex { Complex(a.re - b.re, a.im - b.im) }
    static func * (a: Complex, b: Complex) -> Complex {
        Complex(a.re * b.re - a.im * b.im, a.re * b.im + a.im * b.re)
    }
    static func / (a: Complex, b: Complex) -> Complex {
        let d = b.re * b.re + b.im * b.im
        guard d != 0 else { return Complex(.nan, .nan) }
        return Complex((a.re * b.re + a.im * b.im) / d, (a.im * b.re - a.re * b.im) / d)
    }
    func pow(_ n: Complex) -> Complex {
        if im == 0 && n.im == 0 && re > 0 {
            return Complex(Foundation.pow(re, n.re))
        }
        if im == 0 && n.im == 0 && re < 0 && n.re == Foundation.floor(n.re) {
            let r = Foundation.pow(-re, n.re)
            return Complex(Int(n.re) % 2 != 0 ? -r : r)
        }
        let r = Foundation.pow(modulus, n.re) * exp(-n.im * argument)
        let theta = n.re * argument + n.im * log(modulus)
        return Complex(r * cos(theta), r * sin(theta))
    }
    var description: String {
        if im == 0 || !im.isFinite { return CalcFormat.real(re) }
        let a = CalcFormat.real(re)
        let b = abs(im) == 1 ? "" : CalcFormat.real(abs(im))
        if re == 0 { return (im < 0 ? "−" : "") + b + "i" }
        return a + (im < 0 ? " − " : " + ") + b + "i"
    }
}

// MARK: - Value & formatting

enum CalcValue {
    case rational(Int64, Int64)
    case decimal(Decimal)
    case real(Double)
    case complex(Complex)
}

enum CalcFormat {
    static func real(_ d: Double, precision: PrecisionMode = .standard) -> String {
        if !d.isFinite { return "错误" }
        if d == 0 { return "0" }
        let text: String
        if precision == .high {
            text = String(format: "%.28g", d)
        } else {
            text = String(format: "%.15g", d)
        }
        return clean(text)
    }

    static func clean(_ text: String) -> String {
        var s = text.replacingOccurrences(of: "e+", with: "e")
        if s.contains("e") {
            let parts = s.split(separator: "e", maxSplits: 1)
            let mantissa = parts[0].contains(".") ? parts[0].replacingOccurrences(of: "0+$", with: "", options: .regularExpression).replacingOccurrences(of: "\\.$", with: "", options: .regularExpression) : String(parts[0])
            let exp = Int(parts[1]) ?? 0
            return mantissa + "e" + String(exp)
        }
        if s.contains(".") {
            s = s.replacingOccurrences(of: "0+$", with: "", options: .regularExpression)
            s = s.replacingOccurrences(of: "\\.$", with: "", options: .regularExpression)
        }
        return s
    }

    static func decimal(_ d: Decimal) -> String {
        if d.isNaN { return "错误" }
        var s = withUnsafePointer(to: d) { NSDecimalString($0, Locale(identifier: "en_US_POSIX")) }
        if s.contains(".") {
            s = s.replacingOccurrences(of: "0+$", with: "", options: .regularExpression)
            s = s.replacingOccurrences(of: "\\.$", with: "", options: .regularExpression)
        }
        return s
    }

    private static func terminatingDecimal(_ p: Int64, _ q: Int64) -> String? {
        var d = q
        while d % 2 == 0 { d /= 2 }
        while d % 5 == 0 { d /= 5 }
        guard d == 1 else { return nil }
        let s = decimal(Decimal(p) / Decimal(q))
        if let dot = s.firstIndex(of: "."),
           s.distance(from: s.index(after: dot), to: s.endIndex) > 6 { return nil }
        return s
    }

    static func string(_ v: CalcValue, precision: PrecisionMode) -> String {
        switch v {
        case .rational(let p, let q):
            if q == 1 { return String(p) }
            // 分子或分母较大时，若能精确写成小数就直接显示，避免 2001/10 这类难读结果
            if abs(p) >= 1000 || q > 100, let t = terminatingDecimal(p, q) { return t }
            return String(p) + "/" + String(q)
        case .decimal(let d):
            return decimal(d)
        case .real(let d):
            return real(d, precision: precision)
        case .complex(let c):
            return c.description
        }
    }

    static func double(_ v: CalcValue) -> Double {
        switch v {
        case .rational(let p, let q): return Double(p) / Double(q)
        case .decimal(let d): return NSDecimalNumber(decimal: d).doubleValue
        case .real(let d): return d
        case .complex: return .nan
        }
    }
}

// MARK: - Errors

enum CalcError: Error, CustomStringConvertible, LocalizedError {
    case syntax(String)
    case math(String)
    var description: String {
        switch self {
        case .syntax(let s), .math(let s): return s
        }
    }
    // 让 localizedDescription 直接给出中文原因，而不是「未能完成操作。(StarMap.CalcError 错误 0。)」
    var errorDescription: String? { description }
}

// MARK: - Tokenizer

private enum Token: Equatable {
    case number(String)
    case ident(String)
    case op(String)
    case lparen, rparen, comma, eof
}

private func tokenize(_ source: String) throws -> [Token] {
    let s = Array(source.replacingOccurrences(of: "−", with: "-")
        .replacingOccurrences(of: "×", with: "*")
        .replacingOccurrences(of: "÷", with: "/")
        .replacingOccurrences(of: "π", with: "pi")
        .replacingOccurrences(of: "τ", with: "tau"))
    var tokens: [Token] = []
    var i = 0
    let isDigit: (Character) -> Bool = { $0.isNumber }
    let isLetter: (Character) -> Bool = { $0.isLetter && !$0.isNumber }
    let isIdent: (Character) -> Bool = { $0.isLetter || $0.isNumber || $0 == "_" }

    while i < s.count {
        let c = s[i]
        if c.isWhitespace { i += 1; continue }
        if isDigit(c) || (c == "." && i + 1 < s.count && isDigit(s[i + 1])) {
            var num = ""
            while i < s.count && (isDigit(s[i]) || s[i] == ".") { num.append(s[i]); i += 1 }
            if i < s.count && (s[i] == "e" || s[i] == "E") {
                var j = i + 1
                if j < s.count && (s[j] == "+" || s[j] == "-") { j += 1 }
                if j < s.count && isDigit(s[j]) {
                    num.append(s[i]); i += 1
                    if s[i - 1] == "+" || s[i - 1] == "-" { num.append(s[i]); i += 1 }
                    while i < s.count && isDigit(s[i]) { num.append(s[i]); i += 1 }
                }
            }
            tokens.append(.number(num))
            continue
        }
        if isLetter(c) {
            var id = ""
            while i < s.count && isIdent(s[i]) { id.append(s[i]); i += 1 }
            tokens.append(.ident(id.lowercased()))
            continue
        }
        switch c {
        case "(": tokens.append(.lparen); i += 1
        case ")": tokens.append(.rparen); i += 1
        case ",": tokens.append(.comma); i += 1
        case "+", "-", "*", "/", "^", "%", "!", "&", "|", "~", "<", ">":
            var op = String(c)
            i += 1
            if (c == "<" || c == ">") && i < s.count && s[i] == c {
                op.append(s[i]); i += 1
            }
            tokens.append(.op(op))
        default:
            throw CalcError.syntax("无法识别的字符「\(c)」")
        }
    }
    tokens.append(.eof)
    return tokens
}

// MARK: - Parser & Evaluator

final class CalcEngine {
    let angleMode: AngleMode
    let precision: PrecisionMode
    let constants: [String: String]
    var answer: String = "0"

    private var tokens: [Token] = []
    private var pos = 0

    init(angleMode: AngleMode, precision: PrecisionMode, constants: [String: String], answer: String = "0") {
        self.angleMode = angleMode
        self.precision = precision
        self.constants = constants
        self.answer = answer
    }

    func evaluate(_ expression: String) throws -> CalcValue {
        tokens = try tokenize(expression)
        pos = 0
        guard tokens.first != .eof else { return .rational(0, 1) }
        let result = try parseExpression()
        guard peek() == .eof else { throw CalcError.syntax("表达式有多余内容") }
        return result
    }

    private func peek() -> Token { tokens[pos] }
    @discardableResult private func next() -> Token { let t = tokens[pos]; if pos < tokens.count - 1 { pos += 1 }; return t }
    private func match(_ t: Token) -> Bool { if peek() == t { next(); return true }; return false }
    private func matchOp(_ op: String) -> Bool { if peek() == .op(op) { next(); return true }; return false }
    private func startsFactor() -> Bool {
        switch peek() {
        case .number, .ident, .lparen: return true
        default: return false
        }
    }

    private func parseExpression() throws -> CalcValue {
        var value = try parseBitOr()
        while true {
            if matchOp("+") { value = try add(value, parseBitOr()) }
            else if matchOp("-") { value = try sub(value, parseBitOr()) }
            else { return value }
        }
    }

    private func parseBitOr() throws -> CalcValue {
        var value = try parseBitAnd()
        while matchOp("|") { value = try bitwise(value, try parseBitAnd(), .or) }
        return value
    }

    private func parseBitAnd() throws -> CalcValue {
        var value = try parseShift()
        while matchOp("&") { value = try bitwise(value, try parseShift(), .and) }
        return value
    }

    private func parseShift() throws -> CalcValue {
        var value = try parseTerm()
        while true {
            if matchOp("<<") { value = try shift(value, try parseTerm(), left: true) }
            else if matchOp(">>") { value = try shift(value, try parseTerm(), left: false) }
            else { return value }
        }
    }

    private func parseTerm() throws -> CalcValue {
        var value = try parseUnary()
        while true {
            if matchOp("*") { value = try mul(value, parseUnary()) }
            else if matchOp("/") { value = try div(value, parseUnary()) }
            else if startsFactor() { value = try mul(value, parseUnary()) }
            else { return value }
        }
    }

    private func parseUnary() throws -> CalcValue {
        if matchOp("+") { return try parseUnary() }
        if matchOp("-") { return try neg(parseUnary()) }
        if matchOp("~") { return try bitwiseNot(parseUnary()) }
        return try parsePower()
    }

    private func parsePower() throws -> CalcValue {
        let base = try parsePostfix()
        if matchOp("^") {
            let exponent = try parseUnary()
            return try power(base, exponent)
        }
        return base
    }

    private func parsePostfix() throws -> CalcValue {
        var value = try parsePrimary()
        while true {
            if matchOp("!") { value = try factorial(value) }
            else if matchOp("%") { value = try div(value, .rational(100, 1)) }
            else { return value }
        }
    }

    private func parsePrimary() throws -> CalcValue {
        switch peek() {
        case .number(let text):
            next()
            if precision == .high, let dec = Decimal(string: text) {
                return .decimal(dec)
            }
            // Rational path for plain integers and short decimals: keeps 1/3 + 1/6 exact.
            if !text.contains("e") && !text.contains("E") {
                let parts = text.split(separator: ".", maxSplits: 1)
                let intPart = String(parts[0])
                let fracPart = parts.count > 1 ? String(parts[1]) : ""
                if fracPart.count <= 12, let p = Int64(intPart + fracPart) {
                    let q = Int64(pow(10, Double(fracPart.count)))
                    return try makeRat(p, q)
                }
            }
            if let d = Double(text) {
                return .real(d)
            }
            throw CalcError.syntax("数字格式错误：\(text)")
        case .lparen:
            next()
            let v = try parseExpression()
            guard match(.rparen) else { throw CalcError.syntax("缺少右括号") }
            return v
        case .ident(let name):
            next()
            if match(.lparen) {
                var args: [CalcValue] = []
                if peek() != .rparen {
                    args.append(try parseExpression())
                    while match(.comma) { args.append(try parseExpression()) }
                }
                guard match(.rparen) else { throw CalcError.syntax("缺少右括号") }
                return try callFunction(name, args)
            }
            return try constant(name)
        default:
            throw CalcError.syntax("表达式不完整")
        }
    }

    // MARK: Constants

    private func evaluateSubexpression(_ text: String) throws -> CalcValue {
        let savedTokens = tokens, savedPos = pos
        defer { tokens = savedTokens; pos = savedPos }
        tokens = try tokenize(text)
        pos = 0
        return try parseExpression()
    }

    private func constant(_ name: String) throws -> CalcValue {
        switch name {
        case "pi", "π": return precision == .high ? .decimal(Decimal(string: "3.141592653589793238462643383279")!) : .real(.pi)
        case "e": return precision == .high ? .decimal(Decimal(string: "2.718281828459045235360287471352")!) : .real(exp(1))
        case "tau": return try mul(constant("pi"), .rational(2, 1))
        case "ans": return try evaluateSubexpression(answer)
        case "i": return .complex(Complex(0, 1))
        default:
            guard let raw = constants[name] else { throw CalcError.syntax("未知常量「\(name)」") }
            return try evaluateSubexpression(raw)
        }
    }

    // MARK: Functions

    private func callFunction(_ name: String, _ args: [CalcValue]) throws -> CalcValue {
        guard !args.isEmpty else { throw CalcError.syntax("函数 \(name) 缺少参数") }
        let x = CalcFormat.double(args[0])
        let toRad: (Double) -> Double = { self.angleMode == .deg ? $0 * .pi / 180 : $0 }
        let fromRad: (Double) -> Double = { self.angleMode == .deg ? $0 * 180 / .pi : $0 }

        switch name {
        case "sin": return .real(sin(toRad(x)))
        case "cos": return .real(cos(toRad(x)))
        case "tan": return .real(tan(toRad(x)))
        case "asin": return .real(fromRad(asin(x)))
        case "acos": return .real(fromRad(acos(x)))
        case "atan": return .real(fromRad(atan(x)))
        case "sinh": return .real(sinh(x))
        case "cosh": return .real(cosh(x))
        case "tanh": return .real(tanh(x))
        case "asinh": return .real(asinh(x))
        case "acosh": return .real(acosh(x))
        case "atanh": return .real(atanh(x))
        case "ln", "log": return .real(log(x))
        case "log10": return .real(log10(x))
        case "log2": return .real(log2(x))
        case "exp": return .real(exp(x))
        case "sqrt":
            if x < 0 { return .complex(Complex(0, sqrt(-x))) }
            if case .decimal(let d) = args[0], d >= 0 { return .decimal(sqrtDecimal(d)) }
            return .real(sqrt(x))
        case "cbrt": return .real(x < 0 ? -pow(-x, 1.0 / 3.0) : pow(x, 1.0 / 3.0))
        case "abs":
            if case .complex(let c) = args[0] { return .real(c.modulus) }
            return .real(abs(x))
        case "floor": return .real(floor(x))
        case "ceil": return .real(ceil(x))
        case "round": return .real(round(x))
        case "sign": return .real(x < 0 ? -1 : x > 0 ? 1 : 0)
        case "fact", "factorial": return try factorial(args[0])
        case "sq": return try mul(args[0], args[0])
        case "inv": return try div(.rational(1, 1), args[0])
        case "deg": return .real(x * 180 / .pi)
        case "rad": return .real(x * .pi / 180)
        case "re":
            if case .complex(let c) = args[0] { return .real(c.re) }
            return args[0]
        case "im":
            if case .complex(let c) = args[0] { return .real(c.im) }
            return .rational(0, 1)
        case "pow":
            guard args.count >= 2 else { throw CalcError.syntax("pow 需要两个参数") }
            return try power(args[0], args[1])
        case "mod":
            guard args.count >= 2 else { throw CalcError.syntax("mod 需要两个参数") }
            let y = CalcFormat.double(args[1]); guard y != 0 else { throw CalcError.math("除数为零") }
            return .real(x.truncatingRemainder(dividingBy: y))
        case "npr":
            guard args.count >= 2 else { throw CalcError.syntax("nPr 需要两个参数") }
            return .real(try permutation(x, CalcFormat.double(args[1])))
        case "ncr":
            guard args.count >= 2 else { throw CalcError.syntax("nCr 需要两个参数") }
            return .real(try combination(x, CalcFormat.double(args[1])))
        case "gcd":
            guard args.count >= 2 else { throw CalcError.syntax("gcd 需要两个参数") }
            return .real(Double(gcd(Int64(x), Int64(CalcFormat.double(args[1])))))
        case "lcm":
            guard args.count >= 2 else { throw CalcError.syntax("lcm 需要两个参数") }
            let a = Int64(abs(x)), b = Int64(abs(CalcFormat.double(args[1])))
            guard a != 0 && b != 0 else { return .rational(0, 1) }
            return .real(Double(a / gcd(a, b) * b))
        case "atan2":
            guard args.count >= 2 else { throw CalcError.syntax("atan2 需要两个参数") }
            return .real(fromRad(atan2(x, CalcFormat.double(args[1]))))
        case "polar":
            guard args.count >= 2 else { throw CalcError.syntax("polar 需要两个参数") }
            let r = x, a = toRad(CalcFormat.double(args[1]))
            return .complex(Complex(r * cos(a), r * sin(a)))
        case "arg":
            if case .complex(let c) = args[0] { return .real(fromRad(c.argument)) }
            return .real(x < 0 ? (angleMode == .deg ? 180 : .pi) : 0)
        default:
            throw CalcError.syntax("未知函数「\(name)」")
        }
    }

    // MARK: Arithmetic

    private func gcd(_ a: Int64, _ b: Int64) -> Int64 {
        var x = abs(a == .min ? 0 : a), y = abs(b == .min ? 0 : b)
        while y != 0 { (x, y) = (y, x % y) }
        return x == 0 ? 1 : x
    }

    private func makeRat(_ p: Int64, _ q: Int64) throws -> CalcValue {
        guard q != 0 else { throw CalcError.math("除数为零") }
        var num = p, den = q
        if den < 0 { num = num == .min ? num : -num; den = den == .min ? den : -den }
        let g = gcd(num, den)
        if g > 1 { num /= g; den /= g }
        return .rational(num, den)
    }

    private func lift(_ a: CalcValue, _ b: CalcValue) -> (CalcValue, CalcValue) {
        if case .complex = a { return (a, asComplex(b)) }
        if case .complex = b { return (asComplex(a), b) }
        if case .real = a { return (a, asReal(b)) }
        if case .real = b { return (asReal(a), b) }
        if case .decimal = a { return (a, asDecimal(b)) }
        if case .decimal = b { return (asDecimal(a), b) }
        return (a, b)
    }

    private func asReal(_ v: CalcValue) -> CalcValue { .real(CalcFormat.double(v)) }
    private func asDecimal(_ v: CalcValue) -> CalcValue {
        switch v {
        case .rational(let p, let q):
            return .decimal(Decimal(p) / Decimal(q))
        case .decimal(let d): return .decimal(d)
        default: return .decimal(Decimal(CalcFormat.double(v)))
        }
    }
    private func asComplex(_ v: CalcValue) -> CalcValue {
        if case .complex(let c) = v { return .complex(c) }
        return .complex(Complex(CalcFormat.double(v)))
    }

    private func add(_ a: CalcValue, _ b: CalcValue) throws -> CalcValue {
        let (x, y) = lift(a, b)
        switch (x, y) {
        case (.rational(let p, let q), .rational(let r, let s)):
            let (p1, o1) = p.multipliedReportingOverflow(by: s)
            let (r1, o2) = r.multipliedReportingOverflow(by: q)
            let (n, o3) = p1.addingReportingOverflow(r1)
            let (d, o4) = q.multipliedReportingOverflow(by: s)
            if o1 || o2 || o3 || o4 { return try add(asDecimal(x), asDecimal(y)) }
            return try makeRat(n, d)
        case (.decimal(let d1), .decimal(let d2)): return .decimal(d1 + d2)
        case (.real(let d1), .real(let d2)): return .real(d1 + d2)
        case (.complex(let c1), .complex(let c2)): return .complex(c1 + c2)
        default: throw CalcError.math("类型不匹配")
        }
    }

    private func sub(_ a: CalcValue, _ b: CalcValue) throws -> CalcValue {
        let (x, y) = lift(a, b)
        switch (x, y) {
        case (.rational(let p, let q), .rational(let r, let s)):
            let (p1, o1) = p.multipliedReportingOverflow(by: s)
            let (r1, o2) = r.multipliedReportingOverflow(by: q)
            let (n, o3) = p1.subtractingReportingOverflow(r1)
            let (d, o4) = q.multipliedReportingOverflow(by: s)
            if o1 || o2 || o3 || o4 { return try sub(asDecimal(x), asDecimal(y)) }
            return try makeRat(n, d)
        case (.decimal(let d1), .decimal(let d2)): return .decimal(d1 - d2)
        case (.real(let d1), .real(let d2)): return .real(d1 - d2)
        case (.complex(let c1), .complex(let c2)): return .complex(c1 - c2)
        default: throw CalcError.math("类型不匹配")
        }
    }

    private func mul(_ a: CalcValue, _ b: CalcValue) throws -> CalcValue {
        let (x, y) = lift(a, b)
        switch (x, y) {
        case (.rational(let p, let q), .rational(let r, let s)):
            let (n, o1) = p.multipliedReportingOverflow(by: r)
            let (d, o2) = q.multipliedReportingOverflow(by: s)
            if o1 || o2 { return try mul(asDecimal(x), asDecimal(y)) }
            return try makeRat(n, d)
        case (.decimal(let d1), .decimal(let d2)): return .decimal(d1 * d2)
        case (.real(let d1), .real(let d2)): return .real(d1 * d2)
        case (.complex(let c1), .complex(let c2)): return .complex(c1 * c2)
        default: throw CalcError.math("类型不匹配")
        }
    }

    private func div(_ a: CalcValue, _ b: CalcValue) throws -> CalcValue {
        let (x, y) = lift(a, b)
        switch (x, y) {
        case (.rational(let p, let q), .rational(let r, let s)):
            guard r != 0 else { throw CalcError.math("除数为零") }
            let (n, o1) = p.multipliedReportingOverflow(by: s)
            let (d, o2) = q.multipliedReportingOverflow(by: r)
            if o1 || o2 { return try div(asDecimal(x), asDecimal(y)) }
            return try makeRat(n, d)
        case (.decimal(let d1), .decimal(let d2)):
            guard d2 != 0 else { throw CalcError.math("除数为零") }
            return .decimal(d1 / d2)
        case (.real(let d1), .real(let d2)):
            guard d2 != 0 else { throw CalcError.math("除数为零") }
            return .real(d1 / d2)
        case (.complex(let c1), .complex(let c2)):
            guard c2.modulus != 0 else { throw CalcError.math("除数为零") }
            return .complex(c1 / c2)
        default: throw CalcError.math("类型不匹配")
        }
    }

    private func neg(_ a: CalcValue) throws -> CalcValue {
        switch a {
        case .rational(let p, let q):
            guard p != .min else { return try neg(asDecimal(a)) }
            return .rational(-p, q)
        case .decimal(let d): return .decimal(-d)
        case .real(let d): return .real(-d)
        case .complex(let c): return .complex(Complex(-c.re, -c.im))
        }
    }

    private func power(_ a: CalcValue, _ b: CalcValue) throws -> CalcValue {
        let (x, y) = lift(a, b)
        switch (x, y) {
        case (.rational(let p, let q), .rational(let r, let s)) where s == 1 && r >= -64 && r <= 64:
            let n = Int(r)
            if n >= 0 {
                let (pn, _) = p.multipliedReportingOverflow(by: 1)
                var num: Int64 = 1, den: Int64 = 1
                for _ in 0..<n {
                    let (a1, e1) = num.multipliedReportingOverflow(by: pn)
                    let (b1, e2) = den.multipliedReportingOverflow(by: q)
                    if e1 || e2 { return try power(asDecimal(x), y) }
                    num = a1; den = b1
                }
                return try makeRat(num, den)
            } else {
                let n = -n
                var num: Int64 = 1, den: Int64 = 1
                for _ in 0..<n {
                    let (a1, e1) = num.multipliedReportingOverflow(by: q)
                    let (b1, e2) = den.multipliedReportingOverflow(by: p)
                    if e1 || e2 || b1 == 0 { return try power(asDecimal(x), y) }
                    num = a1; den = b1
                }
                return try makeRat(num, den)
            }
        case (.decimal(let d), .decimal(let e)):
            let ed = NSDecimalNumber(decimal: e).doubleValue
            if ed == ed.rounded() && abs(ed) < 1000 {
                let n = Int(ed)
                if n >= 0 {
                    var r: Decimal = 1
                    for _ in 0..<n { r *= d }
                    return .decimal(r)
                }
                var r: Decimal = 1
                for _ in 0..<(-n) { r /= d }
                return .decimal(r)
            }
            return .real(CalcFormat.double(x) == 0 ? 0 : Foundation.pow(CalcFormat.double(x), ed))
        case (.complex(let c1), .complex(let c2)):
            return .complex(c1.pow(c2))
        default:
            let d1 = CalcFormat.double(x), d2 = CalcFormat.double(y)
            if d1 < 0 && d2 != d2.rounded() { return .complex(Complex(d1).pow(Complex(d2))) }
            let r = Foundation.pow(d1, d2)
            if !r.isFinite && d1 < 0 { return .complex(Complex(d1).pow(Complex(d2))) }
            return .real(r)
        }
    }

    private func factorial(_ a: CalcValue) throws -> CalcValue {
        let x = CalcFormat.double(a)
        guard x >= 0, x <= 170, x == x.rounded() else { throw CalcError.math("阶乘只支持 0–170 的整数") }
        var r: Decimal = 1
        for i in 2...Int(x) { r *= Decimal(i) }
        return precision == .high ? .decimal(r) : .real(NSDecimalNumber(decimal: r).doubleValue)
    }

    private func permutation(_ n: Double, _ r: Double) throws -> Double {
        guard n >= 0, r >= 0, r <= n, n == n.rounded(), r == r.rounded(), n <= 170 else {
            throw CalcError.math("nPr 参数需为 0–170 的整数且 r ≤ n")
        }
        var result = 1.0
        for i in 0..<Int(r) { result *= (n - Double(i)) }
        return result
    }

    private func combination(_ n: Double, _ r: Double) throws -> Double {
        guard n >= 0, r >= 0, r <= n, n == n.rounded(), r == r.rounded(), n <= 170 else {
            throw CalcError.math("nCr 参数需为 0–170 的整数且 r ≤ n")
        }
        let k = Int(min(r, n - r))
        var result = 1.0
        for i in 1...k { result = result * (n - Double(k - i)) / Double(i) }
        return result.rounded()
    }

    private func sqrtDecimal(_ d: Decimal) -> Decimal {
        var x = Decimal(NSDecimalNumber(decimal: d).doubleValue.squareRoot())
        for _ in 0..<8 { x = (x + d / x) / 2 }
        return x
    }

    private enum BitOp { case and, or }
    private func bitwise(_ a: CalcValue, _ b: CalcValue, _ op: BitOp) throws -> CalcValue {
        let x = Int64(CalcFormat.double(a)), y = Int64(CalcFormat.double(b))
        return .rational(op == .and ? x & y : x | y, 1)
    }
    private func bitwiseNot(_ a: CalcValue) throws -> CalcValue {
        return .rational(~Int64(CalcFormat.double(a)), 1)
    }
    private func shift(_ a: CalcValue, _ b: CalcValue, left: Bool) throws -> CalcValue {
        let x = Int64(CalcFormat.double(a)), n = Int(CalcFormat.double(b))
        guard n >= 0 && n < 64 else { throw CalcError.math("移位位数需在 0–63") }
        return .rational(left ? (x << n) : (x >> n), 1)
    }
}
