import ASCII

extension CommonMark.Parser {
    enum Escape {}
}

extension CommonMark.Parser.Escape {
    typealias Scan = CommonMark.Parser.Scan

    static func unescape(_ bytes: Span<Byte>) -> String {
        var plain = true
        for index in bytes.indices where bytes[index] == .ascii.backslash || bytes[index] == .ascii.ampersand {
            plain = false
            break
        }
        if plain {
            return CommonMark.Parser.Text.string(bytes)
        }
        var result: [Byte] = []
        result.reserveCapacity(bytes.count)
        var index = 0
        while index < bytes.count {
            let byte = bytes[index]
            if byte == .ascii.backslash, Scan.isPunctuation(Scan.byte(bytes, index + 1)) {
                result.append(bytes[index + 1])
                index += 2
            } else if byte == .ascii.ampersand, let entity = reference(bytes, at: index) {
                CommonMark.Parser.Text.append(entity.output, to: &result)
                index = entity.end
            } else {
                result.append(byte)
                index += 1
            }
        }
        return CommonMark.Parser.Text.string(result.span)
    }

    static func reference(_ bytes: Span<Byte>, at start: Int) -> (output: String, end: Int)? {
        CommonMark.Parser.Grammar.Reference.Numeric().match(bytes, at: start)
            ?? CommonMark.Parser.Grammar.Reference.Entity().match(bytes, at: start)
    }
}
