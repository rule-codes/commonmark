extension CommonMark.Parser {
    public struct Opening: Sendable {
        public var block: any Block
        public var takesLastParagraphLine: Bool

        public init(block: some Block, takesLastParagraphLine: Bool = false) {
            self.block = block
            self.takesLastParagraphLine = takesLastParagraphLine
        }
    }
}
