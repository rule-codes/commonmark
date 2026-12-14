import ASCII
import Parser

extension CommonMark.Parser.Grammar.HTML {
    struct Inline: Parsing {}
}

extension CommonMark.Parser.Grammar.HTML.Inline {
    typealias Input = ArraySlice<Byte>

    typealias Output = Void

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) {
        if Grammar.starts(input, with: "</") {
            return try Grammar.HTML.Closing().parse(&input)
        }
        if (try? Grammar.literal("<?").parse(&input)) != nil {
            return try Self.through("?>", &input)
        }
        if (try? Grammar.literal("<!--").parse(&input)) != nil {
            if (try? Grammar.literal(">").parse(&input)) != nil { return }
            if (try? Grammar.literal("->").parse(&input)) != nil { return }
            return try Self.through("-->", &input)
        }
        if (try? Grammar.literal("<![CDATA[").parse(&input)) != nil {
            return try Self.through("]]>", &input)
        }
        if (try? Grammar.literal("<!").parse(&input)) != nil {
            guard (try? Grammar.byte({ Grammar.Scan.isLetter($0) }).parse(&input)) != nil else { throw .mismatch }
            return try Self.through(">", &input)
        }
        try Grammar.HTML.Open().parse(&input)
    }

    static func through(_ terminator: String, _ input: inout Input) throws(Failure) {
        guard (try? Grammar.through(terminator).parse(&input)) != nil else { throw .mismatch }
    }
}
