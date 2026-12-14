extension CommonMark.Parser {
    enum Link {}
}

extension CommonMark.Parser.Link {
    typealias Scan = CommonMark.Parser.Scan

    static func label(_ bytes: [UInt8], at start: Int) -> (raw: ArraySlice<UInt8>, end: Int)? {
        guard Scan.byte(bytes, start) == UInt8(ascii: "[") else { return nil }
        var index = start + 1
        var length = 0
        while let byte = Scan.byte(bytes, index), byte != UInt8(ascii: "["), byte != UInt8(ascii: "]") {
            if byte == UInt8(ascii: "\\") {
                index += 1
                length += 1
                if Scan.isPunctuation(Scan.byte(bytes, index)) {
                    index += 1
                    length += 1
                }
            } else {
                index += 1
                length += 1
            }
            if length > 999 { return nil }
        }
        guard Scan.byte(bytes, index) == UInt8(ascii: "]") else { return nil }
        return (bytes[(start + 1)..<index], index + 1)
    }

    static func destination(_ bytes: [UInt8], at start: Int) -> (raw: ArraySlice<UInt8>, end: Int)? {
        var index = start
        if Scan.byte(bytes, index) == UInt8(ascii: "<") {
            index += 1
            while let byte = Scan.byte(bytes, index) {
                if byte == UInt8(ascii: ">") {
                    return (bytes[(start + 1)..<index], index + 1)
                } else if byte == UInt8(ascii: "\\") {
                    index += 2
                } else if byte == 0x0A || byte == 0x0D || byte == UInt8(ascii: "<") {
                    return nil
                } else {
                    index += 1
                }
            }
            return nil
        }
        var depth = 0
        while let byte = Scan.byte(bytes, index) {
            if byte == UInt8(ascii: "\\"), Scan.isPunctuation(Scan.byte(bytes, index + 1)) {
                index += 2
            } else if byte == UInt8(ascii: "(") {
                depth += 1
                index += 1
                if depth > 32 { return nil }
            } else if byte == UInt8(ascii: ")") {
                if depth == 0 { break }
                depth -= 1
                index += 1
            } else if byte <= 0x20 || byte == 0x7F {
                if index == start { return nil }
                break
            } else {
                index += 1
            }
        }
        guard index < bytes.count, depth == 0 else { return nil }
        return (bytes[start..<index], index)
    }

    static func title(_ bytes: [UInt8], at start: Int) -> (raw: ArraySlice<UInt8>, end: Int)? {
        guard let open = Scan.byte(bytes, start) else { return nil }
        let close: UInt8
        switch open {
        case UInt8(ascii: "\""): close = UInt8(ascii: "\"")
        case UInt8(ascii: "'"): close = UInt8(ascii: "'")
        case UInt8(ascii: "("): close = UInt8(ascii: ")")
        default: return nil
        }
        var index = start + 1
        while let byte = Scan.byte(bytes, index) {
            if byte == UInt8(ascii: "\\"), Scan.isPunctuation(Scan.byte(bytes, index + 1)) {
                index += 2
            } else if byte == close {
                return (bytes[(start + 1)..<index], index + 1)
            } else if open == UInt8(ascii: "("), byte == UInt8(ascii: "(") {
                return nil
            } else {
                index += 1
            }
        }
        return nil
    }

    static func spaces(_ bytes: [UInt8], from start: Int) -> Int {
        var index = start
        while let byte = Scan.byte(bytes, index), Scan.isWhitespace(byte) { index += 1 }
        return index
    }

    static func spacesWithOneLineEnd(_ bytes: [UInt8], from start: Int) -> Int {
        var index = start
        while Scan.isSpaceOrTab(Scan.byte(bytes, index)) { index += 1 }
        if Scan.byte(bytes, index) == 0x0A { index += 1 }
        while Scan.isSpaceOrTab(Scan.byte(bytes, index)) { index += 1 }
        return index
    }

    static func normalized(_ label: ArraySlice<UInt8>) -> String? {
        var collapsed: [UInt8] = []
        collapsed.reserveCapacity(label.count)
        var pendingSpace = false
        for byte in label {
            if Scan.isWhitespace(byte) {
                pendingSpace = !collapsed.isEmpty
            } else {
                if pendingSpace {
                    collapsed.append(0x20)
                    pendingSpace = false
                }
                collapsed.append(byte)
            }
        }
        guard !collapsed.isEmpty else { return nil }
        return String(decoding: collapsed, as: UTF8.self).lowercased().uppercased()
    }
}
