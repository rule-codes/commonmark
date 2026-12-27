extension CommonMark.Parser.Node {
    struct Content {
        var start = 0
        var end = 0
        var isScratch = false
    }
}

extension CommonMark.Parser.Node.Content {
    var isEmpty: Bool { start >= end }

    var range: Range<Int> { CommonMark.Parser.Scan.range(start, end) }
}
