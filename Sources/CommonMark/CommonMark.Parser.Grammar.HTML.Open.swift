import ASCII
import Parser

extension CommonMark.Parser.Grammar.HTML {
    struct Open: Parsing {}
}

extension CommonMark.Parser.Grammar.HTML.Open {
    typealias Input = ArraySlice<Byte>

    typealias Output = Void

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) {
        guard (try? Grammar.literal("<").parse(&input)) != nil else { throw .mismatch }
        _ = try Grammar.HTML.Name().parse(&input)
        while true {
            var attribute = input
            Grammar.HTML.whitespace(&attribute)
            guard attribute.startIndex > input.startIndex,
                Grammar.HTML.Attribute.starts(attribute.first)
            else { break }
            try Grammar.HTML.Attribute().parse(&attribute)
            input = attribute
        }
        Grammar.HTML.whitespace(&input)
        _ = try? Grammar.literal("/").parse(&input)
        guard (try? Grammar.literal(">").parse(&input)) != nil else { throw .mismatch }
    }
}
