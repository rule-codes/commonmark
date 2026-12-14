import ASCII
import Parser

extension CommonMark.Parser.Grammar.HTML {
    struct Name: Parsing {}
}

extension CommonMark.Parser.Grammar.HTML.Name {
    typealias Input = ArraySlice<Byte>

    typealias Output = [Byte]

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) -> Output {
        guard let first = try? Grammar.byte({ Grammar.Scan.isLetter($0) }).parse(&input),
            let rest = try? Grammar.run(Cardinal.zero..., { Grammar.Scan.isAlphanumeric($0) || $0 == .ascii.hyphen }).parse(&input)
        else { throw .mismatch }
        return ([first] + rest).map(Grammar.Scan.lowercased)
    }
}
