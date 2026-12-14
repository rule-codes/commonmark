import ASCII

extension CommonMark.Parser {
    final class Node {
        var kind: Kind
        var children: [Node] = []
        weak var parent: Node?
        var isOpen = true
        var lastLineBlank = false
        var lastLineChecked = false
        var content: [Byte] = []
        var info: [Byte] = []
        var isTight = true
        let startLine: Int

        init(kind: Kind, startLine: Int) {
            self.kind = kind
            self.startLine = startLine
        }
    }
}

extension CommonMark.Parser.Node {
    enum Kind {
        case document
        case quote
        case list(Marker)
        case item(Marker)
        case paragraph
        case heading(level: Int, isSetext: Bool)
        case thematicBreak
        case code(Fence?)
        case html(Int)
        case `extension`(any CommonMark.Parser.Block)
    }
}

extension CommonMark.Parser.Node {
    struct Marker {
        var bullet: Byte?
        var start: Int
        var delimiter: Byte?
        var padding: Int
        var offset: Int
    }

    struct Fence {
        var character: Byte
        var length: Int
        var offset: Int
    }
}

extension CommonMark.Parser.Node {
    var container: CommonMark.Parser.Container.Kind {
        switch kind {
        case .document: .document
        case .quote: .quote
        case .list: .list
        case .item: .item
        case .paragraph: .paragraph
        case .heading: .heading
        case .thematicBreak: .thematicBreak
        case .code: .code
        case .html: .html
        case .extension: .extension
        }
    }

    var isParagraph: Bool {
        if case .paragraph = kind { return true }
        return false
    }

    var acceptsLines: Bool {
        switch kind {
        case .paragraph, .heading, .code, .html: true
        case .extension(let block): block.acceptsLines
        default: false
        }
    }

    var isInterruptible: Bool {
        switch kind {
        case .paragraph: true
        case .extension(let block): block.isInterruptible
        default: false
        }
    }

    func canContain(_ child: Kind) -> Bool {
        if case .item = child {
            if case .list = kind { return true }
            return false
        }
        switch kind {
        case .document, .quote, .item: return true
        case .extension(let block): return block.isContainer
        default: return false
        }
    }

    func append(_ child: CommonMark.Parser.Node) {
        child.parent = self
        children.append(child)
    }

    func insert(_ child: CommonMark.Parser.Node, before sibling: CommonMark.Parser.Node) {
        child.parent = self
        let index = children.firstIndex { $0 === sibling } ?? children.endIndex
        children.insert(child, at: index)
    }

    func remove(_ child: CommonMark.Parser.Node) {
        children.removeAll { $0 === child }
        child.parent = nil
    }

    var endsWithBlankLine: Bool {
        var current: CommonMark.Parser.Node? = self
        while let node = current {
            if node.lastLineBlank { return true }
            switch node.kind {
            case .list, .item: current = node.children.last
            default: current = nil
            }
        }
        return false
    }
}
