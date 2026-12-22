extension CommonMark.Document.Reader {

    enum Container {
        case root
        case quote
        case list(CommonMark.Block.List.Kind)
        case item
    }
}
