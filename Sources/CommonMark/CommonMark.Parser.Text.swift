import ASCII

extension CommonMark.Parser {
    enum Text {}
}

extension CommonMark.Parser.Text {
    static func string(_ bytes: Span<Byte>) -> String {
        for index in bytes.indices where bytes[index] == .ascii.nul {
            return replacing(bytes)
        }
        return bytes.withUnsafeBytes { buffer in
            unsafe String(decoding: buffer, as: UTF8.self)
        }
    }

    static func count(_ bytes: Span<Byte>) -> Int {
        var count = bytes.count
        for index in bytes.indices where bytes[index] == .ascii.nul {
            count &+= "\u{FFFD}".utf8.count &- 1
        }
        return count
    }

    static func replacing(_ bytes: Span<Byte>) -> String {
        var result: [Byte] = []
        result.reserveCapacity(bytes.count + 2)
        for index in bytes.indices {
            if bytes[index] == .ascii.nul {
                append("\u{FFFD}", to: &result)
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
        let isWhitespace = { (unit: UInt8) in CommonMark.Parser.Scan.isWhitespace(Byte(bitPattern: unit)) }
        var text = Substring(string).utf8
        while text.first.map(isWhitespace) == true { text = text.dropFirst() }
        while text.last.map(isWhitespace) == true { text = text.dropLast() }
        return String(Substring(text))
    }
}
