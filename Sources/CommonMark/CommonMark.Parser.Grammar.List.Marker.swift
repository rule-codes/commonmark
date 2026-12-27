import ASCII
import Parser

extension CommonMark.Parser.Grammar.List {
    struct Marker: Parsing {
        let interruptsParagraph: Bool
    }
}

extension CommonMark.Parser.Grammar.List.Marker {
    typealias Input = CommonMark.Parser.Grammar.Input

    typealias Output = (length: Int, marker: CommonMark.Parser.Node.Marker)

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) -> Output {
        let start = input.index
        let marker: CommonMark.Parser.Node.Marker
        if let bullet = input.take(where: { $0 == .ascii.asterisk || $0 == .ascii.hyphen || $0 == .ascii.plusSign }) {
            marker = .init(bullet: bullet, start: 0, delimiter: nil, padding: 0, offset: 0)
        } else if let number = Grammar.decimal(&input, maximum: 9),
            !(interruptsParagraph && number != 1),
            let delimiter = input.take(where: { $0 == .ascii.period || $0 == .ascii.rightParenthesis })
        {
            marker = .init(bullet: nil, start: number, delimiter: delimiter, padding: 0, offset: 0)
        } else {
            throw .mismatch
        }
        guard input.first.map(Grammar.Scan.isWhitespace) ?? true else { throw .mismatch }
        if interruptsParagraph {
            var rest = input
            rest.spacesOrTabs()
            guard !rest.isLineEnd else { throw .mismatch }
        }
        return (input.index &- start, marker)
    }
}
