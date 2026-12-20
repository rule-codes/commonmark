import ASCII

extension CommonMark.Parser.Line {
    struct Position: Sendable {
        var offset = 0
        var column = 0
        var nextNonspace = 0
        var nextNonspaceColumn = 0
        var indent = 0
        var isBlank = false
        var partiallyConsumedTab = false
    }
}

extension CommonMark.Parser.Line.Position {
    mutating func advance(by count: Int, columns: Bool, in bytes: Span<Byte>) {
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

    mutating func findNextNonspace(in bytes: Span<Byte>) {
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
        let next: Byte? = nextNonspace < bytes.count ? bytes[nextNonspace] : nil
        isBlank = next == nil || next == .ascii.lf
    }

    func clamped(to count: Int) -> Self {
        var position = self
        position.offset = min(offset, count)
        position.nextNonspace = min(nextNonspace, count)
        return position
    }
}
