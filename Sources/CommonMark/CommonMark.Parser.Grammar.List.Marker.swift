import ASCII
import Cursor
import Parser

extension CommonMark.Parser.Grammar.List {
    struct Marker: Parsing {
        let interruptsParagraph: Bool
    }
}

extension CommonMark.Parser.Grammar.List.Marker {
    typealias Input = ArraySlice<Byte>

    typealias Output = (length: Int, marker: CommonMark.Parser.Node.Marker)

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) -> Output {
        let start = input.startIndex
        let marker: CommonMark.Parser.Node.Marker
        if let bullet = try? Grammar.byte({ $0 == .ascii.asterisk || $0 == .ascii.hyphen || $0 == .ascii.plusSign }).parse(&input) {
            marker = .init(bullet: bullet, start: 0, delimiter: nil, padding: 0, offset: 0)
        } else if let number = try? ASCII.Decimal.Parser<Input, Int>(count: .atMost(9)).parse(&input),
            !(interruptsParagraph && number != 1),
            let delimiter = try? Grammar.byte({ $0 == .ascii.period || $0 == .ascii.rightParenthesis }).parse(&input)
        {
            marker = .init(bullet: nil, start: number, delimiter: delimiter, padding: 0, offset: 0)
        } else {
            throw .mismatch
        }
        guard let after = input.first, Grammar.Scan.isWhitespace(after) else { throw .mismatch }
        if interruptsParagraph {
            var rest = input
            Grammar.spacesOrTabs(&rest)
            guard !Grammar.isLineEnd(rest) else { throw .mismatch }
        }
        return (input.startIndex - start, marker)
    }
}
