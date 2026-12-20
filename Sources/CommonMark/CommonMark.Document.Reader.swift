import Cardinal
import WHATWG_HTML
import WHATWG_HTML_Tokenizer

extension CommonMark.Document {
    public init(html: String) {
        var reader = Reader()
        for token in WHATWG.HTML.Tokenizer(html) {
            reader.read(token)
        }
        self.init(blocks: reader.finish())
    }
}

extension CommonMark.Document {
    struct Reader {
        enum Frame {
            case heading(Int)
            case paragraph
            case strong
            case emphasis
            case link(String?)
        }

        enum Container {
            case root
            case quote
            case list(CommonMark.Block.List.Kind)
            case item
        }

        var containers: [Level] = [.init(.root)]
        struct Level {
            var kind: Container
            var blocks: [CommonMark.Block] = []
            var items: [CommonMark.Block.List.Item] = []

            init(_ kind: Container) { self.kind = kind }
        }

        var run: [CommonMark.Inline] = []
        var frames: [(frame: Frame, content: [CommonMark.Inline])] = []
        var skipping: String?
        var skipDepth = 0

        static let skipped: Set<String> = ["script", "style", "noscript", "template", "form"]
        static let boundaries: Set<String> = [
            "div", "section", "article", "main", "header", "footer", "aside", "nav", "figure", "figcaption",
            "table", "thead", "tbody", "tfoot", "tr", "td", "th", "dl", "dt", "dd", "pre", "hr", "address",
            "fieldset", "body", "html", "head", "center", "details", "summary", "br",
        ]
        static let headings: [String: Int] = ["h1": 1, "h2": 2, "h3": 3, "h4": 4, "h5": 5, "h6": 6]
    }
}

extension CommonMark.Document.Reader {
    mutating func read(_ token: WHATWG.HTML.Token) {
        if let name = skipping {
            switch token {
            case .start(let tag) where tag.name == name && !tag.selfClosing:
                skipDepth += 1

            case .end(let tag) where tag.name == name:
                skipDepth -= 1
                if skipDepth == 0 { skipping = nil }

            default:
                break
            }
            return
        }
        switch token {
        case .text(let text):
            append(text)

        case .start(let tag):
            start(tag)

        case .end(let tag):
            end(tag.name)

        case .doctype, .comment, .instruction:
            break
        }
    }

    mutating func finish() -> [CommonMark.Block] {
        closeFrames()
        flush()
        while containers.count > 1 {
            closeContainer()
        }
        return containers[0].blocks
    }
}

extension CommonMark.Document.Reader {
    mutating func append(_ text: String) {
        var collapsed = ""
        var space = false
        for character in text {
            if character.isWhitespace || character == "\u{A0}" {
                space = true
            } else {
                if space { collapsed.append(" ") }
                space = false
                collapsed.append(character)
            }
        }
        if space { collapsed.append(" ") }
        guard !collapsed.isEmpty else { return }
        push(.text(collapsed))
    }

    mutating func push(_ inline: CommonMark.Inline) {
        if frames.isEmpty {
            Self.add(inline, to: &run)
        } else {
            Self.add(inline, to: &frames[frames.count - 1].content)
        }
    }

    static func add(_ inline: CommonMark.Inline, to content: inout [CommonMark.Inline]) {
        guard case .text(var text) = inline else {
            content.append(inline)
            return
        }
        if case .text(let previous)? = content.last {
            if previous.hasSuffix(" "), text.hasPrefix(" ") { text.removeFirst() }
            content[content.count - 1] = .text(previous + text)
        } else if content.isEmpty, text.hasPrefix(" ") {
            text.removeFirst()
            if !text.isEmpty { content.append(.text(text)) }
        } else {
            content.append(.text(text))
        }
    }

    static func trimmed(_ content: [CommonMark.Inline]) -> (before: Bool, content: [CommonMark.Inline], after: Bool) {
        var content = content
        var before = false
        var after = false
        if case .text(var text)? = content.first, text.hasPrefix(" ") {
            text.removeFirst()
            before = true
            if text.isEmpty { content.removeFirst() } else { content[0] = .text(text) }
        }
        if case .text(var text)? = content.last, text.hasSuffix(" ") {
            text.removeLast()
            after = true
            if text.isEmpty { content.removeLast() } else { content[content.count - 1] = .text(text) }
        }
        return (before, content, after)
    }

    mutating func flush() {
        let content = Self.trimmed(run).content
        run = []
        if !content.isEmpty {
            containers[containers.count - 1].blocks.append(.paragraph(content))
        }
    }

    mutating func closeFrames() {
        while !frames.isEmpty {
            closeFrame()
        }
    }

    mutating func closeFrame() {
        let (frame, content) = frames.removeLast()
        let (before, inner, after) = Self.trimmed(content)
        switch frame {
        case .heading(let level):
            if !inner.isEmpty {
                containers[containers.count - 1].blocks.append(
                    .heading(.init(level: Cardinal(UInt(level)), content: inner))
                )
            }

        case .paragraph:
            if !inner.isEmpty {
                containers[containers.count - 1].blocks.append(.paragraph(inner))
            }

        case .strong, .emphasis, .link:
            if before { push(.text(" ")) }
            if !inner.isEmpty {
                switch frame {
                case .strong: push(.strong(inner))
                case .emphasis: push(.emphasis(inner))
                case .link(let destination?): push(.link(.init(destination: destination, title: nil, content: inner)))
                default: for inline in inner { push(inline) }
                }
            }
            if after { push(.text(" ")) }
        }
    }

    mutating func boundary() {
        closeFrames()
        flush()
    }

    mutating func closeContainer() {
        let level = containers.removeLast()
        switch level.kind {
        case .root:
            break

        case .quote:
            if !level.blocks.isEmpty {
                containers[containers.count - 1].blocks.append(.quote(level.blocks))
            }

        case .item:
            if !level.blocks.isEmpty {
                containers[containers.count - 1].items.append(.init(blocks: level.blocks))
            }

        case .list(let kind):
            let items = level.items
            guard !items.isEmpty else { return }
            let isTight = items.allSatisfy { item in
                let others = item.blocks.enumerated().filter { element in
                    if case .list = element.element { return false }
                    return true
                }
                return others.isEmpty || (others.count == 1 && others[0].offset == 0)
            }
            containers[containers.count - 1].blocks.append(.list(.init(kind: kind, isTight: isTight, items: items)))
        }
    }

    mutating func closeItem() {
        guard case .item = containers[containers.count - 1].kind else { return }
        closeContainer()
    }
}

extension CommonMark.Document.Reader {
    mutating func start(_ tag: WHATWG.HTML.Token.Tag) {
        let name = tag.name
        if Self.skipped.contains(name) {
            if !tag.selfClosing {
                skipping = name
                skipDepth = 1
            }
            return
        }
        if let level = Self.headings[name] {
            boundary()
            frames.append((.heading(level), []))
            return
        }
        switch name {
        case "p":
            boundary()
            frames.append((.paragraph, []))

        case "blockquote":
            boundary()
            containers.append(.init(.quote))

        case "ul", "ol":
            boundary()
            let start = tag[attribute: "start"].flatMap { Int($0) } ?? 1
            containers.append(.init(.list(name == "ul" ? .bullet : .ordered(start: start))))

        case "li":
            boundary()
            closeItem()
            if case .list = containers[containers.count - 1].kind {
                containers.append(.init(.item))
            }

        case "strong", "b":
            frames.append((.strong, []))

        case "em", "i":
            frames.append((.emphasis, []))

        case "a":
            frames.append((.link(tag[attribute: "href"].flatMap { $0.isEmpty ? nil : $0 }), []))

        case "img":
            image(tag)

        default:
            if Self.boundaries.contains(name) { boundary() }
        }
    }

    mutating func end(_ name: String) {
        if Self.headings[name] != nil || name == "p" {
            if let index = frames.lastIndex(where: { Self.isBlock($0.frame) }) {
                while frames.count > index + 1 { closeFrame() }
                closeFrame()
                flush()
            }
            return
        }
        switch name {
        case "blockquote":
            boundary()
            if let index = containers.lastIndex(where: { if case .quote = $0.kind { true } else { false } }) {
                while containers.count > index + 1 { closeContainer() }
                closeContainer()
            }

        case "ul", "ol":
            boundary()
            closeItem()
            if case .list = containers[containers.count - 1].kind { closeContainer() }

        case "li":
            boundary()
            closeItem()

        case "strong", "b":
            closeFrame(matching: { if case .strong = $0 { true } else { false } })

        case "em", "i":
            closeFrame(matching: { if case .emphasis = $0 { true } else { false } })

        case "a":
            closeFrame(matching: { if case .link = $0 { true } else { false } })

        default:
            if Self.boundaries.contains(name) { boundary() }
        }
    }

    static func isBlock(_ frame: Frame) -> Bool {
        switch frame {
        case .heading, .paragraph: true
        default: false
        }
    }

    mutating func closeFrame(matching matches: (Frame) -> Bool) {
        guard let index = frames.lastIndex(where: { matches($0.frame) }) else { return }
        guard !frames[index...].contains(where: { Self.isBlock($0.frame) }) else { return }
        while frames.count > index + 1 { closeFrame() }
        closeFrame()
    }

    mutating func image(_ tag: WHATWG.HTML.Token.Tag) {
        for name in ["data-src", "data-lazy-src", "src"] {
            guard let source = tag[attribute: name]?.trimmingPrefix(while: \.isWhitespace), !source.isEmpty else {
                continue
            }
            guard !source.lowercased().hasPrefix("data:") else { continue }
            let alt = tag[attribute: "alt"].map { $0.split(whereSeparator: \.isWhitespace).joined(separator: " ") }
            let title = tag[attribute: "title"].flatMap { $0.isEmpty ? nil : $0 }
            push(
                .image(
                    .init(
                        source: String(source),
                        title: title,
                        description: alt.flatMap { $0.isEmpty ? nil : [.text($0)] } ?? []
                    )
                )
            )
            return
        }
    }
}
