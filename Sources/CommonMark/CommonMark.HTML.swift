import WHATWG_HTML

extension CommonMark {
    public enum HTML {}
}

extension CommonMark.HTML {
    public static func nodes(_ document: CommonMark.Document) -> [Node] {
        nodes(document.blocks)
    }

    public static func nodes(_ blocks: [CommonMark.Block]) -> [Node] {
        nodes(blocks, isTight: false)
    }

    public static func nodes(_ inlines: [CommonMark.Inline]) -> [Node] {
        var result: [Node] = []
        result.reserveCapacity(inlines.count)
        for inline in inlines {
            result.append(contentsOf: nodes(inline))
        }
        return result
    }
}

extension CommonMark.HTML {
    static func nodes(_ blocks: [CommonMark.Block], isTight: Bool) -> [Node] {
        var result: [Node] = []
        result.reserveCapacity(blocks.count)
        for block in blocks {
            result.append(contentsOf: nodes(block, isTight: isTight))
        }
        return result
    }

    static func nodes(_ block: CommonMark.Block, isTight: Bool) -> [Node] {
        switch block {
        case .paragraph(let content):
            return isTight ? nodes(content) : [.element(.paragraph(.init()), nodes(content))]

        case .heading(let heading):
            return [.element(.heading(.init(level: heading.level)), nodes(heading.content))]

        case .thematicBreak:
            return [.element(.thematicBreak(.init()), [])]

        case .code(let code):
            let language = code.info?.split { $0 == " " || $0 == "\t" }.first
            let `class` = language.map { WHATWG.HTML.Class.Attribute(value: "language-" + $0) }
            return [.element(.preformattedText(.init()), [.element(.code(.init(), class: `class`), [.text(code.text)])])]

        case .html(let html):
            return [.raw(html)]

        case .quote(let blocks):
            return [.element(.blockQuote(.init()), nodes(blocks))]

        case .list(let list):
            let element: Element
            switch list.kind {
            case .bullet:
                element = .unorderedList(.init())

            case .ordered(let start):
                element = .orderedList(.init(start: start == 1 ? nil : .init(start)))
            }
            var items: [Node] = []
            items.reserveCapacity(list.items.count)
            for item in list.items {
                items.append(.element(.listItem(.init()), nodes(item.blocks, isTight: list.isTight)))
            }
            return [.element(element, items)]

        case .extension(let node):
            return [.block(node)]
        }
    }

    static func nodes(_ inline: CommonMark.Inline) -> [Node] {
        switch inline {
        case .text(let text):
            return [.text(text)]

        case .code(let code):
            return [.element(.code(.init(), class: nil), [.text(code)])]

        case .emphasis(let content):
            return [.element(.emphasis(.init()), nodes(content))]

        case .strong(let content):
            return [.element(.strongImportance(.init()), nodes(content))]

        case .link(let link):
            let anchor = WHATWG.HTML.Anchor.Element(href: .init(value: link.destination))
            return [.element(.anchor(anchor, title: link.title.map { .init(value: $0) }), nodes(link.content))]

        case .image(let image):
            let element = WHATWG.HTML.Image.Element(
                src: .init(value: image.source),
                alt: .init(value: image.description.plainText)
            )
            return [.element(.image(element, title: image.title.map { .init(value: $0) }), [])]

        case .html(let html):
            return [.raw(html)]

        case .softBreak:
            return [.text("\n")]

        case .lineBreak:
            return [.element(.lineBreak(.init()), []), .text("\n")]

        case .extension(let node):
            return [.inline(node)]
        }
    }
}
