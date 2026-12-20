extension CommonMark.Inline {
    public struct Image: Sendable, Hashable {
        public var source: String
        public var title: String?
        public var description: [CommonMark.Inline]

        public init(source: String, title: String?, description: [CommonMark.Inline]) {
            self.source = source
            self.title = title
            self.description = description
        }
    }
}
