import ASCII

extension CommonMark.Parser.Grammar {
    struct Input: ~Escapable {
        let bytes: Span<Byte>
        var index: Int

        @_lifetime(copy bytes)
        init(_ bytes: Span<Byte>, at index: Int) {
            self.bytes = bytes
            self.index = index
        }
    }
}

extension CommonMark.Parser.Grammar.Input {
    var first: Byte? { index < bytes.count ? bytes[index] : nil }

    var second: Byte? { index + 1 < bytes.count ? bytes[index + 1] : nil }

    var isEmpty: Bool { index >= bytes.count }

    var isLineEnd: Bool { CommonMark.Parser.Scan.isLineEnd(first) }

    mutating func advance(by count: Int = 1) {
        index = min(index + count, bytes.count)
    }

    mutating func take(_ byte: Byte) -> Bool {
        guard first == byte else { return false }
        index += 1
        return true
    }

    mutating func take(where predicate: (Byte) -> Bool) -> Byte? {
        guard let byte = first, predicate(byte) else { return nil }
        index += 1
        return byte
    }

    func starts(with literal: StaticString) -> Bool {
        let count = literal.utf8CodeUnitCount
        guard index + count <= bytes.count else { return false }
        let start = unsafe literal.utf8Start
        for offset in 0..<count where unsafe start[offset] != bytes[index + offset].bitPattern {
            return false
        }
        return true
    }

    mutating func take(_ literal: StaticString) -> Bool {
        guard starts(with: literal) else { return false }
        index += literal.utf8CodeUnitCount
        return true
    }

    mutating func run(minimum: Int, maximum: Int = .max, where predicate: (Byte) -> Bool) -> Range<Int>? {
        let start = index
        var end = index
        while end < bytes.count, end - start < maximum, predicate(bytes[end]) {
            end += 1
        }
        guard end - start >= minimum else { return nil }
        index = end
        return start..<end
    }

    mutating func skip(through literal: StaticString) -> Bool {
        var probe = self
        while !probe.isEmpty {
            if probe.take(literal) {
                index = probe.index
                return true
            }
            probe.index += 1
        }
        return false
    }

    mutating func spacesOrTabs() {
        while CommonMark.Parser.Scan.isSpaceOrTab(first) {
            index += 1
        }
    }
}
