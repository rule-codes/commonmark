extension CommonMark.Block.List {
    public enum Kind: Sendable, Equatable {
        case bullet
        case ordered(start: Int)
    }
}
