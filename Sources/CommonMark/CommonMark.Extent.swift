public import Text

extension CommonMark {
    public struct Extent: Sendable, Hashable {
        public var range: Text.Range
        public var children: [Extent]

        public init(_ range: Text.Range, children: [Extent] = []) {
            self.range = range
            self.children = children
        }
    }
}

extension CommonMark.Extent {
    func child(_ index: Int) -> Self {
        index < children.count ? children[index] : Self(range)
    }
}
