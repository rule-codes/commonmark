import ASCII

extension CommonMark.Parser {
    enum Unicode {}
}

extension CommonMark.Parser.Unicode {
    static func scalar(_ bytes: Span<Byte>, at index: Int) -> Swift.Unicode.Scalar? {
        guard let first = CommonMark.Parser.Scan.byte(bytes, index) else { return nil }
        let lead = UInt32(first.bitPattern)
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
        var offset = 1
        while offset < length {
            guard let byte = CommonMark.Parser.Scan.byte(bytes, index &+ offset) else { return nil }
            value = value << 6 | UInt32(byte.bitPattern & 0x3F)
            offset &+= 1
        }
        if value == 0 { return "\u{FFFD}" }
        return Swift.Unicode.Scalar(value)
    }

    static func scalar(_ bytes: Span<Byte>, before index: Int) -> Swift.Unicode.Scalar? {
        var start = index &- 1
        while let byte = CommonMark.Parser.Scan.byte(bytes, start), byte.bitPattern & 0xC0 == 0x80 { start &-= 1 }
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
        switch scalar?.properties.generalCategory {
        case .connectorPunctuation, .dashPunctuation, .openPunctuation, .closePunctuation,
            .initialPunctuation, .finalPunctuation, .otherPunctuation,
            .mathSymbol, .currencySymbol, .modifierSymbol, .otherSymbol:
            return true

        default:
            return false
        }
    }
}
