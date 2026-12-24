import Text

extension CommonMark.Parser {
    struct Origin: Sendable, Hashable {
        var shift = 0
        var runs: [Run] = []
    }
}

extension CommonMark.Parser.Origin {
    mutating func append(at offset: Int, _ source: Int) {
        if let last = runs.last {
            if last.source + offset - last.offset == source { return }
            if last.offset == offset { runs.removeLast() }
        }
        runs.append(Run(offset: offset, source: source))
    }

    func position(of offset: Int) -> Int {
        let offset = offset + shift
        guard !runs.isEmpty else { return offset }
        var low = 0
        var high = runs.count
        while high - low > 1 {
            let middle = low + (high - low) / 2
            if runs[middle].offset <= offset { low = middle } else { high = middle }
        }
        return runs[low].source + offset - runs[low].offset
    }

    func end(of offset: Int) -> Int {
        offset > 0 ? position(of: offset - 1) + 1 : position(of: offset)
    }

    func range(_ lower: Int, _ upper: Int) -> Text::Text.Range {
        let start = position(of: lower)
        return Self.range(start, upper > lower ? end(of: upper) : start)
    }

    static func range(_ start: Int, _ end: Int) -> Text::Text.Range {
        do throws(Text::Text.Range.Error) {
            return try Text::Text.Range(start: position(start), end: position(end))
        } catch {
            preconditionFailure("A range ends before it starts: \(error)")
        }
    }

    static func position(_ offset: Int) -> Text::Text.Position {
        Text::Text.Position(_unchecked: Ordinal(UInt(offset)))
    }

    static func offset(_ position: Text::Text.Position) -> Int {
        Int(bitPattern: position)
    }
}
