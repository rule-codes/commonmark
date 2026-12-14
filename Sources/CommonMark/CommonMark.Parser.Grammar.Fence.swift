import ASCII
import Parser

extension CommonMark.Parser.Grammar {
    struct Fence: Parsing {}
}

extension CommonMark.Parser.Grammar.Fence {
    typealias Input = ArraySlice<Byte>

    typealias Output = (character: Byte, length: Int)

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) -> Output {
        guard let character = input.first, character == .ascii.backtick || character == .ascii.tilde,
            let fence = try? Grammar.run(Cardinal(3)..., { $0 == character }).parse(&input)
        else { throw .mismatch }
        if character == .ascii.backtick {
            var info = input
            _ = try? Grammar.run(Cardinal.zero..., { $0 != .ascii.lf && $0 != .ascii.backtick }).parse(&info)
            guard info.first != .ascii.backtick else { throw .mismatch }
        }
        return (character, fence.count)
    }
}
