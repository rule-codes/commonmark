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
        if Grammar.literal("<?").attempt(&input) != nil {
            return try Self.through("?>", &input)
        }
        if Grammar.literal("<!--").attempt(&input) != nil {
            if Grammar.literal(">").attempt(&input) != nil { return }
            if Grammar.literal("->").attempt(&input) != nil { return }
            return try Self.through("-->", &input)
        }
        if Grammar.literal("<![CDATA[").attempt(&input) != nil {
            return try Self.through("]]>", &input)
        }
        if Grammar.literal("<!").attempt(&input) != nil {
            guard Grammar.byte({ Grammar.Scan.isLetter($0) }).attempt(&input) != nil else { throw .mismatch }
            return try Self.through(">", &input)
        }
        try Grammar.HTML.Open().parse(&input)
    }

    static func through(_ terminator: String, _ input: inout Input) throws(Failure) {
        guard Grammar.through(terminator).attempt(&input) != nil else { throw .mismatch }
    }
}
