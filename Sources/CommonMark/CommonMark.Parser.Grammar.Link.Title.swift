import ASCII
import Parser

extension CommonMark.Parser.Grammar.Link {
    struct Title: Parsing {}
}

extension CommonMark.Parser.Grammar.Link.Title {
    typealias Input = ArraySlice<Byte>

    typealias Output = ArraySlice<Byte>

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) -> Output {
        guard
            let open = try? Grammar.byte({
                $0 == .ascii.quotationMark || $0 == .ascii.apostrophe || $0 == .ascii.leftParenthesis
            }).parse(&input)
        else { throw .mismatch }
        let close = open == .ascii.leftParenthesis ? Byte.ascii.rightParenthesis : open
        let whole = input
        let start = input.startIndex
        while let byte = input.first {
            if byte == .ascii.backslash, Grammar.Scan.isPunctuation(input.dropFirst().first) {
                input = input.dropFirst(2)
            } else if byte == close {
                let raw = whole[start..<input.startIndex]
                input = input.dropFirst()
                return raw
            } else if open == .ascii.leftParenthesis, byte == .ascii.leftParenthesis {
                throw .mismatch
            } else {
                input = input.dropFirst()
            }
        }
        throw .mismatch
    }
}
