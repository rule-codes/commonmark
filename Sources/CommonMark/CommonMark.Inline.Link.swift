extension CommonMark.Inline {
    public struct Link: Sendable {
        public var destination: String
        public var title: String?
        public var content: [CommonMark.Inline]

        public init(destination: String, title: String?, content: [CommonMark.Inline]) {
            self.destination = destination
            self.title = title
            self.content = content
        }
    }
}
