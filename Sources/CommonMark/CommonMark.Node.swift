public import Cardinal

extension CommonMark {
    public enum Node: Sendable {
        case thematicBreak
        case paragraph(end: Int)
        case heading(level: Cardinal, end: Int)
        case code(info: String?, text: String)
        case html(String)
        case quote(end: Int)
        case list(kind: CommonMark.Block.List.Kind, isTight: Bool, end: Int)
        case item(end: Int)
        case block(any CommonMark.Block.Extension)
        case text(String)
        case span(String)
        case emphasis(end: Int)
        case strong(end: Int)
        case link(destination: String, title: String?, end: Int)
        case image(source: String, title: String?, end: Int)
        case raw(String)
        case softBreak
        case lineBreak
        case inline(any CommonMark.Inline.Extension)
    }
}

extension CommonMark.Node {
    var end: Int? {
        switch self {
        case .paragraph(let end), .heading(_, let end), .quote(let end), .list(_, _, let end), .item(let end),
            .emphasis(let end), .strong(let end), .link(_, _, let end), .image(_, _, let end):
            end

        default:
            nil
        }
    }

    func end(at index: Int, within upper: Int) -> Int {
        guard let end else { return index + 1 }
        return min(max(end, index + 1), upper)
    }

    func closed(at end: Int) -> Self {
        switch self {
        case .paragraph: .paragraph(end: end)
        case .heading(let level, _): .heading(level: level, end: end)
        case .quote: .quote(end: end)
        case .list(let kind, let isTight, _): .list(kind: kind, isTight: isTight, end: end)
        case .item: .item(end: end)
        case .emphasis: .emphasis(end: end)
        case .strong: .strong(end: end)
        case .link(let destination, let title, _): .link(destination: destination, title: title, end: end)
        case .image(let source, let title, _): .image(source: source, title: title, end: end)
        default: self
        }
    }
}
