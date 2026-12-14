import ASCII
import Parser

extension CommonMark.Parser.Grammar.HTML {
    struct Closing: Parsing {}
}

extension CommonMark.Parser.Grammar.HTML.Closing {
    typealias Input = ArraySlice<Byte>

    typealias Output = Void

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) {
        guard (try? Grammar.literal("</").parse(&input)) != nil else { throw .mismatch }
        _ = try Grammar.HTML.Name().parse(&input)
        Grammar.HTML.whitespace(&input)
        guard (try? Grammar.literal(">").parse(&input)) != nil else { throw .mismatch }
    }
}
