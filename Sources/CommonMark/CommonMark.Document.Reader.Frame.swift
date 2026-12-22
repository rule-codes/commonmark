extension CommonMark.Document.Reader {
    enum Frame {
        case heading(Int)
        case paragraph
        case strong
        case emphasis
        case link(String?)
    }
}
