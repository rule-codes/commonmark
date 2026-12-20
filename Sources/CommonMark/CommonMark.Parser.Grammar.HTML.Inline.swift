import ASCII
import Parser

extension CommonMark.Parser.Grammar.HTML {
    struct Inline: Parsing {}
}

extension CommonMark.Parser.Grammar.HTML.Inline {
    typealias Input = CommonMark.Parser.Grammar.Input

    typealias Output = Void

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) {
        if input.starts(with: "</") {
            return try Grammar.HTML.Closing().parse(&input)
        }
        if input.take("<?") {
            return try Self.through("?>", &input)
        }
        if input.take("<!--") {
            if input.take(.ascii.greaterThanSign) { return }
            if input.take("->") { return }
            return try Self.through("-->", &input)
        }
        if input.take("<![CDATA[") {
            return try Self.through("]]>", &input)
        }
        if input.take("<!") {
            guard input.take(where: { Grammar.Scan.isLetter($0) }) != nil else { throw .mismatch }
            return try Self.through(">", &input)
        }
        try Grammar.HTML.Open().parse(&input)
    }

    static func through(_ terminator: StaticString, _ input: inout Input) throws(Failure) {
        guard input.skip(through: terminator) else { throw .mismatch }
    }
}
