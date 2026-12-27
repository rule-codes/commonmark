import ASCII

extension CommonMark.Parser.Grammar {
    enum HTML {}
}

extension CommonMark.Parser.Grammar.HTML {
    static func whitespace(_ input: inout CommonMark.Parser.Grammar.Input) {
        input.index = CommonMark.Parser.Link.spacesWithOneLineEnd(input.bytes, from: input.index)
    }
}
