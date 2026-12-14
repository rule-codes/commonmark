import ASCII

extension CommonMark.Parser {
    enum Unicode {}
}

extension CommonMark.Parser.Unicode {
    static func scalar(_ bytes: [Byte], at index: Int) -> Swift.Unicode.Scalar? {
        guard index >= 0, index < bytes.count else { return nil }
        var iterator = bytes[index...].lazy.map(\.bitPattern).makeIterator()
        var decoder = Swift.Unicode.UTF8()
        return if case .scalarValue(let scalar) = decoder.decode(&iterator) { scalar } else { nil }
    }

    static func scalar(_ bytes: [Byte], before index: Int) -> Swift.Unicode.Scalar? {
        guard index > 0 else { return nil }
        var start = index - 1
        while start > 0, Swift.Unicode.UTF8.isContinuation(bytes[start].bitPattern) { start -= 1 }
        return scalar(bytes, at: start)
    }

    static func isWhitespace(_ scalar: Swift.Unicode.Scalar?) -> Bool {
        guard let scalar else { return true }
        switch scalar {
        case "\t", "\n", "\u{0C}", "\r": return true
        default: return scalar.properties.generalCategory == .spaceSeparator
        }
    }

    static func isPunctuation(_ scalar: Swift.Unicode.Scalar?) -> Bool {
        guard let scalar else { return false }
        switch scalar.properties.generalCategory {
        case .connectorPunctuation, .dashPunctuation, .openPunctuation, .closePunctuation,
            .initialPunctuation, .finalPunctuation, .otherPunctuation,
            .mathSymbol, .currencySymbol, .modifierSymbol, .otherSymbol:
            return true

        default:
            return false
        }
    }
}
