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

    static func lowercased(_ byte: Byte) -> Byte {
        code(byte)?.lowercased().byte ?? byte
    }

    static func hasContent(_ bytes: Span<Byte>, _ range: Range<Int>) -> Bool {
        for index in range where !isWhitespace(bytes[index]) {
            return true
        }
        return false
    }

    static func trimmed(_ bytes: Span<Byte>, _ range: Range<Int>) -> Range<Int> {
        var start = range.lowerBound
        var end = range.upperBound
        while start < end, isWhitespace(bytes[start]) { start += 1 }
        while end > start, isWhitespace(bytes[end - 1]) { end -= 1 }
        return start..<end
    }

    static func equals(_ bytes: Span<Byte>, _ range: Range<Int>, ignoringCase name: StaticString) -> Bool {
        let count = name.utf8CodeUnitCount
        guard range.count == count else { return false }
        let start = unsafe name.utf8Start
        for offset in 0..<count where unsafe start[offset] != lowercased(bytes[range.lowerBound + offset]).bitPattern {
            return false
        }
        return true
    }

    static func contains(_ bytes: Span<Byte>, _ range: Range<Int>, _ terminator: StaticString, ignoringCase: Bool) -> Bool {
        let count = terminator.utf8CodeUnitCount
        let start = unsafe terminator.utf8Start
        var index = range.lowerBound
        while index + count <= range.upperBound {
            var matched = true
            for offset in 0..<count {
                let byte = ignoringCase ? lowercased(bytes[index + offset]) : bytes[index + offset]
                if unsafe start[offset] != byte.bitPattern {
                    matched = false
                    break
                }
            }
            if matched { return true }
            index += 1
        }
        return false
    }

    static func trailingBlankLinesStart(_ bytes: Span<Byte>, _ range: Range<Int>) -> Int {
        var index = range.upperBound - 1
        while index >= range.lowerBound {
            let byte = bytes[index]
            if !isSpaceOrTab(byte), byte != .ascii.lf, byte != .ascii.cr { break }
            index -= 1
        }
        if index < range.lowerBound {
            return range.lowerBound
        }
        while index < range.upperBound {
            if bytes[index] == .ascii.lf || bytes[index] == .ascii.cr {
                return index
            }
            index += 1
        }
        return range.upperBound
    }
}

extension CommonMark.Parser.Scan {
    static func headingEnd(_ bytes: Span<Byte>, from offset: Int) -> Int {
        var end = bytes.count
        while end > offset, isWhitespace(bytes[end - 1]) { end -= 1 }
        var index = end - 1
        while index >= offset, bytes[index] == .ascii.numberSign { index -= 1 }
        if index != end - 1 {
            if index < offset {
                return offset
            }
            if isSpaceOrTab(bytes[index]) {
                end = index
                while end > offset, isWhitespace(bytes[end - 1]) { end -= 1 }
            }
        }
        return end
    }

    static func listsMatch(_ list: CommonMark.Parser.Node.Marker, _ item: CommonMark.Parser.Node.Marker) -> Bool {
        if let bullet = list.bullet {
            return bullet == item.bullet
        }
        return item.bullet == nil && list.delimiter == item.delimiter
    }
}
