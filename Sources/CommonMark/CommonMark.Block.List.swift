extension CommonMark.Block {
    public struct List: Sendable {
        public var kind: Kind
        public var isTight: Bool
        public var items: [Item]

        public init(kind: Kind, isTight: Bool, items: [Item]) {
            self.kind = kind
            self.isTight = isTight
            self.items = items
        }
    }
}

extension CommonMark.Block.List {
    public enum Kind: Sendable, Equatable {
        case bullet
        case ordered(start: Int)
    }
}

extension CommonMark.Block.List {
    public struct Item: Sendable {
        public var blocks: [CommonMark.Block]

        public init(blocks: [CommonMark.Block]) {
            self.blocks = blocks
        }
    }
}
