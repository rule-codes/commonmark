public import ASCII
public import Text

extension CommonMark.Extension {
    public struct Line: ~Escapable, Sendable {
        public let bytes: Span<Byte>
        let start: Int?

        @_lifetime(copy bytes)
        public init(_ bytes: Span<Byte>, at start: Text.Position? = nil) {
            self.bytes = bytes
            self.start = start.map(CommonMark.Parser.Origin.offset)
        }

        @_lifetime(copy bytes)
        init(_ bytes: Span<Byte>, start: Int?) {
            self.bytes = bytes
            self.start = start
        }
    }
}

extension CommonMark.Extension.Line {
    public func range(of part: Range<Int>) -> Text.Range? {
        start.map { CommonMark.Parser.Origin.range($0 + part.lowerBound, $0 + part.upperBound) }
    }
}
