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

    static func byte(_ bytes: [Byte], _ index: Int) -> Byte? {
        index >= 0 && index < bytes.count ? bytes[index] : nil
    }

    static func lowercased(_ byte: Byte) -> Byte {
        code(byte)?.lowercased().byte ?? byte
    }

    static func trimmed(_ bytes: [Byte]) -> [Byte] {
        var start = bytes.startIndex
        var end = bytes.endIndex
        while start < end, isWhitespace(bytes[start]) { start += 1 }
        while end > start, isWhitespace(bytes[end - 1]) { end -= 1 }
        return Array(bytes[start..<end])
    }

    static func removeTrailingBlankLines(_ content: inout [Byte]) {
        var index = content.endIndex - 1
        while index >= 0 {
            let byte = content[index]
            if !isSpaceOrTab(byte), byte != .ascii.lf, byte != .ascii.cr { break }
            index -= 1
        }
        if index < 0 {
            content.removeAll()
            return
        }
        while index < content.count {
            if content[index] == .ascii.lf || content[index] == .ascii.cr {
                content.removeSubrange(index...)
                return
            }
            index += 1
        }
    }
}

extension CommonMark.Parser.Scan {
    static func headingEnd(_ bytes: [Byte], from offset: Int) -> Int {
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
