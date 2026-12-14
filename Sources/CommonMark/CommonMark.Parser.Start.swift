extension CommonMark.Parser {
    public protocol Start: Sendable {
        func start(_ line: inout Line, in container: Container) -> Opening?
    }
}
