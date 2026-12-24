extension CommonMark.Parser {
    struct Opened<Start: CommonMark.Extension.Start>: Block {
        let start: Start
        let index: Int
        var state: Start.State
        var content: CommonMark.Extension.Content
        var indentation: Int?
    }
}

extension CommonMark.Parser.Opened {
    mutating func read(_ line: CommonMark.Extension.Line) {
        content = start.read(line, into: &state)
    }

    func finish(
        _ blocks: CommonMark.Located<[CommonMark.Block]>,
        inlines: (CommonMark.Extension.Passage) -> CommonMark.Located<[CommonMark.Inline]>
    ) -> CommonMark.Located<CommonMark.Block> {
        start.finish(state, blocks: blocks, inlines: inlines)
    }
}
