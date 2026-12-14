extension CommonMark.Parser {
    public enum Continuation: Sendable, Equatable {
        case matched
        case unmatched
        case closed
    }
}
