extension CommonMark.Document.Reader {

    struct Level {
        var kind: Container
        var index: Int
        var count = 0
        var isTight = true

        init(_ kind: Container, at index: Int) {
            self.kind = kind
            self.index = index
        }
    }
}

extension CommonMark.Document.Reader.Level {
    mutating func add(isList: Bool) {
        if !isList, count > 0 { isTight = false }
        count += 1
    }

    mutating func add(item: Self) {
        if !item.isTight { isTight = false }
        count += 1
    }
}
