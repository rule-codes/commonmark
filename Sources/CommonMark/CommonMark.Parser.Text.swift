import ASCII

extension CommonMark.Parser {
    enum Text {}
}

extension CommonMark.Parser.Text {
    static func string(_ bytes: Span<Byte>) -> String {
        for index in bytes.indices where bytes[index] == .ascii.nul {
            return replacing(bytes)
        }
        return bytes.withUnsafeBufferPointer { buffer in
            unsafe buffer.withMemoryRebound(to: UInt8.self) { units in
                unsafe String(decoding: units, as: UTF8.self)
            }
        }
    }

    static func replacing(_ bytes: Span<Byte>) -> String {
        var result: [Byte] = []
        result.reserveCapacity(bytes.count + 2)
        for index in bytes.indices {
            if bytes[index] == .ascii.nul {
                result.append(Byte(bitPattern: 0xEF))
                result.append(Byte(bitPattern: 0xBF))
                result.append(Byte(bitPattern: 0xBD))
            } else {
                result.append(bytes[index])
            }
        }
        return string(result.span)
    }

    static func append(_ string: String, to bytes: inout [Byte]) {
        for unit in string.utf8 {
            bytes.append(Byte(bitPattern: unit))
        }
    }
}

extension CommonMark.Parser.Text {
    static func trimmed(_ string: String) -> String {
        let utf8 = string.utf8
        var start = utf8.startIndex
        var end = utf8.endIndex
        while start < end, CommonMark.Parser.Scan.isWhitespace(Byte(bitPattern: utf8[start])) {
            start = utf8.index(after: start)
        }
        while end > start, CommonMark.Parser.Scan.isWhitespace(Byte(bitPattern: utf8[utf8.index(before: end)])) {
            end = utf8.index(before: end)
        }
        if start == utf8.startIndex, end == utf8.endIndex {
            return string
        }
        return String(string[start..<end])
    }
}
