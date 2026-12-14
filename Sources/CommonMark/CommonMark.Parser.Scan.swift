extension CommonMark.Parser {
    enum Scan {}
}

extension CommonMark.Parser.Scan {
    static func isSpaceOrTab(_ byte: UInt8?) -> Bool {
        byte == 0x20 || byte == 0x09
    }

    static func isLineEnd(_ byte: UInt8?) -> Bool {
        byte == nil || byte == 0x0A || byte == 0x0D
    }

    static func isWhitespace(_ byte: UInt8) -> Bool {
        switch byte {
        case 0x20, 0x09, 0x0A, 0x0B, 0x0C, 0x0D: true
        default: false
        }
    }

    static func isDigit(_ byte: UInt8?) -> Bool {
        guard let byte else { return false }
        return byte >= 0x30 && byte <= 0x39
    }

    static func isLetter(_ byte: UInt8?) -> Bool {
        guard let byte else { return false }
        return (byte >= 0x41 && byte <= 0x5A) || (byte >= 0x61 && byte <= 0x7A)
    }

    static func isAlphanumeric(_ byte: UInt8?) -> Bool {
        isLetter(byte) || isDigit(byte)
    }

    static func isHexadecimal(_ byte: UInt8?) -> Bool {
        guard let byte else { return false }
        return isDigit(byte) || (byte >= 0x41 && byte <= 0x46) || (byte >= 0x61 && byte <= 0x66)
    }

    static func isPunctuation(_ byte: UInt8?) -> Bool {
        guard let byte else { return false }
        switch byte {
        case 0x21...0x2F, 0x3A...0x40, 0x5B...0x60, 0x7B...0x7E: return true
        default: return false
        }
    }

    static func byte(_ bytes: [UInt8], _ index: Int) -> UInt8? {
        index >= 0 && index < bytes.count ? bytes[index] : nil
    }

    static func lowercased(_ byte: UInt8) -> UInt8 {
        byte >= 0x41 && byte <= 0x5A ? byte + 0x20 : byte
    }

    static func trimmed(_ bytes: [UInt8]) -> [UInt8] {
        var start = bytes.startIndex
        var end = bytes.endIndex
        while start < end, isWhitespace(bytes[start]) { start += 1 }
        while end > start, isWhitespace(bytes[end - 1]) { end -= 1 }
        return Array(bytes[start..<end])
    }

    static func removeTrailingBlankLines(_ content: inout [UInt8]) {
        var index = content.count - 1
        while index >= 0 {
            let byte = content[index]
            if byte != 0x20, byte != 0x09, byte != 0x0A, byte != 0x0D { break }
            index -= 1
        }
        if index < 0 {
            content.removeAll()
            return
        }
        while index < content.count {
            if content[index] == 0x0A || content[index] == 0x0D {
                content.removeSubrange(index...)
                return
            }
            index += 1
        }
    }
}

extension CommonMark.Parser.Scan {
    static func headingStart(_ bytes: [UInt8], at start: Int) -> (level: Int, length: Int)? {
        var index = start
        while byte(bytes, index) == UInt8(ascii: "#"), index - start < 7 {
            index += 1
        }
        let level = index - start
        guard level >= 1, level <= 6 else { return nil }
        let next = byte(bytes, index)
        if next == 0x0A || next == nil {
            return (level, level + 1)
        }
        guard isSpaceOrTab(next) else { return nil }
        while isSpaceOrTab(byte(bytes, index)) { index += 1 }
        return (level, index - start)
    }

    static func headingEnd(_ bytes: [UInt8], from offset: Int) -> Int {
        var end = bytes.count
        while end > offset, isWhitespace(bytes[end - 1]) { end -= 1 }
        var index = end - 1
        while index >= offset, bytes[index] == UInt8(ascii: "#") { index -= 1 }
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

    static func openingFence(_ bytes: [UInt8], at start: Int) -> (character: UInt8, length: Int)? {
        guard let character = byte(bytes, start),
            character == UInt8(ascii: "`") || character == UInt8(ascii: "~")
        else { return nil }
        var index = start
        while byte(bytes, index) == character { index += 1 }
        let length = index - start
        guard length >= 3 else { return nil }
        if character == UInt8(ascii: "`") {
            while let next = byte(bytes, index), next != 0x0A {
                if next == UInt8(ascii: "`") { return nil }
                index += 1
            }
        }
        return (character, length)
    }

    static func closingFence(_ bytes: [UInt8], at start: Int, character: UInt8) -> Int {
        var index = start
        while byte(bytes, index) == character { index += 1 }
        let length = index - start
        guard length >= 3 else { return 0 }
        while isSpaceOrTab(byte(bytes, index)) { index += 1 }
        return isLineEnd(byte(bytes, index)) ? length : 0
    }

    static func setextLevel(_ bytes: [UInt8], at start: Int) -> Int? {
        guard let character = byte(bytes, start),
            character == UInt8(ascii: "=") || character == UInt8(ascii: "-")
        else { return nil }
        var index = start
        while byte(bytes, index) == character { index += 1 }
        while isSpaceOrTab(byte(bytes, index)) { index += 1 }
        guard isLineEnd(byte(bytes, index)) else { return nil }
        return character == UInt8(ascii: "=") ? 1 : 2
    }

    static func isThematicBreak(_ bytes: [UInt8], at start: Int) -> Bool {
        guard let character = byte(bytes, start),
            character == UInt8(ascii: "*") || character == UInt8(ascii: "-") || character == UInt8(ascii: "_")
        else { return false }
        var count = 0
        var index = start
        while let next = byte(bytes, index), next != 0x0A {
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
        _ bytes: [UInt8],
        at start: Int,
        interruptsParagraph: Bool
    ) -> (length: Int, marker: CommonMark.Parser.Node.Marker)? {
        guard let first = byte(bytes, start) else { return nil }
        var index = start
        var marker: CommonMark.Parser.Node.Marker
        if first == UInt8(ascii: "*") || first == UInt8(ascii: "-") || first == UInt8(ascii: "+") {
            index += 1
            marker = .init(bullet: first, start: 0, delimiter: 0, padding: 0, offset: 0)
        } else if isDigit(first) {
            var number = 0
            var digits = 0
            repeat {
                number = number * 10 + Int(bytes[index] - 0x30)
                index += 1
                digits += 1
            } while digits < 9 && isDigit(byte(bytes, index))
            if interruptsParagraph, number != 1 { return nil }
            guard let delimiter = byte(bytes, index),
                delimiter == UInt8(ascii: ".") || delimiter == UInt8(ascii: ")")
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
