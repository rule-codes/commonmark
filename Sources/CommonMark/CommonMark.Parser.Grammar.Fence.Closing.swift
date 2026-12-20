import ASCII
import Parser

extension CommonMark.Parser.Grammar.Fence {
    struct Closing: Parsing {
        let character: Byte
    }
}

extension CommonMark.Parser.Grammar.Fence.Closing {
    typealias Input = CommonMark.Parser.Grammar.Input

    typealias Output = Int

    typealias Failure = CommonMark.Parser.Grammar.Error

    func parse(_ input: inout Input) throws(Failure) -> Output {
        let character = character
        guard let fence = input.run(minimum: 3, where: { $0 == character }) else { throw .mismatch }
        input.spacesOrTabs()
        guard input.isLineEnd else { throw .mismatch }
        return fence.count
    }
}
