import ASCII
import Text

extension CommonMark {
    public struct Parser: Sendable {
        public var starts: [any CommonMark.Extension.Start]
        public var delimiters: [any CommonMark.Extension.Delimiter]
        public var punctuation: Punctuation

        public init(punctuation: Punctuation = .literal) {
            self.starts = []
            self.delimiters = []
            self.punctuation = punctuation
        }
    }
}

extension CommonMark.Parser {
    public func parse(_ text: String) -> [CommonMark.Node] {
        text.utf8.span.bytes { source in
            var blocks = Blocks(parser: self, isLocated: false)
            blocks.process(source)
            var output = Output()
            blocks.emit(source, into: &output)
            return output.nodes.array
        }
    }

    public func located(_ text: String) -> CommonMark.Document {
        text.utf8.span.bytes { source in
            var blocks = Blocks(parser: self, isLocated: true)
            blocks.process(source)
            var output = Output()
            blocks.emit(source, into: &output)
            return CommonMark.Document(
                output.nodes.array,
                extents: output.extents,
                lines: Text::Text.Line.Map(validatingLineStarts: blocks.lineStarts)
            )
        }
    }

    public func extent(of part: Range<Int>, of text: CommonMark.Extent, in source: String) -> CommonMark.Extent {
        source.utf8.span.bytes { source in
            let base = Origin.offset(text.range.start)
            let bytes = source.extracting(base..<Origin.offset(text.range.end))
            var inlines = Inlines(bytes, parser: self, references: References(), origin: nil)
            let part = inlines.source(of: part)
            return CommonMark.Extent(Origin.range(base + part.lowerBound, base + part.upperBound))
        }
    }
}
