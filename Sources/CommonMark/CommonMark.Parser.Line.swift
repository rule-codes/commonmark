public import ASCII
public import Cardinal

extension CommonMark.Parser {
    public struct Line: Sendable {
        public let bytes: [Byte]
        var position = Position()

        public init(bytes: [Byte]) {
            self.bytes = bytes
        }
    }
}

extension CommonMark.Parser.Line {
    public internal(set) var offset: Int {
        get { position.offset }
        set { position.offset = newValue }
    }

    public internal(set) var column: Int {
        get { position.column }
        set { position.column = newValue }
    }

    public internal(set) var nextNonspace: Int {
        get { position.nextNonspace }
        set { position.nextNonspace = newValue }
    }

    public internal(set) var indent: Int {
        get { position.indent }
        set { position.indent = newValue }
    }

    public internal(set) var isBlank: Bool {
        get { position.isBlank }
        set { position.isBlank = newValue }
    }

    public var isIndented: Bool { position.indent >= 4 }

    public func byte(at index: Cardinal) -> Byte? {
        let index = Int(clamping: index)
        return index < bytes.count ? bytes[index] : nil
    }

    public var remainder: ArraySlice<Byte> {
        bytes[min(position.offset, bytes.count)...]
    }

    public var content: ArraySlice<Byte> {
        bytes[min(position.nextNonspace, bytes.count)...]
    }

    public mutating func advance(by count: Cardinal, in unit: Unit) {
        position.advance(by: Int(clamping: count), columns: unit == .columns, in: bytes.span)
    }

    public mutating func advanceToNextNonspace() {
        position.advance(by: position.nextNonspace - position.offset, columns: false, in: bytes.span)
    }

    public mutating func advanceToEnd() {
        position.advance(by: bytes.count - position.offset, columns: false, in: bytes.span)
        position.findNextNonspace(in: bytes.span)
    }

    public mutating func findNextNonspace() {
        position.findNextNonspace(in: bytes.span)
    }
}
