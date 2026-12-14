extension CommonMark.Block {
    public struct Heading: Sendable {
        public var level: Int
        public var content: [CommonMark.Inline]

        public init(level: Int, content: [CommonMark.Inline]) {
            self.level = level
            self.content = content
        }
    }
}
