import ASCII
import Parser

extension CommonMark.Parser.Grammar.HTML {
    struct Name: Parsing {}
}

extension CommonMark.Parser.Grammar.HTML.Name {
    typealias Input = CommonMark.Parser.Grammar.Input

    typealias Output = Range<Int>

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) -> Output {
        let start = input.index
        guard input.take(where: { Grammar.Scan.isLetter($0) }) != nil,
            input.run(minimum: 0, where: { Grammar.Scan.isAlphanumeric($0) || $0 == .ascii.hyphen }) != nil
        else { throw .mismatch }
        return input.range(from: start)
    }
}
