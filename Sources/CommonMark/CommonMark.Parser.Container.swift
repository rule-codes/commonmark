public import ASCII

extension CommonMark.Parser {
    public struct Container: Sendable {
        public let kind: Kind
        public let block: (any Block)?
        public let paragraph: [Byte]
        public let parent: Kind?
        public let parentBlock: (any Block)?
        public let isEmpty: Bool
    }
}
