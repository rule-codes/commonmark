import ASCII

extension CommonMark.Parser {
    struct Line: ~Escapable {
        let bytes: Span<Byte>
        var position = Position()

        @_lifetime(copy bytes)
        init(bytes: Span<Byte>) {
            self.bytes = bytes
        }
    }
}

extension CommonMark.Parser.Line {
    var offset: Int { position.offset }

    var column: Int { position.column }

    var nextNonspace: Int { position.nextNonspace }

    var indent: Int { position.indent }

    var isBlank: Bool { position.isBlank }

    var isIndented: Bool { position.indent >= 4 }

    var content: Span<Byte> {
        @_lifetime(copy self)
        get { CommonMark.Parser.Scan.part(bytes, CommonMark.Parser.Scan.range(min(position.nextNonspace, bytes.count), bytes.count)) }
    }

    func byte(at index: Int) -> Byte? {
        CommonMark.Parser.Scan.byte(bytes, index)
    }

    mutating func advance(by count: Int, columns: Bool) {
        position.advance(by: count, columns: columns, in: bytes)
    }

    mutating func advanceToNextNonspace() {
        position.advance(by: position.nextNonspace &- position.offset, columns: false, in: bytes)
    }

    mutating func findNextNonspace() {
        position.findNextNonspace(in: bytes)
    }

    mutating func restore(offset: Int, column: Int) {
        position.offset = offset
        position.column = column
        position.partiallyConsumedTab = false
    }
}
