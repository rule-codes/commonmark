extension CommonMark.Parser {
    public struct Line: Sendable {
        public let bytes: [UInt8]
        public internal(set) var offset: Int = 0
        public internal(set) var column: Int = 0
        public internal(set) var nextNonspace: Int = 0
        var nextNonspaceColumn: Int = 0
        public internal(set) var indent: Int = 0
        public internal(set) var isBlank: Bool = false
        var partiallyConsumedTab: Bool = false

        init(bytes: [UInt8]) {
            self.bytes = bytes
        }
    }
}

extension CommonMark.Parser.Line {
    public var isIndented: Bool { indent >= 4 }

    public func byte(at index: Int) -> UInt8? {
        index < bytes.count ? bytes[index] : nil
    }

    public var remainder: ArraySlice<UInt8> {
        bytes[min(offset, bytes.count)...]
    }

    public var content: ArraySlice<UInt8> {
        bytes[min(nextNonspace, bytes.count)...]
    }

    public mutating func advance(by count: Int, columns: Bool) {
        var count = count
        while count > 0, offset < bytes.count {
            let byte = bytes[offset]
            if byte == 0x09 {
                let toTab = 4 - (column % 4)
                if columns {
                    partiallyConsumedTab = toTab > count
                    let step = min(count, toTab)
                    column += step
                    offset += partiallyConsumedTab ? 0 : 1
                    count -= step
                } else {
                    partiallyConsumedTab = false
                    column += toTab
                    offset += 1
                    count -= 1
                }
            } else {
                partiallyConsumedTab = false
                offset += 1
                column += 1
                count -= 1
            }
        }
    }

    public mutating func advanceToNextNonspace() {
        advance(by: nextNonspace - offset, columns: false)
    }

    public mutating func advanceToEnd() {
        advance(by: bytes.count - offset, columns: false)
        findNextNonspace()
    }

    mutating func restore(offset: Int, column: Int, partiallyConsumedTab: Bool) {
        self.offset = offset
        self.column = column
        self.partiallyConsumedTab = partiallyConsumedTab
    }

    public mutating func findNextNonspace() {
        var toTab = 4 - (column % 4)
        if nextNonspace <= offset {
            nextNonspace = offset
            nextNonspaceColumn = column
            while nextNonspace < bytes.count {
                let byte = bytes[nextNonspace]
                if byte == 0x20 {
                    nextNonspace += 1
                    nextNonspaceColumn += 1
                    toTab -= 1
                    if toTab == 0 { toTab = 4 }
                } else if byte == 0x09 {
                    nextNonspace += 1
                    nextNonspaceColumn += toTab
                    toTab = 4
                } else {
                    break
                }
            }
        }
        indent = nextNonspaceColumn - column
        let next = byte(at: nextNonspace)
        isBlank = next == nil || next == 0x0A
    }
}
