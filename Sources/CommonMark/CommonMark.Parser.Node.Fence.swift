import ASCII

extension CommonMark.Parser.Node {
    struct Fence {
        var character: Byte
        var length: Int
        var offset: Int
    }
}
