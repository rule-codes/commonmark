import ASCII

extension CommonMark.Parser.Grammar {
    enum HTML {}
}

extension CommonMark.Parser.Grammar.HTML {
    static func whitespace(_ input: inout CommonMark.Parser.Grammar.Input) {
        var lineEnds = 0
        while let byte = input.first {
            if byte == .ascii.lf {
                lineEnds += 1
                if lineEnds > 1 { break }
            } else if !CommonMark.Parser.Scan.isSpaceOrTab(byte) {
                break
            }
            input = input.dropFirst()
        }
    }
}
