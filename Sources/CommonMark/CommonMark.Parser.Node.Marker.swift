import ASCII

extension CommonMark.Parser.Node {
    struct Marker {
        var bullet: Byte?
        var start: Int
        var delimiter: Byte?
        var padding: Int
        var offset: Int
    }
}
