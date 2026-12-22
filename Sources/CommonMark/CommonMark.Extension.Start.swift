public import ASCII

extension CommonMark.Extension {
    public protocol Start: Sendable {
        associatedtype State: Sendable
        func open(_ line: Span<Byte>, after paragraph: Span<Byte>, in place: Place) -> Match<State>?
        func read(_ line: Span<Byte>, into state: inout State) -> Content
        func finish(
            _ state: State,
            blocks: [CommonMark.Block],
            inlines: (String) -> [CommonMark.Inline]
        ) -> CommonMark.Block
    }
}

extension CommonMark.Extension.Start {
    func opening(
        _ line: Span<Byte>,
        after paragraph: Span<Byte>,
        in place: CommonMark.Extension.Place,
        index: Int
    ) -> CommonMark.Parser.Opening? {
        guard let match = open(line, after: paragraph, in: place) else { return nil }
        return CommonMark.Parser.Opening(
            block: CommonMark.Parser.Opened(start: self, index: index, state: match.state, content: match.content),
            length: match.length.map { Int(clamping: $0) },
            paragraph: match.paragraph
        )
    }
}
