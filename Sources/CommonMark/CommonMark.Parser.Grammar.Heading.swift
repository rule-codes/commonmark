import ASCII
import Parser

extension CommonMark.Parser.Grammar {
    struct Heading: Parsing {}
}

extension CommonMark.Parser.Grammar.Heading {
    typealias Input = ArraySlice<Byte>

    typealias Output = (level: Int, length: Int)

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) -> Output {
        let start = input.startIndex
        guard let hashes = try? Grammar.run(Cardinal.one...Cardinal(6), { $0 == .ascii.numberSign }).parse(&input) else {
            throw .mismatch
        }
        let level = hashes.count
        switch input.first {
        case nil, .ascii.lf:
            return (level, level + 1)

        case .ascii.space, .ascii.tab:
            Grammar.spacesOrTabs(&input)
            return (level, input.startIndex - start)

        default:
            throw .mismatch
        }
    }
}
