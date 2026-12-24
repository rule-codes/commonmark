extension CommonMark {
    public struct Located<Value: Sendable>: Sendable {
        public var value: Value
        public var extents: [CommonMark.Extent]

        public init(_ value: Value, extents: [CommonMark.Extent] = []) {
            self.value = value
            self.extents = extents
        }
    }
}

extension CommonMark.Located: Swift.Equatable where Value: Swift.Equatable {}
extension CommonMark.Located: Swift.Hashable where Value: Swift.Hashable {}
