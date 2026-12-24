public import CommonMark

extension CommonMark.Specification {
    public struct Example: Sendable, CustomStringConvertible {
        public let number: UInt
        public let section: String
        public let markdown: String
        public let html: String

        public init(number: UInt, section: String, markdown: String, html: String) {
            self.number = number
            self.section = section
            self.markdown = markdown
            self.html = html
        }
    }
}

extension CommonMark.Specification.Example {
    public var description: String { "\(number) \(section)" }
}
