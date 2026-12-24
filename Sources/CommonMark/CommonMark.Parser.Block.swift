extension CommonMark.Parser {
    protocol Block: Sendable {
        var index: Int { get }
        var content: CommonMark.Extension.Content { get }
        var indentation: Int? { get set }
        mutating func read(_ line: CommonMark.Extension.Line)
        func finish(
            _ blocks: CommonMark.Located<[CommonMark.Block]>,
            inlines: (CommonMark.Extension.Passage) -> CommonMark.Located<[CommonMark.Inline]>
        ) -> CommonMark.Located<CommonMark.Block>
    }
}
