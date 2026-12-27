import ASCII
import Parser

extension CommonMark.Parser.Grammar {
    struct Heading: Parsing {}
}

extension CommonMark.Parser.Grammar.Heading {
    typealias Input = CommonMark.Parser.Grammar.Input

    typealias Output = (level: Int, length: Int)

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) -> Output {
        let start = input.index
        guard let hashes = input.run(minimum: 1, maximum: 6, where: { $0 == .ascii.numberSign }) else {
            throw .mismatch
        }
        let level = hashes.count
        switch input.first {
        case nil, .ascii.lf:
            return (level, level &+ 1)

        case .ascii.space, .ascii.tab:
            input.spacesOrTabs()
            return (level, input.index &- start)

        default:
            throw .mismatch
        }
    }
}
