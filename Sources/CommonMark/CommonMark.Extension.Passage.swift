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

    public mutating func append(_ line: CommonMark.Extension.Line) {
        place(at: line.start)
        if bytes.isEmpty { bytes.reserveCapacity(line.bytes.count) }
        for index in line.bytes.indices {
            bytes.append(line.bytes[index])
        }
    }

    public mutating func breakLine() {
        bytes.append(.ascii.lf)
    }

    mutating func place(at start: Int?) {
        if bytes.isEmpty { origin = CommonMark.Parser.Origin() }
        guard let start, let last = origin, bytes.isEmpty || last.position(of: bytes.count &- 1) <= start else {
            origin = nil
            return
        }
        origin?.append(at: bytes.count, start)
    }
}
