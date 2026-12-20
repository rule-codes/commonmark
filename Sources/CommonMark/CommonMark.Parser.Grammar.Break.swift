import ASCII
import Parser

extension CommonMark.Parser.Grammar {
    struct Break: Parsing {}
}

extension CommonMark.Parser.Grammar.Break {
    typealias Input = ArraySlice<Byte>

    typealias Output = Void

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) {
        guard let character = input.first,
            character == .ascii.asterisk || character == .ascii.hyphen || character == .ascii.underscore,
            let line = Grammar.run(Cardinal.zero..., { $0 == character || Grammar.Scan.isSpaceOrTab($0) }).attempt(&input),
            input.first == nil || input.first == .ascii.lf,
            line.count(where: { $0 == character }) >= 3
        else { throw .mismatch }
    }
}
