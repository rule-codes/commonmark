extension CommonMark.Parser {
    enum Unicode {}
}

extension CommonMark.Parser.Unicode {
    static func scalar(_ bytes: [UInt8], at index: Int) -> Swift.Unicode.Scalar? {
        guard index < bytes.count else { return nil }
        let first = bytes[index]
        if first < 0x80 { return Swift.Unicode.Scalar(first) }
        var value: UInt32
        var count: Int
        if first & 0xE0 == 0xC0 {
            value = UInt32(first & 0x1F)
            count = 1
        } else if first & 0xF0 == 0xE0 {
            value = UInt32(first & 0x0F)
            count = 2
        } else if first & 0xF8 == 0xF0 {
            value = UInt32(first & 0x07)
            count = 3
        } else {
            return nil
        }
        for offset in 1...count {
            guard index + offset < bytes.count, bytes[index + offset] & 0xC0 == 0x80 else { return nil }
            value = value << 6 | UInt32(bytes[index + offset] & 0x3F)
        }
        return Swift.Unicode.Scalar(value)
    }

    static func scalar(_ bytes: [UInt8], before index: Int) -> Swift.Unicode.Scalar? {
        guard index > 0 else { return nil }
        var start = index - 1
        while start > 0, bytes[start] & 0xC0 == 0x80 { start -= 1 }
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
