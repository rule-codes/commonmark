extension CommonMark {
    public struct Document: Sendable {
        public var blocks: [CommonMark.Block]

        public init(blocks: [CommonMark.Block]) {
            self.blocks = blocks
        }
    }
}

extension CommonMark.Document {
    public init(parsing text: String) {
        self = CommonMark.Parser().parse(text)
    }
}
