import Cardinal
import WHATWG_HTML
import WHATWG_HTML_Tokenizer

extension CommonMark.Document {
    public init(html: String) {
        var reader = Reader()
        for token in WHATWG.HTML.Tokenizer(html) {
            reader.read(token)
        }
        self.init(reader.finish())
    }
}

extension CommonMark.Document {
    struct Reader {
        var output = CommonMark.Parser.Output()
        var containers = CommonMark.Parser.Small<Level>(repeating: .init(.root, at: 0))
        var frames = CommonMark.Parser.Small<Frame>(repeating: .init(.strong))
        var block: Block?
        var isText = false
        var skipping: String?
        var skipDepth = 0

        init() {
            containers.append(.init(.root, at: 0))
        }
    }
}

extension CommonMark.Document.Reader {

    static let skipped: Set<String> = ["script", "style", "noscript", "template", "title", "form"]
    static let headings: [String: Int] = ["h1": 1, "h2": 2, "h3": 3, "h4": 4, "h5": 5, "h6": 6]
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
            push(text: Self.collapsed(text))

        case .start(let tag):
            start(tag)

        case .end(let tag):
            end(tag)

        case .doctype, .comment, .instruction:
            break
        }
    }

    mutating func finish() -> [CommonMark.Node] {
        boundary()
        while containers.count > 1 {
            closeContainer()
        }
        return output.array(from: 0)
    }
}

extension CommonMark.Document.Reader {
    static func collapsed(_ text: String) -> String {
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
        return collapsed
    }

    var isOpen: Bool {
        guard block?.index != nil else { return false }
        for index in frames.indices.reversed() where !frames[index].isTransparent {
            return frames[index].index != nil
        }
        return true
    }

    mutating func open() {
        if isOpen { return }
        var block = block ?? .init(level: nil, isElement: false)
        if block.index == nil {
            block.index = output.open(block.node)
        }
        self.block = block
        for index in frames.indices where !frames[index].isTransparent && frames[index].index == nil {
            frames[index].index = output.open(frames[index].node)
        }
        isText = false
    }

    mutating func push(text: String) {
        guard !text.isEmpty else { return }
        if isOpen {
            merge(text)
            return
        }
        var text = text
        if text.hasPrefix(" ") {
            text.removeFirst()
            space()
        }
        guard !text.isEmpty else { return }
        open()
        merge(text)
    }

    mutating func space() {
        if block?.index != nil { merge(" ") }
    }

    mutating func merge(_ text: String) {
        let last = output.nodes.endIndex - 1
        guard isText, case .text(var previous) = output.nodes[last] else {
            output.append(.text(text))
            isText = true
            return
        }
        output.nodes[last] = .softBreak
        if previous.hasSuffix(" "), text.hasPrefix(" ") {
            previous.append(contentsOf: text.dropFirst())
        } else {
            previous.append(text)
        }
        output.nodes[last] = .text(previous)
    }

    mutating func trim() -> Bool {
        let last = output.nodes.endIndex - 1
        guard isText, case .text(var text) = output.nodes[last], text.hasSuffix(" ") else { return false }
        text.removeLast()
        if text.isEmpty {
            output.nodes.removeLast()
        } else {
            output.nodes[last] = .text(text)
        }
        return true
    }

    mutating func closeFrame() {
        guard let index = frames.removeLast().index else { return }
        let hasSpace = trim()
        output.close(index)
        isText = false
        if hasSpace { space() }
    }

    mutating func boundary() {
        while !frames.isEmpty {
            closeFrame()
        }
        if let index = block?.index {
            _ = trim()
            output.close(index)
            closed(at: index, isList: false)
        }
        block = nil
        isText = false
    }

    mutating func closed(at index: Int, isList: Bool) {
        let last = containers.endIndex - 1
        if case .list = containers[last].kind {
            output.nodes.truncate(to: index)
        } else {
            containers[last].add(isList: isList)
        }
    }

    mutating func closeContainer() {
        let level = containers.removeLast()
        switch level.kind {
        case .root:
            break

        case .quote:
            guard level.count > 0 else {
                output.nodes.truncate(to: level.index)
                return
            }
            output.close(level.index)
            closed(at: level.index, isList: false)

        case .item:
            guard level.count > 0 else {
                output.nodes.truncate(to: level.index)
                return
            }
            output.close(level.index)
            containers[containers.endIndex - 1].add(item: level)

        case .list(let kind):
            guard level.count > 0 else {
                output.nodes.truncate(to: level.index)
                return
            }
            output.nodes[level.index] = .list(kind: kind, isTight: level.isTight, end: output.count)
            closed(at: level.index, isList: true)
        }
    }

    mutating func openContainer(_ kind: Container) {
        let index: Int
        switch kind {
        case .root: index = output.count
        case .quote: index = output.open(.quote(end: 0))
        case .item: index = output.open(.item(end: 0))
        case .list(let kind): index = output.open(.list(kind: kind, isTight: true, end: 0))
        }
        containers.append(.init(kind, at: index))
    }

    mutating func closeItem() {
        guard case .item = containers[containers.endIndex - 1].kind else { return }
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
            block = .init(level: level, isElement: true)
            return
        }
        switch name {
        case "p":
            boundary()
            block = .init(level: nil, isElement: true)

        case "blockquote":
            boundary()
            openContainer(.quote)

        case "ul", "ol":
            boundary()
            let start = tag[attribute: "start"].flatMap { Int($0) } ?? 1
            openContainer(.list(name == "ul" ? .bullet : .ordered(start: start)))

        case "li":
            boundary()
            closeItem()
            if case .list = containers[containers.endIndex - 1].kind {
                openContainer(.item)
            }

        case "strong", "b":
            frames.append(.init(.strong))

        case "em", "i":
            frames.append(.init(.emphasis))

        case "a":
            frames.append(.init(.link(tag[attribute: "href"].flatMap { $0.isEmpty ? nil : $0 })))

        case "img":
            image(tag)

        default:
            if Self.separates(tag) { boundary() }
        }
    }

    mutating func end(_ tag: WHATWG.HTML.Token.Tag) {
        let name = tag.name
        if Self.headings[name] != nil || name == "p" {
            if block?.isElement == true { boundary() }
            return
        }
        switch name {
        case "blockquote":
            boundary()
            closeQuote()

        case "ul", "ol":
            boundary()
            closeItem()
            if case .list = containers[containers.endIndex - 1].kind { closeContainer() }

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
            if Self.separates(tag) { boundary() }
        }
    }

    static func separates(_ tag: WHATWG.HTML.Token.Tag) -> Bool {
        switch tag.display {
        case .block, .lineBreak: true
        case .inline, .none: false
        }
    }

    mutating func closeQuote() {
        for index in containers.indices.reversed() {
            guard case .quote = containers[index].kind else { continue }
            while containers.count > index { closeContainer() }
            return
        }
    }

    mutating func closeFrame(matching matches: (Frame.Kind) -> Bool) {
        for index in frames.indices.reversed() where matches(frames[index].kind) {
            while frames.count > index { closeFrame() }
            return
        }
    }

    mutating func image(_ tag: WHATWG.HTML.Token.Tag) {
        for name in ["data-src", "data-lazy-src", "src"] {
            guard let source = tag[attribute: name]?.trimmingPrefix(while: \.isWhitespace), !source.isEmpty else {
                continue
            }
            guard !source.lowercased().hasPrefix("data:") else { continue }
            var description = Self.collapsed(tag[attribute: "alt"] ?? "")
            if description.hasPrefix(" ") { description.removeFirst() }
            if description.hasSuffix(" ") { description.removeLast() }
            let title = tag[attribute: "title"].flatMap { $0.isEmpty ? nil : $0 }
            open()
            let image = output.open(.image(source: String(source), title: title, end: 0))
            if !description.isEmpty { output.append(.text(description)) }
            output.close(image)
            isText = false
            return
        }
    }
}
