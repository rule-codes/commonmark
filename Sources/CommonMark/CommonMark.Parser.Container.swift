public import ASCII

extension CommonMark.Parser {
    public struct Container: Sendable {
        public let kind: Kind
        public let block: (any Block)?
        public let paragraph: [Byte]
        public let parent: Kind?
        public let parentBlock: (any Block)?
    }
}

extension CommonMark.Parser.Container {
    public enum Kind: Sendable, Equatable {
        case document
        case quote
        case list
        case item
        case paragraph
        case heading
        case thematicBreak
        case code
        case html
        case `extension`
    }
}
