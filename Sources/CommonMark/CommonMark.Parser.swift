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

    static func lines(of text: String) -> [[UInt8]] {
        var lines: [[UInt8]] = []
        var current: [UInt8] = []
        var previousWasReturn = false
        for byte in text.utf8 {
            switch byte {
            case 0x0A:
                if previousWasReturn {
                    previousWasReturn = false
                    continue
                }
                current.append(0x0A)
                lines.append(current)
                current = []

            case 0x0D:
                current.append(0x0A)
                lines.append(current)
                current = []
                previousWasReturn = true
                continue

            case 0x00:
                current.append(contentsOf: [0xEF, 0xBF, 0xBD])

            default:
                current.append(byte)
            }
            previousWasReturn = false
        }
        if !current.isEmpty {
            current.append(0x0A)
            lines.append(current)
        }
        return lines
    }
}
