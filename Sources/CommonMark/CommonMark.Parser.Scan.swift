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
        var index = content.count - 1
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
    static func headingStart(_ bytes: [Byte], at start: Int) -> (level: Int, length: Int)? {
        var index = start
        while byte(bytes, index) == .ascii.numberSign, index - start < 7 {
            index += 1
        }
        let level = index - start
        guard level >= 1, level <= 6 else { return nil }
        let next = byte(bytes, index)
        if next == .ascii.lf || next == nil {
            return (level, level + 1)
        }
        guard isSpaceOrTab(next) else { return nil }
        while isSpaceOrTab(byte(bytes, index)) { index += 1 }
        return (level, index - start)
    }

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

    static func openingFence(_ bytes: [Byte], at start: Int) -> (character: Byte, length: Int)? {
        guard let character = byte(bytes, start),
            character == .ascii.backtick || character == .ascii.tilde
        else { return nil }
        var index = start
        while byte(bytes, index) == character { index += 1 }
        let length = index - start
        guard length >= 3 else { return nil }
        if character == .ascii.backtick {
            while let next = byte(bytes, index), next != .ascii.lf {
                if next == .ascii.backtick { return nil }
                index += 1
            }
        }
        return (character, length)
    }

    static func closingFence(_ bytes: [Byte], at start: Int, character: Byte) -> Int {
        var index = start
        while byte(bytes, index) == character { index += 1 }
        let length = index - start
        guard length >= 3 else { return 0 }
        while isSpaceOrTab(byte(bytes, index)) { index += 1 }
        return isLineEnd(byte(bytes, index)) ? length : 0
    }

    static func setextLevel(_ bytes: [Byte], at start: Int) -> Int? {
        guard let character = byte(bytes, start),
            character == .ascii.equalsSign || character == .ascii.hyphen
        else { return nil }
        var index = start
        while byte(bytes, index) == character { index += 1 }
        while isSpaceOrTab(byte(bytes, index)) { index += 1 }
        guard isLineEnd(byte(bytes, index)) else { return nil }
        return character == .ascii.equalsSign ? 1 : 2
    }

    static func isThematicBreak(_ bytes: [Byte], at start: Int) -> Bool {
        guard let character = byte(bytes, start),
            character == .ascii.asterisk || character == .ascii.hyphen || character == .ascii.underscore
        else { return false }
        var count = 0
        var index = start
        while let next = byte(bytes, index), next != .ascii.lf {
            if next == character {
                count += 1
            } else if !isSpaceOrTab(next) {
                return false
            }
            index += 1
        }
        return count >= 3
    }

    static func listMarker(
        _ bytes: [Byte],
        at start: Int,
        interruptsParagraph: Bool
    ) -> (length: Int, marker: CommonMark.Parser.Node.Marker)? {
        guard let first = byte(bytes, start) else { return nil }
        var index = start
        var marker: CommonMark.Parser.Node.Marker
        if first == .ascii.asterisk || first == .ascii.hyphen || first == .ascii.plusSign {
            index += 1
            marker = .init(bullet: first, start: 0, delimiter: nil, padding: 0, offset: 0)
        } else if isDigit(first) {
            var number = 0
            var digits = 0
            repeat {
                number = number * 10 + Int(code(bytes[index]).flatMap(ASCII.Decimal.value) ?? 0)
                index += 1
                digits += 1
            } while digits < 9 && isDigit(byte(bytes, index))
            if interruptsParagraph, number != 1 { return nil }
            guard let delimiter = byte(bytes, index),
                delimiter == .ascii.period || delimiter == .ascii.rightParenthesis
            else { return nil }
            index += 1
            marker = .init(bullet: nil, start: number, delimiter: delimiter, padding: 0, offset: 0)
        } else {
            return nil
        }
        guard let after = byte(bytes, index), isWhitespace(after) else { return nil }
        if interruptsParagraph {
            var probe = index
            while isSpaceOrTab(byte(bytes, probe)) { probe += 1 }
            if isLineEnd(byte(bytes, probe)) { return nil }
        }
        return (index - start, marker)
    }

    static func listsMatch(_ list: CommonMark.Parser.Node.Marker, _ item: CommonMark.Parser.Node.Marker) -> Bool {
        if let bullet = list.bullet {
            return bullet == item.bullet
        }
        return item.bullet == nil && list.delimiter == item.delimiter
    }
}
