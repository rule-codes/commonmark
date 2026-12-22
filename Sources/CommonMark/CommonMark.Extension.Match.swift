public import Cardinal

extension CommonMark.Extension {
    public struct Match<State: Sendable>: Sendable {
        public var state: State
        public var content: Content
        public var length: Cardinal?
        public var paragraph: Paragraph

        public init(state: State, content: Content, length: Cardinal? = nil, paragraph: Paragraph = .kept) {
            self.state = state
            self.content = content
            self.length = length
            self.paragraph = paragraph
        }
    }
}

extension CommonMark.Extension.Match: Swift.Equatable where State: Swift.Equatable {}
extension CommonMark.Extension.Match: Swift.Hashable where State: Swift.Hashable {}
