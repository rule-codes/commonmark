import ASCII
import Parser
import WHATWG_HTML
import WHATWG_HTML_Tokenizer

extension CommonMark.Parser.Grammar.Reference {
    struct Entity: Parsing {}
}

extension CommonMark.Parser.Grammar.Reference.Entity {
    typealias Input = ArraySlice<Byte>

    typealias Output = [Byte]

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) -> Output {
        guard (try? Grammar.literal("&").parse(&input)) != nil,
            let name = try? Grammar.run(Cardinal.one...Cardinal(32), { Grammar.Scan.isAlphanumeric($0) }).parse(&input),
            (try? Grammar.literal(";").parse(&input)) != nil,
            let characters = WHATWG.HTML.Tokenizer.Reference.characters(named: String(decoding: name + [.ascii.semicolon], as: UTF8.self))
        else { throw .mismatch }
        return [Byte](utf8: characters)
    }
}
