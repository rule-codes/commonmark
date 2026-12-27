public import Text

extension CommonMark {
    public struct Document: Sendable, Hashable {
        public let nodes: [CommonMark.Node]
        public let extents: [CommonMark.Extent]
        public let lines: Text.Line.Map?

        public init(_ nodes: [CommonMark.Node]) {
            self.nodes = nodes
            self.extents = []
            self.lines = nil
        }

        public init?(_ nodes: [CommonMark.Node], extents: [CommonMark.Extent], lines: Text.Line.Map? = nil) {
            guard extents.isEmpty || extents.count == nodes.count else { return nil }
            self.nodes = nodes
            self.extents = extents
            self.lines = lines
        }

        init(nodes: [CommonMark.Node], extents: [CommonMark.Extent], lines: Text.Line.Map?) {
            self.nodes = nodes
            self.extents = extents
            self.lines = lines
        }
    }
}

extension CommonMark.Document {
    public static func == (lhs: Self, rhs: Self) -> Bool { lhs.nodes == rhs.nodes }

    public func hash(into hasher: inout Hasher) { hasher.combine(nodes) }
}

extension CommonMark.Document {
    public var blocks: [CommonMark.Block] {
        Self.blocks(nodes, 0..<nodes.count, base: 0)
    }

    public var located: CommonMark.Located<[CommonMark.Block]> {
        CommonMark.Located(blocks, extents: Self.extents(nodes, extents, 0..<extents.count, base: 0))
    }
}

extension CommonMark.Document {
    static func extents(
        _ nodes: [CommonMark.Node],
        _ extents: [CommonMark.Extent],
        _ range: Range<Int>,
        base: Int
    ) -> [CommonMark.Extent] {
        var children = CommonMark.Node.Children(range, base: base)
        var result: [CommonMark.Extent] = []
        result.reserve(for: children, in: nodes)
        while let child = children.next(in: nodes) {
            var extent = extents[child.index &- base]
            if !child.inner.isEmpty {
                extent.children = Self.extents(nodes, extents, child.inner, base: base)
            }
            result.append(extent)
        }
        return result
    }
}

extension CommonMark.Document {
    public var destinations: [String] {
        nodes.compactMap { node in
            guard case .link(let destination, _, _) = node else { return nil }
            return destination
        }
    }

    public func map<Failure: Swift.Error>(
        destinations transform: (String) throws(Failure) -> String
    ) throws(Failure) -> Self {
        var nodes = nodes
        for index in nodes.indices {
            guard case .link(let destination, let title, let end) = nodes[index] else { continue }
            nodes[index] = .link(destination: try transform(destination), title: title, end: end)
        }
        return Self(nodes: nodes, extents: extents, lines: lines)
    }
}

extension CommonMark.Document {
    static func blocks(_ nodes: [CommonMark.Node], _ range: Range<Int>, base: Int) -> [CommonMark.Block] {
        var children = CommonMark.Node.Children(range, base: base)
        var result: [CommonMark.Block] = []
        result.reserve(for: children, in: nodes)
        while let child = children.next(in: nodes) {
            if let block = block(nodes, child, base: base) {
                result.append(block)
            }
        }
        return result
    }

    static func block(_ nodes: [CommonMark.Node], _ child: CommonMark.Node.Child, base: Int) -> CommonMark.Block? {
        switch nodes.node(child, base: base) {
        case .thematicBreak:
            return .thematicBreak

        case .paragraph:
            return .paragraph(inlines(nodes, child.inner, base: base))

        case .heading(let level, _):
            return .heading(.init(level: level, content: inlines(nodes, child.inner, base: base)))

        case .code(let info, let text):
            return .code(.init(info: info, text: text))

        case .html(let html):
            return .html(html)

        case .quote:
            return .quote(blocks(nodes, child.inner, base: base))

        case .list(let kind, let isTight, _):
            var children = CommonMark.Node.Children(child.inner, base: base)
            var items: [CommonMark.Block.List.Item] = []
            items.reserve(for: children, in: nodes)
            while let item = children.next(in: nodes) {
                if case .item = nodes.node(item, base: base) {
                    items.append(.init(blocks: blocks(nodes, item.inner, base: base)))
                } else {
                    items.append(.init(blocks: blocks(nodes, item.range, base: base)))
                }
            }
            return .list(.init(kind: kind, isTight: isTight, items: items))

        case .block(let node):
            return .extension(node)

        default:
            return nil
        }
    }

    static func inlines(_ nodes: [CommonMark.Node], _ range: Range<Int>, base: Int) -> [CommonMark.Inline] {
        var children = CommonMark.Node.Children(range, base: base)
        var result: [CommonMark.Inline] = []
        result.reserve(for: children, in: nodes)
        while let child = children.next(in: nodes) {
            if let inline = inline(nodes, child, base: base) {
                result.append(inline)
            }
        }
        return result
    }

    static func inline(_ nodes: [CommonMark.Node], _ child: CommonMark.Node.Child, base: Int) -> CommonMark.Inline? {
        switch nodes.node(child, base: base) {
        case .text(let text): return .text(text)
        case .span(let code): return .code(code)
        case .raw(let html): return .html(html)
        case .softBreak: return .softBreak
        case .lineBreak: return .lineBreak
        case .inline(let node): return .extension(node)
        case .emphasis: return .emphasis(inlines(nodes, child.inner, base: base))
        case .strong: return .strong(inlines(nodes, child.inner, base: base))

        case .link(let destination, let title, _):
            return .link(.init(destination: destination, title: title, content: inlines(nodes, child.inner, base: base)))

        case .image(let source, let title, _):
            return .image(.init(source: source, title: title, description: inlines(nodes, child.inner, base: base)))

        default:
            return nil
        }
    }
}

extension CommonMark.Document {
    public init(blocks: [CommonMark.Block]) {
        var output = CommonMark.Parser.Output()
        output.append(blocks: blocks)
        self.init(output.nodes.array)
    }
}

extension CommonMark.Document {
    public var plainText: String {
        var result = ""
        lines(0..<nodes.count, into: &result)
        return result
    }

    func lines(_ range: Range<Int>, into result: inout String) {
        var children = CommonMark.Node.Children(range)
        while let child = children.next(in: nodes) {
            switch nodes.node(child) {
            case .paragraph, .heading:
                guard hasContent(child.inner) else { break }
                if !result.isEmpty { result.append("\n") }
                visible(child.inner, into: &result)

            case .code(_, let text):
                for line in text.split(separator: "\n") {
                    if !result.isEmpty { result.append("\n") }
                    result.append(contentsOf: line)
                }

            case .quote, .list, .item:
                lines(child.inner, into: &result)

            default:
                break
            }
        }
    }

    func hasContent(_ range: Range<Int>) -> Bool {
        var children = CommonMark.Node.Children(range)
        while let child = children.next(in: nodes) {
            if case .image = nodes.node(child) { continue }
            if nodes.node(child).plainText?.allSatisfy(\.isWhitespace) == false || hasContent(child.inner) { return true }
        }
        return false
    }

    func visible(_ range: Range<Int>, into result: inout String) {
        var children = CommonMark.Node.Children(range)
        while let child = children.next(in: nodes) {
            if case .image = nodes.node(child) { continue }
            if let text = nodes.node(child).plainText { result.append(text) }
            visible(child.inner, into: &result)
        }
    }
}
