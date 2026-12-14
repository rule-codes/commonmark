import ASCII

extension CommonMark {
    public struct Parser: Sendable {
        public var starts: [any Start]
        public var delimiters: [any Delimiter]
        public var punctuation: Punctuation

        public init(
            starts: [any Start] = [],
            delimiters: [any Delimiter] = [],
            punctuation: Punctuation = .literal
        ) {
            self.starts = starts
            self.delimiters = delimiters
            self.punctuation = punctuation
        }
    }
}

extension CommonMark.Parser {
    public func parse(_ text: String) -> CommonMark.Document {
        var blocks = Blocks(parser: self)
        let bytes = Self.lines(of: text)
        for line in bytes {
            blocks.process(line)
        }
        let document = blocks.finish()
        let converter = Converter(parser: self, references: blocks.references)
        return CommonMark.Document(blocks: converter.blocks(of: document))
    }

    static func lines(of text: String) -> [[Byte]] {
        var lines: [[Byte]] = []
        var current: [Byte] = []
        var previousWasReturn = false
        for byte in [Byte](utf8: text) {
            switch byte {
            case .ascii.lf:
                if previousWasReturn {
                    previousWasReturn = false
                    continue
                }
                current.append(.ascii.lf)
                lines.append(current)
                current = []

            case .ascii.cr:
                current.append(.ascii.lf)
                lines.append(current)
                current = []
                previousWasReturn = true
                continue

            case .ascii.nul:
                current.append(contentsOf: [Byte](utf8: "\u{FFFD}"))

            default:
                current.append(byte)
            }
            previousWasReturn = false
        }
        if !current.isEmpty {
            current.append(.ascii.lf)
            lines.append(current)
        }
        return lines
    }
}
