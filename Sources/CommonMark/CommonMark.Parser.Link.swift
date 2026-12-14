import ASCII

extension CommonMark.Parser {
    enum Link {}
}

extension CommonMark.Parser.Link {
    typealias Scan = CommonMark.Parser.Scan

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
