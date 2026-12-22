extension CommonMark.Document.Reader {

    struct Level {
        var kind: Container
        var blocks: [CommonMark.Block] = []
        var items: [CommonMark.Block.List.Item] = []

        init(_ kind: Container) { self.kind = kind }
    }
}
