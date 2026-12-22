import Cardinal

extension CommonMark.Document.Reader {
    struct Block {
        var level: Int?
        var isElement: Bool
        var index: Int?
    }
}

extension CommonMark.Document.Reader.Block {
    var node: CommonMark.Node {
        guard let level else { return .paragraph(end: 0) }
        return .heading(level: Cardinal(UInt(level)), end: 0)
    }
}
