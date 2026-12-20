import WHATWG_HTML

extension CommonMark {
    public enum HTML {}
}

extension CommonMark.HTML {
    public static func nodes(_ document: CommonMark.Document) -> [Node] {
        nodes(document.blocks)
    }

    public static func nodes(_ blocks: [CommonMark.Block]) -> [Node] {
        var builder = Builder(capacity: count(blocks, isTight: false))
        write(blocks, isTight: false, into: &builder)
        return builder.nodes
    }

    public static func nodes(_ inlines: [CommonMark.Inline]) -> [Node] {
        var builder = Builder(capacity: count(inlines))
        write(inlines, into: &builder)
        return builder.nodes
    }
}

extension CommonMark.HTML {
    static func count(_ blocks: [CommonMark.Block], isTight: Bool) -> Int {
        var total = 0
        for block in blocks {
            total += count(block, isTight: isTight)
        }
        return total
    }

    static func count(_ block: CommonMark.Block, isTight: Bool) -> Int {
        switch block {
        case .paragraph(let content):
            (isTight ? 0 : 1) + count(content)

        case .heading(let heading):
            1 + count(heading.content)

        case .thematicBreak, .html, .extension:
            1

        case .code:
            3

        case .quote(let blocks):
            1 + count(blocks, isTight: false)

        case .list(let list):
            list.items.reduce(1) { $0 + 1 + count($1.blocks, isTight: list.isTight) }
        }
    }

    static func count(_ inlines: [CommonMark.Inline]) -> Int {
        var total = 0
        for inline in inlines {
            total += count(inline)
        }
        return total
    }

    static func count(_ inline: CommonMark.Inline) -> Int {
        switch inline {
        case .text, .html, .softBreak, .image, .extension:
            1

        case .code, .lineBreak:
            2

        case .emphasis(let content), .strong(let content):
            1 + count(content)

        case .link(let link):
            1 + count(link.content)
        }
    }
}

extension CommonMark.HTML {
    static func write(_ blocks: [CommonMark.Block], isTight: Bool, into builder: inout Builder) {
        for block in blocks {
            write(block, isTight: isTight, into: &builder)
        }
    }

    static func write(_ block: CommonMark.Block, isTight: Bool, into builder: inout Builder) {
        switch block {
        case .paragraph(let content):
            if isTight {
                write(content, into: &builder)
            } else {
                let paragraph = builder.open(.paragraph(.init()))
                write(content, into: &builder)
                builder.close(paragraph)
            }

        case .heading(let heading):
            let element = builder.open(.heading(.init(level: heading.level)))
            write(heading.content, into: &builder)
            builder.close(element)

        case .thematicBreak:
            builder.leaf(.thematicBreak(.init()))

        case .code(let code):
            let language = code.info?.split { $0 == " " || $0 == "\t" }.first
            let `class` = language.map { WHATWG.HTML.Class.Attribute(value: "language-" + $0) }
            let preformatted = builder.open(.preformattedText(.init()))
            let element = builder.open(.code(.init(), class: `class`))
            builder.append(.text(code.text))
            builder.close(element)
            builder.close(preformatted)

        case .html(let html):
            builder.append(.raw(html))

        case .quote(let blocks):
            let quote = builder.open(.blockQuote(.init()))
            write(blocks, isTight: false, into: &builder)
            builder.close(quote)

        case .list(let list):
            let element: CommonMark.HTML.Element
            switch list.kind {
            case .bullet:
                element = .unorderedList(.init())

            case .ordered(let start):
                element = .orderedList(.init(start: start == 1 ? nil : .init(start)))
            }
            let opened = builder.open(element)
            for item in list.items {
                let listItem = builder.open(.listItem(.init()))
                write(item.blocks, isTight: list.isTight, into: &builder)
                builder.close(listItem)
            }
            builder.close(opened)

        case .extension(let node):
            builder.append(.block(node))
        }
    }

    static func write(_ inlines: [CommonMark.Inline], into builder: inout Builder) {
        for inline in inlines {
            write(inline, into: &builder)
        }
    }

    static func write(_ inline: CommonMark.Inline, into builder: inout Builder) {
        switch inline {
        case .text(let text):
            builder.append(.text(text))

        case .code(let code):
            let element = builder.open(.code(.init(), class: nil))
            builder.append(.text(code))
            builder.close(element)

        case .emphasis(let content):
            let element = builder.open(.emphasis(.init()))
            write(content, into: &builder)
            builder.close(element)

        case .strong(let content):
            let element = builder.open(.strongImportance(.init()))
            write(content, into: &builder)
            builder.close(element)

        case .link(let link):
            let anchor = WHATWG.HTML.Anchor.Element(href: .init(value: link.destination))
            let element = builder.open(.anchor(anchor, title: link.title.map { .init(value: $0) }))
            write(link.content, into: &builder)
            builder.close(element)

        case .image(let image):
            let element = WHATWG.HTML.Image.Element(
                src: .init(value: image.source),
                alt: .init(value: image.description.plainText)
            )
            builder.leaf(.image(element, title: image.title.map { .init(value: $0) }))

        case .html(let html):
            builder.append(.raw(html))

        case .softBreak:
            builder.append(.text("\n"))

        case .lineBreak:
            builder.leaf(.lineBreak(.init()))
            builder.append(.text("\n"))

        case .extension(let node):
            builder.append(.inline(node))
        }
    }
}
