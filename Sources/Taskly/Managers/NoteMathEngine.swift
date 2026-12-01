import Foundation

public struct NoteLineEvaluation {
    public let lineRange: NSRange
    public let displayText: String   // e.g. " 2" or " = 52"
    public let value: Double
    public let isTotal: Bool
}

/// Safe, crash-proof, pure-Swift expression evaluator for Notes inline calculations and "total" summing.
public final class NoteMathEngine {

    /// Evaluates every line in `text`:
    /// - A line with a single `=` and a valid arithmetic expression before `=` (and nothing after `=`) yields its result.
    /// - If a line has multiple `=` signs or extra text/calculation after `=`, it yields nothing.
    /// - A line containing `total` (or `total=`) sums all evaluated calculation results from lines above it.
    public static func evaluateLines(in text: String) -> [NoteLineEvaluation] {
        let nsText = text as NSString
        let totalLength = nsText.length
        guard totalLength > 0 else { return [] }

        var results: [NoteLineEvaluation] = []
        var runningSum: Double = 0
        var hasAnyCalculation = false

        var location = 0
        while location < totalLength {
            let lineRange = nsText.lineRange(for: NSRange(location: location, length: 0))
            let rawLine = nsText.substring(with: lineRange)
            // Strip trailing newline characters so drawing position sits right at end of visible text on the line
            var contentLength = lineRange.length
            while contentLength > 0 {
                let ch = nsText.character(at: lineRange.location + contentLength - 1)
                if ch == 10 || ch == 13 { // \n or \r
                    contentLength -= 1
                } else {
                    break
                }
            }
            let trimmedLineRange = NSRange(location: lineRange.location, length: contentLength)
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)

            if !line.isEmpty {
                let lower = line.lowercased()
                // Strip optional leading bullet prefix ("• ") so lists can also contain math or total
                let stripped = stripLeadingBullet(line)
                let strippedLower = stripped.lowercased()

                if strippedLower == "total" || strippedLower == "total=" {
                    if hasAnyCalculation {
                        let formatted = formatNumber(runningSum)
                        let display = strippedLower.hasSuffix("=") ? " \(formatted)" : " = \(formatted)"
                        results.append(NoteLineEvaluation(
                            lineRange: trimmedLineRange,
                            displayText: display,
                            value: runningSum,
                            isTotal: true
                        ))
                    }
                } else if let val = evaluateSingleCalculationLine(stripped) {
                    runningSum += val
                    hasAnyCalculation = true
                    let formatted = formatNumber(val)
                    results.append(NoteLineEvaluation(
                        lineRange: trimmedLineRange,
                        displayText: " \(formatted)",
                        value: val,
                        isTotal: false
                    ))
                } else if lower == "total" {
                    // Fallback already covered above
                }
            }

            location = NSMaxRange(lineRange)
            if lineRange.length == 0 { break }
        }

        return results
    }

    /// Produces plain text with calculated results & totals filled in (used when copying Notes).
    public static func renderedPlainText(from text: String) -> String {
        let evals = evaluateLines(in: text)
        guard !evals.isEmpty else { return text }

        let mutable = NSMutableString(string: text)
        // Insert from bottom to top so earlier NSRanges stay valid
        for eval in evals.reversed() {
            let insertPos = NSMaxRange(eval.lineRange)
            if insertPos <= mutable.length {
                mutable.insert(eval.displayText, at: insertPos)
            }
        }
        return mutable as String
    }

    private static func stripLeadingBullet(_ line: String) -> String {
        if line.hasPrefix("• ") {
            return String(line.dropFirst(2)).trimmingCharacters(in: .whitespaces)
        }
        // Also allow numbered list items like "1. 10+5=" (requires space after dot so decimals like "1.5+2=" are untouched)
        if let range = line.range(of: #"^\d+\.\s+"#, options: .regularExpression) {
            return String(line[range.upperBound...]).trimmingCharacters(in: .whitespaces)
        }
        return line
    }

    /// Evaluates a line ONLY if it contains exactly ONE `=` at the very end and a valid arithmetic expression before it.
    private static func evaluateSingleCalculationLine(_ line: String) -> Double? {
        // Must contain exactly one '=' so adding another calculation on the same line shows nothing
        let equalIndices = line.indices.filter { line[$0] == "=" }
        guard equalIndices.count == 1, let eqIdx = equalIndices.first else {
            return nil
        }

        // Anything non-whitespace after '=' means user continued typing / added another calculation on the same line -> show nothing
        let afterEq = line[line.index(after: eqIdx)...].trimmingCharacters(in: .whitespaces)
        guard afterEq.isEmpty else {
            return nil
        }

        let exprStr = String(line[..<eqIdx]).trimmingCharacters(in: .whitespaces)
        guard !exprStr.isEmpty else { return nil }

        // Require at least one operator so plain numbers like "5=" don't clutter unless user wants math?
        // Actually requiring at least one operator (+, -, *, ×, /, ÷, ^, %) ensures "1+1=" calculates while "x=" doesn't.
        let operators: Set<Character> = ["+", "-", "*", "×", "/", "÷", "^", "%"]
        guard exprStr.contains(where: { operators.contains($0) }) else {
            return nil
        }

        var parser = ExpressionParser(exprStr)
        guard let result = parser.parse(), result.isFinite else {
            return nil
        }
        return result
    }

    public static func formatNumber(_ value: Double) -> String {
        if value.isNaN || value.isInfinite { return "" }
        let roundedInt = value.rounded()
        if abs(value - roundedInt) < 1e-9 && abs(value) < 1e15 {
            let formatter = NumberFormatter()
            formatter.numberStyle = .decimal
            formatter.maximumFractionDigits = 0
            return formatter.string(from: NSNumber(value: roundedInt)) ?? "\(Int64(roundedInt))"
        }
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 4
        return formatter.string(from: NSNumber(value: value)) ?? String(format: "%.2f", value)
    }
}

// MARK: - Crash-Proof Recursive Descent Arithmetic Parser
private struct ExpressionParser {
    private let chars: [Character]
    private var index: Int = 0

    init(_ input: String) {
        self.chars = Array(input)
    }

    mutating func parse() -> Double? {
        guard let val = parseAddSub() else { return nil }
        skipWhitespace()
        // Must consume the entire expression (rejects trailing junk or second calculation)
        guard index == chars.count else { return nil }
        return val
    }

    private mutating func skipWhitespace() {
        while index < chars.count && chars[index].isWhitespace {
            index += 1
        }
    }

    private mutating func parseAddSub() -> Double? {
        guard var left = parseMulDiv() else { return nil }
        while true {
            skipWhitespace()
            guard index < chars.count else { break }
            let ch = chars[index]
            if ch == "+" {
                index += 1
                guard let right = parseMulDiv() else { return nil }
                left += right
            } else if ch == "-" {
                index += 1
                guard let right = parseMulDiv() else { return nil }
                left -= right
            } else {
                break
            }
        }
        return left
    }

    private mutating func parseMulDiv() -> Double? {
        guard var left = parsePower() else { return nil }
        while true {
            skipWhitespace()
            guard index < chars.count else { break }
            let ch = chars[index]
            if ch == "*" || ch == "×" {
                index += 1
                guard let right = parsePower() else { return nil }
                left *= right
            } else if ch == "/" || ch == "÷" {
                index += 1
                guard let right = parsePower(), abs(right) > 1e-12 else { return nil }
                left /= right
            } else {
                break
            }
        }
        return left
    }

    private mutating func parsePower() -> Double? {
        guard var base = parseUnary() else { return nil }
        skipWhitespace()
        if index < chars.count && chars[index] == "^" {
            index += 1
            guard let exp = parsePower() else { return nil }
            base = pow(base, exp)
        }
        return base
    }

    private mutating func parseUnary() -> Double? {
        skipWhitespace()
        guard index < chars.count else { return nil }
        if chars[index] == "+" {
            index += 1
            return parseUnary()
        } else if chars[index] == "-" {
            index += 1
            guard let v = parseUnary() else { return nil }
            return -v
        }
        return parsePostfix()
    }

    private mutating func parsePostfix() -> Double? {
        guard var val = parsePrimary() else { return nil }
        skipWhitespace()
        while index < chars.count && chars[index] == "%" {
            index += 1
            val /= 100.0
            skipWhitespace()
        }
        return val
    }

    private mutating func parsePrimary() -> Double? {
        skipWhitespace()
        guard index < chars.count else { return nil }

        if chars[index] == "(" {
            index += 1
            guard let inner = parseAddSub() else { return nil }
            skipWhitespace()
            guard index < chars.count && chars[index] == ")" else { return nil }
            index += 1
            return inner
        }

        // Number literal (supports digits, decimals, and optional thousands commas like 1,000)
        var numStr = ""
        var hasDot = false
        while index < chars.count {
            let ch = chars[index]
            if ch.isNumber {
                numStr.append(ch)
                index += 1
            } else if ch == "." && !hasDot {
                hasDot = true
                numStr.append(ch)
                index += 1
            } else if ch == "," && !numStr.isEmpty && !hasDot {
                // Skip thousands separator comma
                index += 1
            } else {
                break
            }
        }

        guard !numStr.isEmpty, let val = Double(numStr) else { return nil }
        return val
    }
}
