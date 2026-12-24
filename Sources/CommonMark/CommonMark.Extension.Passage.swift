public import ASCII
public import Text

extension CommonMark.Extension {
    public struct Passage: Sendable, Hashable {
        public private(set) var bytes: [Byte] = []
        var origin: CommonMark.Parser.Origin?

        public init() {}
    }
}

extension CommonMark.Extension.Passage {
    public var range: Text.Range? {
        origin?.range(0, bytes.count)
    }

    public mutating func append(_ part: Range<Int>, of line: CommonMark.Extension.Line) {
        if let start = line.start {
            origin = origin ?? CommonMark.Parser.Origin()
            origin?.append(at: bytes.count, start + part.lowerBound)
        }
        if bytes.isEmpty { bytes.reserveCapacity(part.count) }
        for index in part {
            bytes.append(line.bytes[index])
        }
    }

    public mutating func breakLine() {
        if let origin {
            self.origin?.append(at: bytes.count, origin.end(of: bytes.count))
        }
        bytes.append(.ascii.lf)
    }
}
