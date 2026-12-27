import ASCII
import Parser

extension CommonMark.Parser.Grammar.Link {
    struct Title: Parsing {}
}

extension CommonMark.Parser.Grammar.Link.Title {
    typealias Input = CommonMark.Parser.Grammar.Input

    typealias Output = Range<Int>

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) -> Output {
        guard
            let open = input.take(where: {
                $0 == .ascii.quotationMark || $0 == .ascii.apostrophe || $0 == .ascii.leftParenthesis
            })
        else { throw .mismatch }
        let close = open == .ascii.leftParenthesis ? Byte.ascii.rightParenthesis : open
        let start = input.index
        while let byte = input.first {
            if byte == .ascii.backslash, Grammar.Scan.isPunctuation(input.second) {
                input.advance(by: 2)
            } else if byte == close {
                let raw = input.range(from: start)
                input.advance()
                return raw
            } else if open == .ascii.leftParenthesis, byte == .ascii.leftParenthesis {
                throw .mismatch
            } else {
                input.advance()
            }
        }
        throw .mismatch
    }
}
