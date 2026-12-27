import ASCII

extension CommonMark.Parser {
    struct Node {
        var kind: Kind
        var parent: Int?
        var first: Int?
        var last: Int?
        var previous: Int?
        var next: Int?
        var isOpen = true
        var lastLineBlank = false
        var isTight = true
        var content = Content()
        var info: String?
        var start = 0
        var end = 0
        let startLine: Int

        init(kind: Kind, startLine: Int) {
            self.kind = kind
            self.startLine = startLine
        }
    }
}

extension CommonMark.Parser.Node {
    var isParagraph: Bool {
        if case .paragraph = kind { return true }
        return false
    }

    var acceptsLines: Bool {
        switch kind {
        case .paragraph, .heading, .code, .html: true
        case .extension(let block): block.content.acceptsLines
        default: false
        }
    }

    var isInterruptible: Bool {
        switch kind {
        case .paragraph: true
        case .extension(let block): block.content.isInterruptible
        default: false
        }
    }

    func canContain(_ child: Kind) -> Bool {
        switch (kind, child) {
        case (.document, _), (.quote, _), (.item, _), (.list, .item): true
        case (.extension(let block), _): block.content.closing != nil
        default: false
        }
    }
}
