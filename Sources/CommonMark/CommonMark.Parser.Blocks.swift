import ASCII

extension CommonMark.Parser {
    struct Blocks {
        let parser: CommonMark.Parser
        let document: Node
        var tip: Node
        var references = References()
        var lineNumber = 0

        init(parser: CommonMark.Parser) {
            self.parser = parser
            self.document = Node(kind: .document, startLine: 0)
            self.tip = document
        }
    }
}

extension CommonMark.Parser.Blocks {
    typealias Node = CommonMark.Parser.Node
    typealias Line = CommonMark.Parser.Line
    typealias Scan = CommonMark.Parser.Scan

    mutating func process(_ bytes: [Byte]) {
        lineNumber += 1
        var line = Line(bytes: bytes)
        line.findNextNonspace()
        if closes(line) { return }
        var allMatched = false
        guard let lastMatched = continueOpenBlocks(&line, allMatched: &allMatched) else { return }
        var container = lastMatched
        openNewBlocks(&line, container: &container, allMatched: allMatched)
        addText(&line, container: container, lastMatched: lastMatched)
    }

    mutating func finish() -> Node {
        while tip !== document {
            tip = finalize(tip)
        }
        _ = finalize(document)
        return document
    }
}

extension CommonMark.Parser.Blocks {
    mutating func closes(_ line: Line) -> Bool {
        switch tip.kind {
        case .code, .html: return false
        default: break
        }
        var current: Node? = tip
        while let node = current {
            if case .extension(let block) = node.kind, node.isOpen, block.closes(line) {
                while tip !== node {
                    tip = finalize(tip)
                }
                tip = finalize(node)
                return true
            }
            current = node.parent
        }
        return false
    }

    mutating func continueOpenBlocks(_ line: inout Line, allMatched: inout Bool) -> Node? {
        allMatched = false
        var container = document
        while let last = container.children.last, last.isOpen {
            container = last
            line.findNextNonspace()
            var matched = true
            switch container.kind {
            case .document, .list:
                break

            case .quote:
                if !line.isIndented, line.byte(at: line.nextNonspace) == .ascii.greaterThanSign {
                    line.advance(by: line.indent + 1, columns: true)
                    if Scan.isSpaceOrTab(line.byte(at: line.offset)) {
                        line.advance(by: 1, columns: true)
                    }
                } else {
                    matched = false
                }

            case .item(let marker):
                if line.indent >= marker.offset + marker.padding {
                    line.advance(by: marker.offset + marker.padding, columns: true)
                } else if line.isBlank, !container.children.isEmpty {
                    line.advance(by: line.nextNonspace - line.offset, columns: false)
                } else {
                    matched = false
                }

            case .code(let fence):
                if let fence {
                    var closing = 0
                    if line.indent <= 3, line.byte(at: line.nextNonspace) == fence.character {
                        closing = CommonMark.Parser.Grammar.Fence.Closing(character: fence.character).match(line.bytes, at: line.nextNonspace)?.output ?? 0
                    }
                    if closing >= fence.length {
                        tip = finalize(container)
                        return nil
                    }
                    var remaining = fence.offset
                    while remaining > 0, Scan.isSpaceOrTab(line.byte(at: line.offset)) {
                        line.advance(by: 1, columns: true)
                        remaining -= 1
                    }
                } else if line.indent >= 4 {
                    line.advance(by: 4, columns: true)
                } else if line.isBlank {
                    line.advance(by: line.nextNonspace - line.offset, columns: false)
                } else {
                    matched = false
                }

            case .heading, .thematicBreak:
                matched = false

            case .html(let type):
                if line.isBlank, type == 6 || type == 7 {
                    matched = false
                }

            case .paragraph:
                if line.isBlank {
                    matched = false
                }

            case .extension(var block):
                let result = block.continue(&line)
                container.kind = .extension(block)
                switch result {
                case .matched:
                    break

                case .unmatched:
                    matched = false

                case .closed:
                    while tip !== container {
                        tip = finalize(tip)
                    }
                    tip = finalize(container)
                    return nil
                }
            }
            if !matched {
                return container.parent ?? document
            }
        }
        allMatched = true
        return container
    }
}

extension CommonMark.Parser.Blocks {
    mutating func openNewBlocks(_ line: inout Line, container: inout Node, allMatched: Bool) {
        var maybeLazy = tip.isParagraph
        while !container.acceptsLines || container.isInterruptible {
            line.findNextNonspace()
            let indented = line.isIndented
            let next = line.byte(at: line.nextNonspace)

            if let opened = openExtension(&line, container: container) {
                container = opened
                if case .extension(let block) = opened.kind, !block.isContainer || block.acceptsLines {
                    break
                }
                maybeLazy = false
                continue
            }

            if !indented, next == .ascii.greaterThanSign {
                line.advance(by: line.nextNonspace + 1 - line.offset, columns: false)
                if Scan.isSpaceOrTab(line.byte(at: line.offset)) {
                    line.advance(by: 1, columns: true)
                }
                container = add(.quote, to: container)
            } else if !indented, let heading = CommonMark.Parser.Grammar.Heading().match(line.bytes, at: line.nextNonspace)?.output {
                line.advance(by: line.nextNonspace + heading.length - line.offset, columns: false)
                container = add(.heading(level: heading.level, isSetext: false), to: container)
            } else if !indented, let fence = CommonMark.Parser.Grammar.Fence().match(line.bytes, at: line.nextNonspace)?.output {
                let offset = line.nextNonspace - line.offset
                container = add(
                    .code(Node.Fence(character: fence.character, length: fence.length, offset: offset)),
                    to: container
                )
                line.advance(by: line.nextNonspace + fence.length - line.offset, columns: false)
            } else if !indented,
                let type = CommonMark.Parser.Grammar.HTML.Block(interruptsParagraph: container.isParagraph)
                    .match(line.bytes, at: line.nextNonspace)?.output
            {
                container = add(.html(type), to: container)
            } else if !indented, container.isParagraph, let level = CommonMark.Parser.Grammar.Setext().match(line.bytes, at: line.nextNonspace)?.output {
                if define(in: container) {
                    container.kind = .heading(level: level, isSetext: true)
                    line.advance(by: line.bytes.endIndex - 1 - line.offset, columns: false)
                }
            } else if !indented, !(container.isParagraph && !allMatched),
                CommonMark.Parser.Grammar.Break().match(line.bytes, at: line.nextNonspace) != nil
            {
                container = add(.thematicBreak, to: container)
                line.advance(by: line.bytes.endIndex - 1 - line.offset, columns: false)
            } else if !indented,
                let parsed = CommonMark.Parser.Grammar.List.Marker(interruptsParagraph: container.isParagraph)
                    .match(line.bytes, at: line.nextNonspace)?.output
            {
                var marker = parsed.marker
                let markerIndent = line.indent
                line.advance(by: line.nextNonspace + parsed.length - line.offset, columns: false)
                let savedTab = line.partiallyConsumedTab
                let savedOffset = line.offset
                let savedColumn = line.column
                while line.column - savedColumn <= 5, Scan.isSpaceOrTab(line.byte(at: line.offset)) {
                    line.advance(by: 1, columns: true)
                }
                let spaces = line.column - savedColumn
                if spaces >= 5 || spaces < 1 || Scan.isLineEnd(line.byte(at: line.offset)) {
                    marker.padding = parsed.length + 1
                    line.restore(offset: savedOffset, column: savedColumn, partiallyConsumedTab: savedTab)
                    if spaces > 0 {
                        line.advance(by: 1, columns: true)
                    }
                } else {
                    marker.padding = parsed.length + spaces
                }
                marker.offset = markerIndent
                var matchesList = false
                if case .list(let existing) = container.kind {
                    matchesList = Scan.listsMatch(existing, marker)
                }
                if !matchesList {
                    container = add(.list(marker), to: container)
                }
                container = add(.item(marker), to: container)
            } else if indented, !maybeLazy, !line.isBlank {
                line.advance(by: 4, columns: true)
                container = add(.code(nil), to: container)
            } else {
                break
            }

            if container.acceptsLines {
                break
            }
            maybeLazy = false
        }
    }

    mutating func openExtension(_ line: inout Line, container: Node) -> Node? {
        guard !parser.starts.isEmpty else { return nil }
        var block: (any CommonMark.Parser.Block)?
        if case .extension(let existing) = container.kind {
            block = existing
        }
        var parentBlock: (any CommonMark.Parser.Block)?
        if let parent = container.parent, case .extension(let existing) = parent.kind {
            parentBlock = existing
        }
        let view = CommonMark.Parser.Container(
            kind: container.container,
            block: block,
            paragraph: container.isParagraph ? container.content : [],
            parent: container.parent?.container,
            parentBlock: parentBlock
        )
        for start in parser.starts {
            var attempt = line
            guard let opening = start.start(&attempt, in: view) else { continue }
            line = attempt
            if opening.takesLastParagraphLine, container.isParagraph {
                var content = container.content
                if content.last == .ascii.lf { content.removeLast() }
                if let lastBreak = content.lastIndex(of: .ascii.lf) {
                    let before = Node(kind: .paragraph, startLine: container.startLine)
                    before.content = Array(content[...lastBreak])
                    before.isOpen = false
                    container.parent?.insert(before, before: container)
                    if !define(in: before) {
                        container.parent?.remove(before)
                    }
                }
                container.content = []
                container.kind = .extension(opening.block)
                return container
            }
            return add(.extension(opening.block), to: container)
        }
        return nil
    }
}

extension CommonMark.Parser.Blocks {
    mutating func addText(_ line: inout Line, container: Node, lastMatched: Node) {
        var container = container
        line.findNextNonspace()
        if line.isBlank, let last = container.children.last {
            last.lastLineBlank = true
        }
        let lastLineBlank: Bool
        switch container.kind {
        case .quote, .heading, .thematicBreak:
            lastLineBlank = false

        case .code(let fence) where fence != nil:
            lastLineBlank = false

        case .item where container.children.isEmpty && container.startLine == lineNumber:
            lastLineBlank = false

        default:
            lastLineBlank = line.isBlank
        }
        container.lastLineBlank = lastLineBlank
        var ancestor = container.parent
        while let node = ancestor {
            node.lastLineBlank = false
            ancestor = node.parent
        }

        if tip !== lastMatched, container === lastMatched, !line.isBlank, tip.isParagraph {
            add(line, to: tip)
            return
        }
        while tip !== lastMatched {
            tip = finalize(tip)
        }
        switch container.kind {
        case .code:
            add(line, to: container)

        case .html(let type):
            add(line, to: container)
            if CommonMark.Parser.HTML.blockEnds(type, line.bytes, from: line.nextNonspace) {
                container = finalize(container)
            }

        case .extension(var block) where block.acceptsLines:
            if !(line.isBlank && block.isInterruptible) {
                if block.isInterruptible {
                    line.advanceToNextNonspace()
                }
                block.add(line)
                container.kind = .extension(block)
            }

        default:
            if line.isBlank {
                break
            } else if container.acceptsLines {
                if case .heading(_, false) = container.kind {
                    let end = Scan.headingEnd(line.bytes, from: line.offset)
                    line.advanceToNextNonspace()
                    if line.offset < end {
                        container.content.append(contentsOf: line.bytes[line.offset..<end])
                    }
                } else {
                    line.advanceToNextNonspace()
                    add(line, to: container)
                }
            } else {
                container = add(.paragraph, to: container)
                line.advanceToNextNonspace()
                add(line, to: container)
            }
        }
        tip = container
    }

    func add(_ line: Line, to node: Node) {
        var offset = line.offset
        if line.partiallyConsumedTab {
            offset += 1
            let spaces = 4 - (line.column % 4)
            node.content.append(contentsOf: repeatElement(.ascii.space, count: spaces))
        }
        if offset < line.bytes.count {
            node.content.append(contentsOf: line.bytes[offset...])
        }
    }

    mutating func add(_ kind: Node.Kind, to parent: Node) -> Node {
        var parent = parent
        while !parent.canContain(kind) {
            parent = finalize(parent)
        }
        let node = Node(kind: kind, startLine: lineNumber)
        parent.append(node)
        return node
    }
}

extension CommonMark.Parser.Blocks {
    mutating func define(in paragraph: Node) -> Bool {
        let consumed = references.define(from: paragraph.content)
        if consumed > 0 {
            paragraph.content.removeFirst(consumed)
        }
        return paragraph.content.contains { !Scan.isWhitespace($0) }
    }

    mutating func finalize(_ node: Node) -> Node {
        let parent = node.parent ?? document
        node.isOpen = false
        switch node.kind {
        case .paragraph:
            if !define(in: node) {
                parent.remove(node)
            }

        case .code(let fence):
            if fence == nil {
                Scan.removeTrailingBlankLines(&node.content)
                node.content.append(.ascii.lf)
            } else {
                let end = node.content.firstIndex(of: .ascii.lf) ?? node.content.count
                node.info = Scan.trimmed(CommonMark.Parser.Escape.unescape(node.content[..<end]))
                node.content.removeFirst(min(end + 1, node.content.count))
            }

        case .list:
            node.isTight = isTight(node)

        default:
            break
        }
        return parent
    }

    func isTight(_ list: Node) -> Bool {
        for index in list.children.indices {
            let item = list.children[index]
            let hasNext = index + 1 < list.children.count
            if item.lastLineBlank, hasNext {
                return false
            }
            for subindex in item.children.indices {
                let child = item.children[subindex]
                if hasNext || subindex + 1 < item.children.count, child.endsWithBlankLine {
                    return false
                }
            }
        }
        return true
    }
}
