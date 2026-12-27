extension CommonMark.Node {
    struct Child {
        let index: Int
        let inner: Range<Int>
    }
}

extension CommonMark.Node.Child {
    var range: Range<Int> { CommonMark.Parser.Scan.range(index, inner.upperBound) }
}
