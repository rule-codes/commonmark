extension Array where Element == CommonMark.Inline {
    public var plainText: String {
        var result = ""
        for inline in self {
            result += inline.plainText
        }
        return result
    }
}
