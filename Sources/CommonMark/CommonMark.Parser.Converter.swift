import ASCII

extension CommonMark.Parser {
    struct Converter {
        let parser: CommonMark.Parser
        let references: References
    }
}

extension CommonMark.Parser.Converter {
    func inlines(_ content: [Byte]) -> [CommonMark.Inline] {
        var inlines = CommonMark.Parser.Inlines(content, parser: parser, references: references)
        return inlines.parse()
    }

    func blocks(of node: CommonMark.Parser.Node) -> [CommonMark.Block] {
        node.children.compactMap(block)
    }

    func block(_ node: CommonMark.Parser.Node) -> CommonMark.Block? {
        switch node.kind {
        case .document:
            return nil

        case .quote:
            return .quote(blocks(of: node))

        case .list(let marker):
            let kind: CommonMark.Block.List.Kind = marker.bullet == nil ? .ordered(start: marker.start) : .bullet
            let items = node.children.map { CommonMark.Block.List.Item(blocks: blocks(of: $0)) }
            return .list(.init(kind: kind, isTight: node.isTight, items: items))

        case .item:
            return nil

        case .paragraph:
            return .paragraph(inlines(node.content))

        case .heading(let level, _):
            return .heading(.init(level: Cardinal(UInt(level)), content: inlines(node.content)))

        case .thematicBreak:
            return .thematicBreak

        case .code:
            let info = node.info.isEmpty ? nil : String(decoding: node.info, as: UTF8.self)
            return .code(.init(info: info, text: String(decoding: node.content, as: UTF8.self)))

        case .html:
            var content = node.content
            if content.last == .ascii.lf { content.removeLast() }
            return .html(String(decoding: content, as: UTF8.self))

        case .extension(let block):
            return block.finish(blocks(of: node)) { text in
                inlines([Byte](utf8: text))
            }
        }
    }
}
