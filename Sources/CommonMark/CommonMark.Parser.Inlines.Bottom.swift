import ASCII

extension CommonMark.Parser.Inlines {
    struct Bottom: Hashable {
        let character: Byte
        let canOpen: Bool
        let remainder: Int
    }
}
