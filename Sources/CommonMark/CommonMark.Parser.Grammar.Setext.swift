import ASCII
import Parser

extension CommonMark.Parser.Grammar {
    struct Setext: Parsing {}
}

extension CommonMark.Parser.Grammar.Setext {
    typealias Input = CommonMark.Parser.Grammar.Input

    typealias Output = Int

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) -> Output {
        guard let character = input.first, character == .ascii.equalsSign || character == .ascii.hyphen,
            input.run(minimum: 1, where: { $0 == character }) != nil
        else { throw .mismatch }
        input.spacesOrTabs()
        guard input.isLineEnd else { throw .mismatch }
        return character == .ascii.equalsSign ? 1 : 2
    }
}
