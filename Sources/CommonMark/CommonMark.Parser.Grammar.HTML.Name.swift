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
        guard let first = Grammar.byte({ Grammar.Scan.isLetter($0) }).attempt(&input),
            let rest = Grammar.run(Cardinal.zero..., { Grammar.Scan.isAlphanumeric($0) || $0 == .ascii.hyphen }).attempt(&input)
        else { throw .mismatch }
        return ([first] + rest).map(Grammar.Scan.lowercased)
    }
}
