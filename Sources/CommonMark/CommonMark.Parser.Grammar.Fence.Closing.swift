import ASCII
import Parser

extension CommonMark.Parser.Grammar.Fence {
    struct Closing: Parsing {
        let character: Byte
    }
}

extension CommonMark.Parser.Grammar.Fence.Closing {
    typealias Input = ArraySlice<Byte>

    typealias Output = Int

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) -> Output {
        let character = character
        guard let fence = try? Grammar.run(Cardinal(3)..., { $0 == character }).parse(&input) else { throw .mismatch }
        Grammar.spacesOrTabs(&input)
        guard Grammar.isLineEnd(input) else { throw .mismatch }
        return fence.count
    }
}
