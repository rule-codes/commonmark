import ASCII
import Parser
import WHATWG_HTML
import WHATWG_HTML_Named_Character_References

extension CommonMark.Parser.Grammar.Reference {
    struct Entity: Parsing {}
}

extension CommonMark.Parser.Grammar.Reference.Entity {
    typealias Input = CommonMark.Parser.Grammar.Input

    typealias Output = String

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) -> Output {
        guard input.take(.ascii.ampersand),
            let name = input.run(minimum: 1, maximum: 32, where: { Grammar.Scan.isAlphanumeric($0) }),
            input.take(.ascii.semicolon),
            let characters = WHATWG.HTML.NamedCharacterReference.characters(
                named: CommonMark.Parser.Text.string(Grammar.Scan.part(input.bytes, Grammar.Scan.range(name.lowerBound, name.upperBound &+ 1)))
            )
        else { throw .mismatch }
        return characters
    }
}
