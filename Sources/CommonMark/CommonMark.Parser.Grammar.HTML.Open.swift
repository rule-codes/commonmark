import ASCII
import Parser

extension CommonMark.Parser.Grammar.HTML {
    struct Open: Parsing {}
}

extension CommonMark.Parser.Grammar.HTML.Open {
    typealias Input = CommonMark.Parser.Grammar.Input

    typealias Output = Void

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) {
        guard input.take(.ascii.lessThanSign) else { throw .mismatch }
        _ = try Grammar.HTML.Name().parse(&input)
        while true {
            var attribute = input
            Grammar.HTML.whitespace(&attribute)
            guard attribute.index > input.index,
                Grammar.HTML.Attribute.starts(attribute.first)
            else { break }
            try Grammar.HTML.Attribute().parse(&attribute)
            input = attribute
        }
        Grammar.HTML.whitespace(&input)
        _ = input.take(.ascii.slash)
        guard input.take(.ascii.greaterThanSign) else { throw .mismatch }
    }
}
