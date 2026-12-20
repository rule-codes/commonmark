import ASCII
import Parser

extension CommonMark.Parser.Grammar.HTML {
    struct Block: Parsing {
        let interruptsParagraph: Bool
    }
}

extension CommonMark.Parser.Grammar.HTML.Block {
    typealias Input = CommonMark.Parser.Grammar.Input

    typealias Output = Int

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    static let raw: [StaticString] = ["script", "pre", "style", "textarea"]

    static let blocks: [StaticString] = [
        "address", "article", "aside", "base", "basefont", "blockquote", "body", "caption", "center",
        "col", "colgroup", "dd", "details", "dialog", "dir", "div", "dl", "dt", "fieldset", "figcaption",
        "figure", "footer", "form", "frame", "frameset", "h1", "h2", "h3", "h4", "h5", "h6", "head",
        "header", "hr", "html", "iframe", "legend", "li", "link", "main", "menu", "menuitem", "nav",
        "noframes", "ol", "optgroup", "option", "p", "param", "search", "section", "summary", "table",
        "tbody", "td", "tfoot", "th", "thead", "title", "tr", "track", "ul",
    ]

    static func ends(_ input: borrowing Input) -> Bool {
        input.first == nil || input.first == .ascii.greaterThanSign || input.first.map(Grammar.Scan.isWhitespace) == true
    }

    static func named(_ names: [StaticString], _ bytes: Span<Byte>, _ range: Range<Int>) -> Bool {
        for name in names where Grammar.Scan.equals(bytes, range, ignoringCase: name) {
            return true
        }
        return false
    }

    func parse(_ input: inout Input) throws(Failure) -> Output {
        let start = input
        guard input.take(.ascii.lessThanSign) else { throw .mismatch }
        var name = input
        if let tag = Grammar.HTML.Name().attempt(&name), Self.named(Self.raw, input.bytes, tag), Self.ends(name) {
            return 1
        }
        if start.starts(with: "<!--") { return 2 }
        if start.starts(with: "<?") { return 3 }
        var declaration = start
        if declaration.take("<!"), Grammar.Scan.isLetter(declaration.first) { return 4 }
        if start.starts(with: "<![CDATA[") { return 5 }
        var block = input
        _ = block.take(.ascii.slash)
        if let tag = Grammar.HTML.Name().attempt(&block), Self.named(Self.blocks, input.bytes, tag),
            Self.ends(block) || block.starts(with: "/>")
        {
            return 6
        }
        guard !interruptsParagraph else { throw .mismatch }
        var tag = start
        if input.first == .ascii.slash {
            try Grammar.HTML.Closing().parse(&tag)
        } else {
            var probe = input
            guard let name = Grammar.HTML.Name().attempt(&probe), !Self.named(Self.raw, input.bytes, name) else { throw .mismatch }
            try Grammar.HTML.Open().parse(&tag)
        }
        tag.spacesOrTabs()
        guard tag.isLineEnd else { throw .mismatch }
        return 7
    }
}
