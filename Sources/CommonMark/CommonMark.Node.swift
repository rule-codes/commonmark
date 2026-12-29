public import Cardinal

extension CommonMark {
    public enum Node: Sendable, Hashable {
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
    public var end: Int? {
        switch self {
        case .paragraph(let end), .heading(_, let end), .quote(let end), .list(_, _, let end), .item(let end),
            .emphasis(let end), .strong(let end), .link(_, _, let end), .image(_, _, let end):
            end

        default:
            nil
        }
    }

    func end(at index: Int, within upper: Int) -> Int {
        guard let end else { return index &+ 1 }
        return min(max(end, index &+ 1), upper)
    }

    var plainText: String? {
        switch self {
        case .text(let text), .span(let text), .raw(let text): text
        case .softBreak, .lineBreak: " "
        case .inline(let node): node.plainText
        default: nil
        }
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

extension CommonMark.Node {
    public static func == (lhs: Self, rhs: Self) -> Bool {
        switch (lhs, rhs) {
        case (.thematicBreak, .thematicBreak), (.softBreak, .softBreak), (.lineBreak, .lineBreak): true
        case (.paragraph(let a), .paragraph(let b)): a == b
        case (.heading(let l, let a), .heading(let m, let b)): l == m && a == b
        case (.code(let i, let a), .code(let j, let b)): i == j && a == b

        case (.html(let a), .html(let b)), (.text(let a), .text(let b)), (.span(let a), .span(let b)),
            (.raw(let a), .raw(let b)):
            a == b

        case (.quote(let a), .quote(let b)), (.item(let a), .item(let b)), (.emphasis(let a), .emphasis(let b)),
            (.strong(let a), .strong(let b)):
            a == b

        case (.list(let k, let t, let a), .list(let l, let u, let b)): k == l && t == u && a == b
        case (.block(let a), .block(let b)): AnyHashable(a) == AnyHashable(b)
        case (.link(let d, let t, let a), .link(let e, let u, let b)): d == e && t == u && a == b
        case (.image(let d, let t, let a), .image(let e, let u, let b)): d == e && t == u && a == b
        case (.inline(let a), .inline(let b)): AnyHashable(a) == AnyHashable(b)
        default: false
        }
    }

    public func hash(into hasher: inout Hasher) {
        switch self {
        case .thematicBreak: hasher.combine(0)

        case .paragraph(let end):
            hasher.combine(1)
            hasher.combine(end)

        case .heading(let level, let end):
            hasher.combine(2)
            hasher.combine(level)
            hasher.combine(end)

        case .code(let info, let text):
            hasher.combine(3)
            hasher.combine(info)
            hasher.combine(text)

        case .html(let value):
            hasher.combine(4)
            hasher.combine(value)

        case .quote(let end):
            hasher.combine(5)
            hasher.combine(end)

        case .list(let kind, let isTight, let end):
            hasher.combine(6)
            hasher.combine(kind)
            hasher.combine(isTight)
            hasher.combine(end)

        case .item(let end):
            hasher.combine(7)
            hasher.combine(end)

        case .block(let value):
            hasher.combine(8)
            hasher.combine(AnyHashable(value))

        case .text(let value):
            hasher.combine(9)
            hasher.combine(value)

        case .span(let value):
            hasher.combine(10)
            hasher.combine(value)

        case .emphasis(let end):
            hasher.combine(11)
            hasher.combine(end)

        case .strong(let end):
            hasher.combine(12)
            hasher.combine(end)

        case .link(let destination, let title, let end):
            hasher.combine(13)
            hasher.combine(destination)
            hasher.combine(title)
            hasher.combine(end)

        case .image(let source, let title, let end):
            hasher.combine(14)
            hasher.combine(source)
            hasher.combine(title)
            hasher.combine(end)

        case .raw(let value):
            hasher.combine(15)
            hasher.combine(value)

        case .softBreak: hasher.combine(16)
        case .lineBreak: hasher.combine(17)

        case .inline(let value):
            hasher.combine(18)
            hasher.combine(AnyHashable(value))
        }
    }
}
