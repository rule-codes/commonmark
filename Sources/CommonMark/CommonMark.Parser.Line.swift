public import ASCII
public import Cardinal

extension CommonMark.Parser {
    public struct Line: Sendable {
        public let bytes: [Byte]
        public internal(set) var offset: Int = 0
        public internal(set) var column: Int = 0
        public internal(set) var nextNonspace: Int = 0
        var nextNonspaceColumn: Int = 0
        public internal(set) var indent: Int = 0
        public internal(set) var isBlank: Bool = false
        var partiallyConsumedTab: Bool = false

        public init(bytes: [Byte]) {
            self.bytes = bytes
        }
    }
}

extension CommonMark.Parser.Line {
    public var isIndented: Bool { indent >= 4 }

    public func byte(at index: Cardinal) -> Byte? {
        byte(at: Int(clamping: index))
    }

    func byte(at index: Int) -> Byte? {
        index < bytes.count ? bytes[index] : nil
    }

    public var remainder: ArraySlice<Byte> {
        bytes[min(offset, bytes.count)...]
    }

    public var content: ArraySlice<Byte> {
        bytes[min(nextNonspace, bytes.count)...]
    }

    public mutating func advance(by count: Cardinal, in unit: Unit) {
        advance(by: Int(clamping: count), columns: unit == .columns)
    }

    mutating func advance(by count: Int, columns: Bool) {
        var count = count
        while count > 0, offset < bytes.count {
            let byte = bytes[offset]
            if byte == .ascii.tab {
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
                if byte == .ascii.space {
                    nextNonspace += 1
                    nextNonspaceColumn += 1
                    toTab -= 1
                    if toTab == 0 { toTab = 4 }
                } else if byte == .ascii.tab {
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
        isBlank = next == nil || next == .ascii.lf
    }
}
