import ASCII

extension CommonMark.Parser {
    enum Unicode {}
}

extension CommonMark.Parser.Unicode {
    static func scalar(_ bytes: Span<Byte>, at index: Int) -> Swift.Unicode.Scalar? {
        guard index >= 0, index < bytes.count else { return nil }
        let lead = UInt32(bytes[index].bitPattern)
        let length: Int
        var value: UInt32
        switch lead {
        case ..<0x80:
            length = 1
            value = lead

        case ..<0xE0:
            length = 2
            value = lead & 0x1F

        case ..<0xF0:
            length = 3
            value = lead & 0x0F

        default:
            length = 4
            value = lead & 0x07
        }
        guard index + length <= bytes.count else { return nil }
        for offset in 1..<length {
            value = value << 6 | UInt32(bytes[index + offset].bitPattern & 0x3F)
        }
        if value == 0 { return "\u{FFFD}" }
        return Swift.Unicode.Scalar(value)
    }

    static func scalar(_ bytes: Span<Byte>, before index: Int) -> Swift.Unicode.Scalar? {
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
