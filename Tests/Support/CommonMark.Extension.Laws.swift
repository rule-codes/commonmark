internal import Byte_Test_Support
public import Cardinal
public import CommonMark

extension CommonMark.Extension {
    public enum Laws {}
}

extension CommonMark.Extension.Laws {

    public static func pairs(
        _ delimiter: some CommonMark.Extension.Delimiter,
        opener: Cardinal,
        closer: Cardinal
    ) -> Bool {
        guard opener > .zero, closer > .zero, let used = delimiter.pairs(opener: opener, closer: closer) else { return true }
        return used > .zero && used <= opener && used <= closer
    }

    public static func encloses(_ delimiter: some CommonMark.Extension.Delimiter, run count: Cardinal) -> Bool {
        guard count > .zero, delimiter.accepts(run: count), delimiter.pairs(opener: count, closer: count) == count else {
            return true
        }
        let run = text([Byte](repeating: delimiter.character, count: Int(clamping: count)))
        var parser = CommonMark.Parser()
        parser.delimiters = [delimiter]
        let node = delimiter.node(.init([.text("a")]), characters: count).value
        return CommonMark.Document(parser.parse("*b*\(run)a\(run)")).blocks == [.paragraph([.emphasis([.text("b")]), node])]
    }

    public static func opens(
        _ start: some CommonMark.Extension.Start,
        within line: String,
        after paragraph: String = "",
        in place: CommonMark.Extension.Place = .document
    ) -> Bool {
        let line = [Byte](utf8: line)
        let paragraph = [Byte](utf8: paragraph)
        let first = start.open(.init(line.span), after: .init(paragraph.span), in: place)
        let second = start.open(.init(line.span), after: .init(paragraph.span), in: place)
        guard let first, let second else { return first == nil && second == nil }
        return first.content == second.content && first.length == second.length && first.paragraph == second.paragraph
            && first.length.map { $0 <= Cardinal(counting: line) } != false
    }

    public static func separates(
        _ start: some CommonMark.Extension.Start,
        _ outer: [String],
        from inner: [String]
    ) -> Bool {
        let inside = read(start, inner) {}
        let alone = read(start, outer) {}
        var kept = true
        let around = read(start, outer) { kept = kept && read(start, inner) {} == inside }
        return kept && around == alone
    }
}

extension CommonMark.Extension.Laws {

    private static func read(
        _ start: some CommonMark.Extension.Start,
        _ lines: [String],
        between: () -> Void
    ) -> CommonMark.Block? {
        guard let first = lines.first else { return nil }
        let line = [Byte](utf8: first)
        let paragraph: [Byte] = []
        guard let match = start.open(.init(line.span), after: .init(paragraph.span), in: .document) else { return nil }
        var state = match.state
        var content = match.content
        between()
        for next in lines.dropFirst() where content == .lines || content == .text {
            let line = [Byte](utf8: next)
            content = start.read(.init(line.span), into: &state)
            between()
        }
        return start.finish(state, blocks: .init([])) { passage in .init([.text(text(passage.bytes))]) }.value
    }

    private static func text(_ bytes: [Byte]) -> String {
        String(decoding: bytes, as: UTF8.self)
    }
}
