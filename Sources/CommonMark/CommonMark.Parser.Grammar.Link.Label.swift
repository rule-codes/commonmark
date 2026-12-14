import ASCII
import Parser

extension CommonMark.Parser.Grammar.Link {
    struct Label: Parsing {}
}

extension CommonMark.Parser.Grammar.Link.Label {
    typealias Input = ArraySlice<Byte>

    typealias Output = ArraySlice<Byte>

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) -> Output {
        guard (try? Grammar.literal("[").parse(&input)) != nil else { throw .mismatch }
        let whole = input
        let start = input.startIndex
        while let byte = input.first, byte != .ascii.leftSquareBracket, byte != .ascii.rightSquareBracket {
            input = input.dropFirst()
            if byte == .ascii.backslash, Grammar.Scan.isPunctuation(input.first) {
                input = input.dropFirst()
            }
            guard input.startIndex - start <= 999 else { throw .mismatch }
        }
        let raw = whole[start..<input.startIndex]
        guard (try? Grammar.literal("]").parse(&input)) != nil else { throw .mismatch }
        return raw
    }
}
