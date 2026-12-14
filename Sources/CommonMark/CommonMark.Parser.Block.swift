extension CommonMark.Parser {
    public protocol Block: Sendable {
        var isContainer: Bool { get }
        var acceptsLines: Bool { get }
        var isInterruptible: Bool { get }
        mutating func `continue`(_ line: inout Line) -> Continuation
        func closes(_ line: Line) -> Bool
        mutating func add(_ line: Line)
        func finish(
            _ blocks: [CommonMark.Block],
            inlines: (String) -> [CommonMark.Inline]
        ) -> CommonMark.Block
    }
}

extension CommonMark.Parser.Block {
    public func closes(_ line: CommonMark.Parser.Line) -> Bool { false }
}
