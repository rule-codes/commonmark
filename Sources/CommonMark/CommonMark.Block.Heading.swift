public import Cardinal

extension CommonMark.Block {
    public struct Heading: Sendable, Hashable {
        public var level: Cardinal
        public var content: [CommonMark.Inline]

        public init(level: Cardinal, content: [CommonMark.Inline]) {
            self.level = level
            self.content = content
        }
    }
}
