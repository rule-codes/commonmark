extension CommonMark.Block.List {
    public enum Kind: Sendable, Hashable {
        case bullet
        case ordered(start: Int)
    }
}
