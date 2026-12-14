import ASCII

extension CommonMark.Parser {
    enum Link {}
}

extension CommonMark.Parser.Link {
    typealias Scan = CommonMark.Parser.Scan

    static func label(_ bytes: [Byte], at start: Int) -> (raw: ArraySlice<Byte>, end: Int)? {
        guard Scan.byte(bytes, start) == .ascii.leftSquareBracket else { return nil }
        var index = start + 1
        var length = 0
        while let byte = Scan.byte(bytes, index), byte != .ascii.leftSquareBracket, byte != .ascii.rightSquareBracket {
            if byte == .ascii.backslash {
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
        guard Scan.byte(bytes, index) == .ascii.rightSquareBracket else { return nil }
        return (bytes[(start + 1)..<index], index + 1)
    }

    static func destination(_ bytes: [Byte], at start: Int) -> (raw: ArraySlice<Byte>, end: Int)? {
        var index = start
        if Scan.byte(bytes, index) == .ascii.lessThanSign {
            index += 1
            while let byte = Scan.byte(bytes, index) {
                if byte == .ascii.greaterThanSign {
                    return (bytes[(start + 1)..<index], index + 1)
                } else if byte == .ascii.backslash {
                    index += 2
                } else if byte == .ascii.lf || byte == .ascii.cr || byte == .ascii.lessThanSign {
                    return nil
                } else {
                    index += 1
                }
            }
            return nil
        }
        var depth = 0
        while let byte = Scan.byte(bytes, index) {
            if byte == .ascii.backslash, Scan.isPunctuation(Scan.byte(bytes, index + 1)) {
                index += 2
            } else if byte == .ascii.leftParenthesis {
                depth += 1
                index += 1
                if depth > 32 { return nil }
            } else if byte == .ascii.rightParenthesis {
                if depth == 0 { break }
                depth -= 1
                index += 1
            } else if Scan.isControlOrSpace(byte) {
                if index == start { return nil }
                break
            } else {
                index += 1
            }
        }
        guard index < bytes.count, depth == 0 else { return nil }
        return (bytes[start..<index], index)
    }

    static func title(_ bytes: [Byte], at start: Int) -> (raw: ArraySlice<Byte>, end: Int)? {
        guard let open = Scan.byte(bytes, start) else { return nil }
        let close: Byte
        switch open {
        case .ascii.quotationMark: close = .ascii.quotationMark
        case .ascii.apostrophe: close = .ascii.apostrophe
        case .ascii.leftParenthesis: close = .ascii.rightParenthesis
        default: return nil
        }
        var index = start + 1
        while let byte = Scan.byte(bytes, index) {
            if byte == .ascii.backslash, Scan.isPunctuation(Scan.byte(bytes, index + 1)) {
                index += 2
            } else if byte == close {
                return (bytes[(start + 1)..<index], index + 1)
            } else if open == .ascii.leftParenthesis, byte == .ascii.leftParenthesis {
                return nil
            } else {
                index += 1
            }
        }
        return nil
    }

    static func spaces(_ bytes: [Byte], from start: Int) -> Int {
        var index = start
        while let byte = Scan.byte(bytes, index), Scan.isWhitespace(byte) { index += 1 }
        return index
    }

    static func spacesWithOneLineEnd(_ bytes: [Byte], from start: Int) -> Int {
        var index = start
        while Scan.isSpaceOrTab(Scan.byte(bytes, index)) { index += 1 }
        if Scan.byte(bytes, index) == .ascii.lf { index += 1 }
        while Scan.isSpaceOrTab(Scan.byte(bytes, index)) { index += 1 }
        return index
    }

    static func normalized(_ label: ArraySlice<Byte>) -> String? {
        var collapsed: [Byte] = []
        collapsed.reserveCapacity(label.count)
        var pendingSpace = false
        for byte in label {
            if Scan.isWhitespace(byte) {
                pendingSpace = !collapsed.isEmpty
            } else {
                if pendingSpace {
                    collapsed.append(.ascii.space)
                    pendingSpace = false
                }
                collapsed.append(byte)
            }
        }
        guard !collapsed.isEmpty else { return nil }
        return String(decoding: collapsed, as: UTF8.self).lowercased().uppercased()
    }
}
