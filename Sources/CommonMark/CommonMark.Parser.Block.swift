import ASCII

extension CommonMark.Parser {
    protocol Block: Sendable {
        var index: Int { get }
        var content: CommonMark.Extension.Content { get }
        var indentation: Int? { get set }
        mutating func read(_ line: Span<Byte>)
        func finish(
            _ blocks: [CommonMark.Block],
            inlines: (String) -> [CommonMark.Inline]
        ) -> CommonMark.Block
    }
}
