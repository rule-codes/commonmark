extension CommonMark.Node {
    struct Children {
        let base: Int
        var index: Int
        let end: Int

        init(_ range: Range<Int>, base: Int = 0) {
            self.base = base
            self.index = range.lowerBound
            self.end = range.upperBound
        }
    }
}

extension CommonMark.Node.Children {
    @inline(__always)
    mutating func next(in nodes: [CommonMark.Node]) -> CommonMark.Node.Child? {
        guard index < end else { return nil }
        let start = index
        index = end(of: start, in: nodes)
        return CommonMark.Node.Child(index: start, inner: CommonMark.Parser.Scan.range(start &+ 1, index))
    }

    func count(in nodes: [CommonMark.Node]) -> Int {
        var total = 0
        var index = index
        while index < end {
            index = end(of: index, in: nodes)
            total &+= 1
        }
        return total
    }

    @inline(__always)
    func end(of index: Int, in nodes: [CommonMark.Node]) -> Int {
        nodes[index &- base].end(at: index, within: end)
    }
}
