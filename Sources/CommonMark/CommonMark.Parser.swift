import ASCII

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
            var blocks = Blocks(parser: self)
            var start = 0
            while start < source.count {
                var end = start
                while end < source.count, source[end] != .ascii.lf, source[end] != .ascii.cr {
                    end += 1
                }
                var next = end
                if next < source.count {
                    let crlf = source[next] == .ascii.cr && next + 1 < source.count && source[next + 1] == .ascii.lf
                    next += crlf ? 2 : 1
                }
                blocks.process(source, start, end, next)
                start = next
            }
            blocks.finish(source)
            var output = Output()
            blocks.emit(source, into: &output)
            return output.nodes.array
        }
    }
}
