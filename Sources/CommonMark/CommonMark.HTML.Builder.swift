extension CommonMark.HTML {
    struct Builder {
        var nodes: [Node] = []

        init(capacity: Int) {
            nodes.reserveCapacity(capacity)
        }
    }
}

extension CommonMark.HTML.Builder {
    mutating func open(_ element: CommonMark.HTML.Element) -> Int {
        let index = nodes.count
        nodes.append(.element(element, end: index + 1))
        return index
    }

    mutating func close(_ index: Int) {
        guard case .element(let element, _) = nodes[index] else { return }
        nodes[index] = .element(element, end: nodes.count)
    }

    mutating func leaf(_ element: CommonMark.HTML.Element) {
        close(open(element))
    }

    mutating func append(_ node: CommonMark.HTML.Node) {
        nodes.append(node)
    }
}
