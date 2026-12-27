import ASCII
import Parser

extension CommonMark.Parser.Grammar {
    struct Break: Parsing {}
}

extension CommonMark.Parser.Grammar.Break {
    typealias Input = CommonMark.Parser.Grammar.Input

    typealias Output = Void

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) {
        guard let character = input.first,
            character == .ascii.asterisk || character == .ascii.hyphen || character == .ascii.underscore,
            let line = input.run(minimum: 0, where: { $0 == character || Grammar.Scan.isSpaceOrTab($0) }),
            input.first == nil || input.first == .ascii.lf
        else { throw .mismatch }
        var marks = 0
        for index in line where Grammar.Scan.byte(input.bytes, index) == character {
            marks &+= 1
        }
        guard marks >= 3 else { throw .mismatch }
    }
}
