extension CommonMark.Document.Reader.Frame {
    enum Kind {
        case strong
        case emphasis
        case link(String?)
    }
}
