import ASCII

extension CommonMark.Parser {
    enum Escape {}
}

extension CommonMark.Parser.Escape {
    typealias Scan = CommonMark.Parser.Scan

    static func unescape(_ bytes: ArraySlice<Byte>) -> [Byte] {
        let source = Array(bytes)
        var result: [Byte] = []
        result.reserveCapacity(source.count)
        var index = 0
        while index < source.count {
            let byte = source[index]
            if byte == .ascii.backslash, Scan.isPunctuation(Scan.byte(source, index + 1)) {
                result.append(source[index + 1])
                index += 2
            } else if byte == .ascii.ampersand, let entity = reference(source, at: index) {
                result.append(contentsOf: entity.output)
                index = entity.end
            } else {
                result.append(byte)
                index += 1
            }
        }
        return result
    }

    static func reference(_ bytes: [Byte], at start: Int) -> (output: [Byte], end: Int)? {
        CommonMark.Parser.Grammar.Reference.Numeric().match(bytes, at: start) ?? CommonMark.Parser.Grammar.Reference.Entity().match(bytes, at: start)
    }
}
