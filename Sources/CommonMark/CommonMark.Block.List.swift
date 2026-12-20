extension CommonMark.Block {
    public struct List: Sendable, Hashable {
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
