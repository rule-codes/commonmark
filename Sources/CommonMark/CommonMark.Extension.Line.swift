public import ASCII
public import Text

extension CommonMark.Extension {
    public struct Line: ~Escapable, Sendable {
        public let bytes: Span<Byte>
        let start: Int?

        @_lifetime(copy bytes)
        public init(_ bytes: Span<Byte>, at start: Text.Position? = nil) {
            self.init(bytes, start: start.map(CommonMark.Parser.Origin.offset))
        }

        @_lifetime(copy bytes)
        init(_ bytes: Span<Byte>, start: Int?) {
            self.bytes = bytes
            self.start = start.flatMap { $0 >= 0 && $0 <= Int.max / 2 - bytes.count ? $0 : nil }
        }
    }
}

extension CommonMark.Extension.Line {
    public func range(of part: Range<Int>) -> Text.Range? {
        guard let start, contains(part) else { return nil }
        return CommonMark.Parser.Origin.range(start &+ part.lowerBound, start &+ part.upperBound)
    }

    @_lifetime(copy self)
    public func part(_ range: Range<Int>) -> Self? {
        guard contains(range) else { return nil }
        return Self(CommonMark.Parser.Scan.part(bytes, range), start: start.map { $0 &+ range.lowerBound })
    }

    func contains(_ part: Range<Int>) -> Bool {
        part.lowerBound >= 0 && part.upperBound <= bytes.count
    }
}
