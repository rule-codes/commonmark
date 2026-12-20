extension CommonMark.Block.List {
    public struct Item: Sendable, Hashable {
        public var blocks: [CommonMark.Block]

        public init(blocks: [CommonMark.Block]) {
            self.blocks = blocks
        }
    }
}
