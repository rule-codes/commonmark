import Cardinal

extension CommonMark.Extension {
    public protocol Start: Sendable {
        associatedtype State: Sendable
        func open(_ line: Line, after paragraph: Line, in place: Place) -> Match<State>?
        func read(_ line: Line, into state: inout State) -> Content
        func finish(
            _ state: State,
            blocks: CommonMark.Located<[CommonMark.Block]>,
            inlines: (Passage) -> CommonMark.Located<[CommonMark.Inline]>
        ) -> CommonMark.Located<CommonMark.Block>
    }
}

extension CommonMark.Extension.Start {
    func opening(
        _ line: CommonMark.Extension.Line,
        after paragraph: CommonMark.Extension.Line,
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
