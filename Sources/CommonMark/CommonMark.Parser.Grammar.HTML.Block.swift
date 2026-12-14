import ASCII
import Parser

extension CommonMark.Parser.Grammar.HTML {
    struct Block: Parsing {
        let interruptsParagraph: Bool
    }
}

extension CommonMark.Parser.Grammar.HTML.Block {
    typealias Input = ArraySlice<Byte>

    typealias Output = Int

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    static let raw: Set<[Byte]> = Set(["script", "pre", "style", "textarea"].map { [Byte](utf8: $0) })

    static let blocks: Set<[Byte]> = Set(
        [
            "address", "article", "aside", "base", "basefont", "blockquote", "body", "caption", "center",
            "col", "colgroup", "dd", "details", "dialog", "dir", "div", "dl", "dt", "fieldset", "figcaption",
            "figure", "footer", "form", "frame", "frameset", "h1", "h2", "h3", "h4", "h5", "h6", "head",
            "header", "hr", "html", "iframe", "legend", "li", "link", "main", "menu", "menuitem", "nav",
            "noframes", "ol", "optgroup", "option", "p", "param", "search", "section", "summary", "table",
            "tbody", "td", "tfoot", "th", "thead", "title", "tr", "track", "ul",
        ].map { [Byte](utf8: $0) }
    )

    static func ends(_ input: Input) -> Bool {
        input.first == nil || input.first == .ascii.greaterThanSign || input.first.map(Grammar.Scan.isWhitespace) == true
    }

    func parse(_ input: inout Input) throws(Failure) -> Output {
        let start = input
        guard (try? Grammar.literal("<").parse(&input)) != nil else { throw .mismatch }
        var name = input
        if let tag = try? Grammar.HTML.Name().parse(&name), Self.raw.contains(tag), Self.ends(name) {
            return 1
        }
        for (kind, opening) in [(2, "<!--"), (3, "<?")] where Grammar.starts(start, with: opening) {
            return kind
        }
        var declaration = start
        if (try? Grammar.literal("<!").parse(&declaration)) != nil, Grammar.Scan.isLetter(declaration.first) { return 4 }
        if Grammar.starts(start, with: "<![CDATA[") { return 5 }
        var block = input
        _ = try? Grammar.literal("/").parse(&block)
        if let tag = try? Grammar.HTML.Name().parse(&block), Self.blocks.contains(tag),
            Self.ends(block) || Grammar.starts(block, with: "/>")
        {
            return 6
        }
        guard !interruptsParagraph else { throw .mismatch }
        var tag = start
        if input.first == .ascii.slash {
            try Grammar.HTML.Closing().parse(&tag)
        } else {
            var probe = input
            guard let name = try? Grammar.HTML.Name().parse(&probe), !Self.raw.contains(name) else { throw .mismatch }
            try Grammar.HTML.Open().parse(&tag)
        }
        Grammar.spacesOrTabs(&tag)
        guard Grammar.isLineEnd(tag) else { throw .mismatch }
        return 7
    }
}
