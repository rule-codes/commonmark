extension CommonMark.Block {
    public struct Code: Sendable, Hashable {
        public var info: String?
        public var text: String

        public init(info: String?, text: String) {
            self.info = info
            self.text = text
        }
    }
}
