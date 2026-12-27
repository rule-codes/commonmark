extension CommonMark.HTML {
    public struct Fragment: Sendable {
        let nodes: [Node]
        public let startIndex: Int
        public let endIndex: Int

        public init(_ nodes: [CommonMark.HTML.Node]) {
            self.init(nodes, range: 0..<nodes.count)
        }

        init(_ nodes: [Node], range: Range<Int>) {
            self.nodes = nodes
            self.startIndex = range.lowerBound
            self.endIndex = range.upperBound
        }
    }
}

extension CommonMark.HTML.Fragment: Swift.Collection {
    public func index(after index: Int) -> Int {
        guard case .element(_, let end) = node(at: index) else { return index &+ 1 }
        return Swift::min(Swift::max(end, index &+ 1), endIndex)
    }

    public subscript(position: Int) -> Item {
        switch node(at: position) {
        case .element(let element, _):
            .element(element, Self(nodes, range: CommonMark.Parser.Scan.range(position &+ 1, index(after: position))))

        case .text(let text):
            .text(text)

        case .raw(let html):
            .raw(html)

        case .block(let node):
            .block(node)

        case .inline(let node):
            .inline(node)
        }
    }

    func node(at index: Int) -> CommonMark.HTML.Node {
        nodes[index]
    }
}
