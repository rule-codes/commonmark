public import ASCII
public import Cardinal

extension CommonMark.Extension {
    public protocol Delimiter: Sendable {
        var character: Byte { get }
        func accepts(run count: Cardinal) -> Bool
        func pairs(opener: Cardinal, closer: Cardinal) -> Cardinal?
        func node(
            _ content: CommonMark.Located<[CommonMark.Inline]>,
            characters: Cardinal
        ) -> CommonMark.Located<CommonMark.Inline>
    }
}
