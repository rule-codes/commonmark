import ASCII

extension CommonMark.Parser {
    enum Scan {}
}

extension CommonMark.Parser.Scan {
    static func code(_ byte: Byte?) -> ASCII.Code? {
        guard let byte else { return nil }
        do throws(ASCII.Code.Error) {
            return try ASCII.Code(byte)
        } catch {
            return nil
        }
    }

    static func isSpaceOrTab(_ byte: Byte?) -> Bool {
        byte == .ascii.space || byte == .ascii.tab
    }

    static func isLineEnd(_ byte: Byte?) -> Bool {
        byte == nil || byte == .ascii.lf || byte == .ascii.cr
    }

    static func isWhitespace(_ byte: Byte) -> Bool {
        switch byte {
        case .ascii.space, .ascii.tab, .ascii.lf, .ascii.vtab, .ascii.ff, .ascii.cr: true
        default: false
        }
    }

    static func isDigit(_ byte: Byte?) -> Bool {
        code(byte)?.isDigit == true
    }

    static func isLetter(_ byte: Byte?) -> Bool {
        code(byte)?.isLetter == true
    }

    static func isAlphanumeric(_ byte: Byte?) -> Bool {
        code(byte)?.isAlphanumeric == true
    }

    static func isHexadecimal(_ byte: Byte?) -> Bool {
        code(byte)?.isHexDigit == true
    }

    static func isPunctuation(_ byte: Byte?) -> Bool {
        code(byte)?.isPunctuation == true
    }

    static func isControlOrSpace(_ byte: Byte) -> Bool {
        byte == .ascii.space || code(byte)?.isControl == true
    }

    static func byte(_ bytes: Span<Byte>, _ index: Int) -> Byte? {
        index >= 0 && index < bytes.count ? bytes[index] : nil
    }

    static func range(_ lower: Int, _ upper: Int) -> Range<Int> {
        upper > lower ? lower..<upper : lower..<lower
    }

    static func part(_ bytes: Span<Byte>, _ range: Range<Int>) -> Span<Byte> {
        bytes.extracting(range)
    }

    static func lowercased(_ byte: Byte) -> Byte {
        code(byte)?.lowercased().byte ?? byte
    }

    static func contains(_ bytes: Span<Byte>, where predicate: (Byte) -> Bool) -> Bool {
        for index in bytes.indices where predicate(bytes[index]) {
            return true
        }
        return false
    }

    static func hasContent(_ bytes: Span<Byte>, _ range: Range<Int>) -> Bool {
        for index in range {
            if let byte = byte(bytes, index), !isWhitespace(byte) { return true }
        }
        return false
    }

    static func equals(_ bytes: Span<Byte>, _ range: Range<Int>, ignoringCase name: StaticString) -> Bool {
        range.count == name.utf8CodeUnitCount && holds(bytes, name, at: range.lowerBound, ignoringCase: true)
    }

    static func holds(_ bytes: Span<Byte>, _ literal: StaticString, at start: Int, ignoringCase: Bool) -> Bool {
        let count = literal.utf8CodeUnitCount
        let units = unsafe literal.utf8Start
        var offset = 0
        while offset < count {
            guard let byte = byte(bytes, start &+ offset),
                unsafe units[offset] == (ignoringCase ? lowercased(byte) : byte).bitPattern
            else { return false }
            offset &+= 1
        }
        return true
    }

    static func contains(_ bytes: Span<Byte>, _ terminator: StaticString, ignoringCase: Bool) -> Bool {
        bytes.indices.contains { holds(bytes, terminator, at: $0, ignoringCase: ignoringCase) }
    }

    static func trailingBlankLinesStart(_ bytes: Span<Byte>) -> Int {
        var end = bytes.count
        while let byte = byte(bytes, end &- 1), isSpaceOrTab(byte) || isLineEnd(byte) { end &-= 1 }
        while !isLineEnd(byte(bytes, end)) { end &+= 1 }
        return end
    }
}

extension CommonMark.Parser.Scan {
    static func trimmedEnd(_ bytes: Span<Byte>, from start: Int, to end: Int) -> Int {
        var end = end
        while end > start, let byte = byte(bytes, end &- 1), isWhitespace(byte) { end &-= 1 }
        return end
    }

    static func headingEnd(_ bytes: Span<Byte>, from offset: Int) -> Int {
        let end = trimmedEnd(bytes, from: offset, to: bytes.count)
        var index = end
        while index > offset, byte(bytes, index &- 1) == .ascii.numberSign { index &-= 1 }
        return isSpaceOrTab(byte(bytes, index &- 1)) ? trimmedEnd(bytes, from: offset, to: index) : end
    }

    static func listsMatch(_ list: CommonMark.Parser.Node.Marker, _ item: CommonMark.Parser.Node.Marker) -> Bool {
        if let bullet = list.bullet {
            return bullet == item.bullet
        }
        return item.bullet == nil && list.delimiter == item.delimiter
    }
}
