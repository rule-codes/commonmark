public import ASCII

extension CommonMark.Parser {
    public protocol Delimiter: Sendable {
        var character: Byte { get }
        func accepts(run count: Int) -> Bool
        func pairs(opener: Int, closer: Int) -> Int?
        func node(_ content: [CommonMark.Inline], characters: Int) -> CommonMark.Inline
    }
}
