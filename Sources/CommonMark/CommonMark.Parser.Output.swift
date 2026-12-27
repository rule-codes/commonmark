import Text

extension CommonMark.Parser {
    struct Output {
        var nodes = Small<CommonMark.Node>(repeating: .thematicBreak)
        var extents: [CommonMark.Extent] = []
    }
}

extension CommonMark.Parser.Output {
    var count: Int { nodes.count }

    mutating func open(_ node: CommonMark.Node, _ extent: CommonMark.Extent?) -> Int {
        let index = nodes.count
        append(node, extent)
        return index
    }

    mutating func close(_ index: Int) {
        nodes[index] = nodes[index].closed(at: nodes.count)
    }

    mutating func append(_ node: CommonMark.Node, _ extent: CommonMark.Extent?) {
        nodes.append(node)
        guard let extent else { return }
        switch node {
        case .block, .inline: extents.append(extent)
        default: extents.append(CommonMark.Extent(extent.range))
        }
    }

    mutating func extend(_ index: Int, over last: Int) {
        guard let last = range(at: last) else { return }
        extents[index].range = Self.range(extents[index].range, over: last)
    }

    func range(at index: Int) -> Text::Text.Range? {
        index >= 0 && index < extents.count ? extents[index].range : nil
    }

    static func range(_ range: Text::Text.Range, over last: Text::Text.Range) -> Text::Text.Range {
        CommonMark.Parser.Origin.range(
            CommonMark.Parser.Origin.offset(range.start),
            max(CommonMark.Parser.Origin.offset(range.end), CommonMark.Parser.Origin.offset(last.end))
        )
    }

    mutating func truncate(to end: Int) {
        nodes.truncate(to: end)
        while extents.count > end { _ = extents.popLast() }
    }

    func array(from start: Int) -> [CommonMark.Node] {
        var result: [CommonMark.Node] = []
        result.reserveCapacity(nodes.count &- start)
        for index in CommonMark.Parser.Scan.range(start, nodes.count) {
            result.append(nodes[index])
        }
        return result
    }

    func inlines() -> CommonMark.Located<[CommonMark.Inline]> {
        let nodes = nodes.array
        return CommonMark.Located(
            CommonMark.Document.inlines(nodes, 0..<nodes.count, base: 0),
            extents: CommonMark.Document.extents(nodes, extents, 0..<extents.count, base: 0)
        )
    }
}

extension CommonMark.Parser.Output {
    mutating func append(blocks: [CommonMark.Block], in extent: CommonMark.Extent? = nil) {
        for index in blocks.indices {
            append(block: blocks[index], extent?.child(index))
        }
    }

    mutating func append(block: CommonMark.Block, _ extent: CommonMark.Extent? = nil) {
        switch block {
        case .paragraph(let content):
            let index = open(.paragraph(end: 0), extent)
            append(inlines: content, in: extent)
            close(index)

        case .heading(let heading):
            let index = open(.heading(level: heading.level, end: 0), extent)
            append(inlines: heading.content, in: extent)
            close(index)

        case .thematicBreak:
            append(.thematicBreak, extent)

        case .code(let code):
            append(.code(info: code.info, text: code.text), extent)

        case .html(let html):
            append(.html(html), extent)

        case .quote(let blocks):
            let index = open(.quote(end: 0), extent)
            append(blocks: blocks, in: extent)
            close(index)

        case .list(let list):
            let index = open(.list(kind: list.kind, isTight: list.isTight, end: 0), extent)
            for item in list.items.indices {
                let inner = extent?.child(item)
                let opened = open(.item(end: 0), inner)
                append(blocks: list.items[item].blocks, in: inner)
                close(opened)
            }
            close(index)

        case .extension(let node):
            append(.block(node), extent)
        }
    }

    mutating func append(inlines: [CommonMark.Inline], in extent: CommonMark.Extent? = nil) {
        for index in inlines.indices {
            append(inline: inlines[index], extent?.child(index))
        }
    }

    mutating func append(inline: CommonMark.Inline, _ extent: CommonMark.Extent? = nil) {
        switch inline {
        case .text(let text):
            append(.text(text), extent)

        case .code(let code):
            append(.span(code), extent)

        case .emphasis(let content):
            let index = open(.emphasis(end: 0), extent)
            append(inlines: content, in: extent)
            close(index)

        case .strong(let content):
            let index = open(.strong(end: 0), extent)
            append(inlines: content, in: extent)
            close(index)

        case .link(let link):
            let index = open(.link(destination: link.destination, title: link.title, end: 0), extent)
            append(inlines: link.content, in: extent)
            close(index)

        case .image(let image):
            let index = open(.image(source: image.source, title: image.title, end: 0), extent)
            append(inlines: image.description, in: extent)
            close(index)

        case .html(let html):
            append(.raw(html), extent)

        case .softBreak:
            append(.softBreak, extent)

        case .lineBreak:
            append(.lineBreak, extent)

        case .extension(let node):
            append(.inline(node), extent)
        }
    }
}
