import ASCII
import Parser

extension CommonMark.Parser.Grammar.Link {
    struct Label: Parsing {}
}

extension CommonMark.Parser.Grammar.Link.Label {
    typealias Input = CommonMark.Parser.Grammar.Input

    typealias Output = Range<Int>

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) -> Output {
        guard input.take(.ascii.leftSquareBracket) else { throw .mismatch }
        let start = input.index
        while let byte = input.first, byte != .ascii.leftSquareBracket, byte != .ascii.rightSquareBracket {
            input.advance()
            if byte == .ascii.backslash, Grammar.Scan.isPunctuation(input.first) {
                input.advance()
            }
            guard input.index &- start <= 999 else { throw .mismatch }
        }
        let raw = input.range(from: start)
        guard input.take(.ascii.rightSquareBracket) else { throw .mismatch }
        return raw
    }
}
