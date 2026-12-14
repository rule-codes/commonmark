import ASCII
import Parser

extension CommonMark.Parser.Grammar {
    struct Setext: Parsing {}
}

extension CommonMark.Parser.Grammar.Setext {
    typealias Input = ArraySlice<Byte>

    typealias Output = Int

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) -> Output {
        guard let character = input.first, character == .ascii.equalsSign || character == .ascii.hyphen,
            (try? Grammar.run(Cardinal.one..., { $0 == character }).parse(&input)) != nil
        else { throw .mismatch }
        Grammar.spacesOrTabs(&input)
        guard Grammar.isLineEnd(input) else { throw .mismatch }
        return character == .ascii.equalsSign ? 1 : 2
    }
}
