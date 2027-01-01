import Foundation

/// Translates a Turkish text from the code: `L("\(count) görev kaydırıldı.")`.
public func L(_ text: LocalizedText) -> String { text.string(in: .current) }

/// Translates a text that is only known at run time. Texts that are not in the table stay as they are.
public func L(key: String) -> String { LocalizedText(stringLiteral: key).string(in: .current) }

/// A text whose values are kept apart, so that it can be looked up: "{} görev kaydırıldı." and ["3"].
public struct LocalizedText: ExpressibleByStringInterpolation, Sendable {
    struct Value: Sendable {
        let text: String
        let number: Double?
    }

    public struct StringInterpolation: StringInterpolationProtocol {
        var key = ""
        var values: [Value] = []

        public init(literalCapacity: Int, interpolationCount: Int) {
            key.reserveCapacity(literalCapacity + interpolationCount * 2)
        }

        public mutating func appendLiteral(_ literal: String) { key += literal }

        public mutating func appendInterpolation<T>(_ value: T) {
            key += "{}"
            values.append(Value(text: "\(value)", number: (value as? Int).map(Double.init) ?? value as? Double))
        }
    }

    let key: String
    let values: [Value]

    public init(stringLiteral value: String) {
        key = value
        values = []
    }

    public init(stringInterpolation: StringInterpolation) {
        key = stringInterpolation.key
        values = stringInterpolation.values
    }

    public func string(in language: AppLanguage) -> String {
        guard language != .turkish, let template = Self.table[key]?[language] else {
            return values.isEmpty ? key : fill(key, isSingular: { $0 == 1 })
        }
        return template.contains("{") ? fill(template) { language == .french ? abs($0) < 2 : abs($0) == 1 } : template
    }

    /// Goes through the template once, so that braces inside a value (a task name) stay as they are.
    private func fill(_ template: String, isSingular: (Double) -> Bool) -> String {
        var out = ""
        var next = 0
        var rest = Substring(template)
        while let open = rest.firstIndex(of: "{"), let close = rest[open...].firstIndex(of: "}") {
            out += rest[..<open]
            let field = rest[rest.index(after: open)..<close].split(separator: ":", maxSplits: 1)
            let index = field.first.flatMap { Int($0) } ?? next
            next += 1
            if values.indices.contains(index) {
                if field.count == 2 {
                    let forms = field[1].split(separator: "|", maxSplits: 1, omittingEmptySubsequences: false)
                    let count = values[index].number ?? NumberText.parse(values[index].text) ?? 0
                    out += isSingular(count) ? forms[0] : forms[forms.count - 1]
                } else {
                    out += values[index].text
                }
            }
            rest = rest[rest.index(after: close)...]
        }
        return out + rest
    }

    // MARK: Table

    static let table: [String: [AppLanguage: String]] = {
        var table: [String: [AppLanguage: String]] = [:]
        var key = ""
        for line in Translations.source.split(separator: "\n") where line.dropFirst(2).hasPrefix(": ") {
            guard let language = AppLanguage(rawValue: String(line.prefix(2))) else { continue }
            let text = line.dropFirst(4).replacingOccurrences(of: "\\n", with: "\n").replacingOccurrences(of: "\\t", with: "\t")
            if language == .turkish { key = text } else { table[key, default: [:]][language] = text }
        }
        return table
    }()

    /// The text in every language, for reading files that were written in another one.
    static func allLanguages(_ key: String) -> [String] {
        [key] + AppLanguage.allCases.compactMap { table[key]?[$0] }
    }
}
