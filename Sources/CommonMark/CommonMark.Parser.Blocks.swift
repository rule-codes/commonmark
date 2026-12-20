import ASCII
import Cardinal

extension CommonMark.Parser {
    struct Blocks {
        let parser: CommonMark.Parser
        var nodes = Small<Node>(repeating: Node(kind: .document, startLine: 0))
        var tip = 0
        var references = References()
        var lineNumber = 0
        var scratch: [Byte] = []
        var bytes: [Byte] = []
        var lineStart = 0
        var lineEnd = 0
        var lineNext = 0
        var isPlain = true

        init(parser: CommonMark.Parser) {
            self.parser = parser
            nodes.append(Node(kind: .document, startLine: 0))
        }
    }
}

extension CommonMark.Parser.Blocks {
    typealias Node = CommonMark.Parser.Node
    typealias Line = CommonMark.Parser.Line
    typealias Scan = CommonMark.Parser.Scan
    typealias Grammar = CommonMark.Parser.Grammar

    var hasExtensions: Bool { !parser.starts.isEmpty }

    mutating func process(_ source: Span<Byte>, _ start: Int, _ end: Int, _ next: Int) {
        lineNumber += 1
        lineStart = start
        lineEnd = end
        lineNext = next
        isPlain = next == end || source[end] == .ascii.lf
        if hasExtensions {
            bytes.removeAll(keepingCapacity: true)
            for index in start..<end {
                bytes.append(source[index])
            }
            bytes.append(.ascii.lf)
        }
        var line = Line.View(bytes: source.extracting(start..<end))
        line.findNextNonspace()
        if closes(line.position, source) { return }
        var allMatched = false
        guard let lastMatched = continueOpenBlocks(&line, source, allMatched: &allMatched) else { return }
        var container = lastMatched
        openNewBlocks(&line, source, container: &container, allMatched: allMatched)
        addText(&line, source, container: container, lastMatched: lastMatched)
    }

    mutating func finish(_ source: Span<Byte>) {
        while tip != 0 {
            tip = finalize(tip, source)
        }
        _ = finalize(0, source)
    }

    func line(_ position: Line.Position) -> Line {
        var line = Line(bytes: bytes)
        line.position = position
        return line
    }
}

extension CommonMark.Parser.Blocks {
    mutating func closes(_ position: Line.Position, _ source: Span<Byte>) -> Bool {
        guard hasExtensions else { return false }
        switch nodes[tip].kind {
        case .code, .html: return false
        default: break
        }
        var current: Int? = tip
        while let node = current {
            if case .extension(let block) = nodes[node].kind, nodes[node].isOpen, block.closes(line(position)) {
                while tip != node {
                    tip = finalize(tip, source)
                }
                tip = finalize(node, source)
                return true
            }
            current = nodes[node].parent
        }
        return false
    }

    mutating func continueOpenBlocks(_ line: inout Line.View, _ source: Span<Byte>, allMatched: inout Bool) -> Int? {
        allMatched = false
        var container = 0
        while let last = nodes[container].last, nodes[last].isOpen {
            container = last
            line.findNextNonspace()
            var matched = true
            switch nodes[container].kind {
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
                } else if line.isBlank, nodes[container].first != nil {
                    line.advance(by: line.nextNonspace - line.offset, columns: false)
                } else {
                    matched = false
                }

            case .code(let fence):
                if let fence {
                    var closing = 0
                    if line.indent <= 3, line.byte(at: line.nextNonspace) == fence.character {
                        closing = Grammar.Fence.Closing(character: fence.character).match(line.bytes, at: line.nextNonspace)?.output ?? 0
                    }
                    if closing >= fence.length {
                        tip = finalize(container, source)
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
                var extended = self.line(line.position)
                let result = block.continue(&extended)
                line.position = extended.position.clamped(to: line.bytes.count)
                nodes[container].kind = .extension(block)
                switch result {
                case .matched:
                    break

                case .unmatched:
                    matched = false

                case .closed:
                    while tip != container {
                        tip = finalize(tip, source)
                    }
                    tip = finalize(container, source)
                    return nil
                }
            }
            if !matched {
                return nodes[container].parent ?? 0
            }
        }
        allMatched = true
        return container
    }
}

extension CommonMark.Parser.Blocks {
    mutating func openNewBlocks(_ line: inout Line.View, _ source: Span<Byte>, container: inout Int, allMatched: Bool) {
        var maybeLazy = nodes[tip].isParagraph
        while !nodes[container].acceptsLines || nodes[container].isInterruptible {
            line.findNextNonspace()
            let indented = line.isIndented
            let next = line.byte(at: line.nextNonspace)
            let isParagraph = nodes[container].isParagraph

            if let opened = openExtension(&line, source, container: container) {
                container = opened
                if case .extension(let block) = nodes[opened].kind, !block.isContainer || block.acceptsLines {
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
                container = add(.quote, to: container, source)
            } else if !indented, let heading = Grammar.Heading().match(line.bytes, at: line.nextNonspace)?.output {
                line.advance(by: line.nextNonspace + heading.length - line.offset, columns: false)
                container = add(.heading(level: heading.level, isSetext: false), to: container, source)
            } else if !indented, let fence = Grammar.Fence().match(line.bytes, at: line.nextNonspace)?.output {
                let offset = line.nextNonspace - line.offset
                container = add(
                    .code(Node.Fence(character: fence.character, length: fence.length, offset: offset)),
                    to: container,
                    source
                )
                line.advance(by: line.nextNonspace + fence.length - line.offset, columns: false)
            } else if !indented,
                let type = Grammar.HTML.Block(interruptsParagraph: isParagraph).match(line.bytes, at: line.nextNonspace)?.output
            {
                container = add(.html(type), to: container, source)
            } else if !indented, isParagraph, let level = Grammar.Setext().match(line.bytes, at: line.nextNonspace)?.output {
                if define(in: container, source) {
                    nodes[container].kind = .heading(level: level, isSetext: true)
                    line.advance(by: line.bytes.count - line.offset, columns: false)
                }
            } else if !indented, !(isParagraph && !allMatched), Grammar.Break().match(line.bytes, at: line.nextNonspace) != nil {
                container = add(.thematicBreak, to: container, source)
                line.advance(by: line.bytes.count - line.offset, columns: false)
            } else if !indented,
                let parsed = Grammar.List.Marker(interruptsParagraph: isParagraph).match(line.bytes, at: line.nextNonspace)?.output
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
                if case .list(let existing) = nodes[container].kind {
                    matchesList = Scan.listsMatch(existing, marker)
                }
                if !matchesList {
                    container = add(.list(marker), to: container, source)
                }
                container = add(.item(marker), to: container, source)
            } else if indented, !maybeLazy, !line.isBlank {
                line.advance(by: 4, columns: true)
                container = add(.code(nil), to: container, source)
            } else {
                break
            }

            if nodes[container].acceptsLines {
                break
            }
            maybeLazy = false
        }
    }

    mutating func openExtension(_ line: inout Line.View, _ source: Span<Byte>, container: Int) -> Int? {
        guard hasExtensions else { return nil }
        let node = nodes[container]
        var block: (any CommonMark.Parser.Block)?
        if case .extension(let existing) = node.kind {
            block = existing
        }
        var parentBlock: (any CommonMark.Parser.Block)?
        var parentKind: CommonMark.Parser.Container.Kind?
        if let parent = node.parent {
            parentKind = nodes[parent].container
            if case .extension(let existing) = nodes[parent].kind {
                parentBlock = existing
            }
        }
        let paragraph = node.isParagraph ? copy(node.content, source) : []
        let view = CommonMark.Parser.Container(
            kind: node.container,
            block: block,
            paragraph: paragraph,
            parent: parentKind,
            parentBlock: parentBlock,
            isEmpty: node.first == nil
        )
        for start in parser.starts {
            var attempt = self.line(line.position)
            guard let opening = start.start(&attempt, in: view) else { continue }
            line.position = attempt.position.clamped(to: line.bytes.count)
            if opening.takesLastParagraphLine, node.isParagraph {
                var end = paragraph.endIndex
                if paragraph.last == .ascii.lf { end -= 1 }
                if let lastBreak = paragraph[..<end].lastIndex(of: .ascii.lf) {
                    var before = Node(kind: .paragraph, startLine: node.startLine)
                    before.content = Node.Content(
                        start: node.content.start,
                        end: node.content.start + lastBreak + 1,
                        isScratch: node.content.isScratch
                    )
                    before.isOpen = false
                    let inserted = insert(before, before: container)
                    if !define(in: inserted, source) {
                        remove(inserted)
                    }
                }
                nodes[container].content = Node.Content(
                    start: node.content.end,
                    end: node.content.end,
                    isScratch: node.content.isScratch
                )
                nodes[container].kind = .extension(opening.block)
                return container
            }
            return add(.extension(opening.block), to: container, source)
        }
        return nil
    }

    func copy(_ content: Node.Content, _ source: Span<Byte>) -> [Byte] {
        var result: [Byte] = []
        result.reserveCapacity(content.range.count)
        for index in content.range {
            result.append(content.isScratch ? scratch[index] : source[index])
        }
        return result
    }
}

extension CommonMark.Parser.Blocks {
    mutating func addText(_ line: inout Line.View, _ source: Span<Byte>, container: Int, lastMatched: Int) {
        var container = container
        line.findNextNonspace()
        if line.isBlank, let last = nodes[container].last {
            nodes[last].lastLineBlank = true
        }
        let lastLineBlank: Bool
        switch nodes[container].kind {
        case .quote, .heading, .thematicBreak:
            lastLineBlank = false

        case .code(let fence) where fence != nil:
            lastLineBlank = false

        case .item where nodes[container].first == nil && nodes[container].startLine == lineNumber:
            lastLineBlank = false

        default:
            lastLineBlank = line.isBlank
        }
        nodes[container].lastLineBlank = lastLineBlank
        var ancestor = nodes[container].parent
        while let node = ancestor {
            nodes[node].lastLineBlank = false
            ancestor = nodes[node].parent
        }

        if tip != lastMatched, container == lastMatched, !line.isBlank, nodes[tip].isParagraph {
            add(line.position, to: tip, source)
            return
        }
        while tip != lastMatched {
            tip = finalize(tip, source)
        }
        switch nodes[container].kind {
        case .code:
            add(line.position, to: container, source)

        case .html(let type):
            add(line.position, to: container, source)
            if CommonMark.Parser.HTML.blockEnds(type, line.bytes, from: line.nextNonspace) {
                container = finalize(container, source)
            }

        case .extension(var block) where block.acceptsLines:
            if !(line.isBlank && block.isInterruptible) {
                if block.isInterruptible {
                    line.advanceToNextNonspace()
                }
                block.add(self.line(line.position))
                nodes[container].kind = .extension(block)
            }

        default:
            if line.isBlank {
                break
            } else if nodes[container].acceptsLines {
                if case .heading(_, false) = nodes[container].kind {
                    let end = Scan.headingEnd(line.bytes, from: line.offset)
                    line.advanceToNextNonspace()
                    if line.offset < end {
                        nodes[container].content = Node.Content(start: lineStart + line.offset, end: lineStart + end)
                    }
                } else {
                    line.advanceToNextNonspace()
                    add(line.position, to: container, source)
                }
            } else {
                container = add(.paragraph, to: container, source)
                line.advanceToNextNonspace()
                add(line.position, to: container, source)
            }
        }
        tip = container
    }

    mutating func add(_ position: Line.Position, to index: Int, _ source: Span<Byte>) {
        var offset = position.offset
        var spaces = 0
        if position.partiallyConsumedTab {
            offset += 1
            spaces = 4 - (position.column % 4)
        }
        let from = min(lineStart + offset, lineEnd)
        var content = nodes[index].content
        if spaces == 0, isPlain, !content.isScratch || content.isEmpty, content.isEmpty || content.end == from {
            if content.isEmpty {
                content.start = from
            }
            content.end = lineNext
            content.isScratch = false
        } else {
            if !content.isScratch || content.end != scratch.count {
                let start = scratch.count
                for index in content.range {
                    scratch.append(content.isScratch ? scratch[index] : source[index])
                }
                content = Node.Content(start: start, end: scratch.count, isScratch: true)
            }
            for _ in 0..<spaces {
                scratch.append(.ascii.space)
            }
            for index in from..<lineEnd {
                scratch.append(source[index])
            }
            scratch.append(.ascii.lf)
            content.end = scratch.count
        }
        nodes[index].content = content
    }

    mutating func add(_ kind: Node.Kind, to parent: Int, _ source: Span<Byte>) -> Int {
        var parent = parent
        while !nodes[parent].canContain(kind) {
            parent = finalize(parent, source)
        }
        var node = Node(kind: kind, startLine: lineNumber)
        node.parent = parent
        node.previous = nodes[parent].last
        let index = nodes.count
        nodes.append(node)
        if let last = nodes[parent].last {
            nodes[last].next = index
        } else {
            nodes[parent].first = index
        }
        nodes[parent].last = index
        return index
    }

    mutating func insert(_ node: Node, before sibling: Int) -> Int {
        var node = node
        let index = nodes.count
        let parent = nodes[sibling].parent
        node.parent = parent
        node.next = sibling
        node.previous = nodes[sibling].previous
        nodes.append(node)
        if let previous = nodes[sibling].previous {
            nodes[previous].next = index
        } else if let parent {
            nodes[parent].first = index
        }
        nodes[sibling].previous = index
        return index
    }

    mutating func remove(_ index: Int) {
        let node = nodes[index]
        if let previous = node.previous {
            nodes[previous].next = node.next
        } else if let parent = node.parent {
            nodes[parent].first = node.next
        }
        if let next = node.next {
            nodes[next].previous = node.previous
        } else if let parent = node.parent {
            nodes[parent].last = node.previous
        }
        nodes[index].parent = nil
        nodes[index].previous = nil
        nodes[index].next = nil
    }
}

extension CommonMark.Parser.Blocks {
    mutating func define(in index: Int, _ source: Span<Byte>) -> Bool {
        let content = nodes[index].content
        let consumed: Int
        let remains: Bool
        if content.isScratch {
            let span = scratch.span.extracting(content.range)
            consumed = references.define(from: span)
            remains = Scan.hasContent(span, consumed..<span.count)
        } else {
            let span = source.extracting(content.range)
            consumed = references.define(from: span)
            remains = Scan.hasContent(span, consumed..<span.count)
        }
        nodes[index].content.start += consumed
        return remains
    }

    mutating func finalize(_ index: Int, _ source: Span<Byte>) -> Int {
        let parent = nodes[index].parent ?? 0
        nodes[index].isOpen = false
        switch nodes[index].kind {
        case .paragraph:
            if !define(in: index, source) {
                remove(index)
            }

        case .code(let fence):
            let content = nodes[index].content
            let code =
                if content.isScratch {
                    Self.code(content, fenced: fence != nil, scratch.span.extracting(content.range))
                } else {
                    Self.code(content, fenced: fence != nil, source.extracting(content.range))
                }
            nodes[index].content = code.content
            nodes[index].info = code.info

        case .list:
            nodes[index].isTight = isTight(index)

        default:
            break
        }
        return parent
    }

    static func code(_ content: Node.Content, fenced: Bool, _ span: Span<Byte>) -> (content: Node.Content, info: String?) {
        var content = content
        if !fenced {
            let end = Scan.trailingBlankLinesStart(span, 0..<span.count)
            content.end = content.start + (end > 0 && end < span.count ? end + 1 : end)
            return (content, nil)
        }
        var end = 0
        while end < span.count, span[end] != .ascii.lf { end += 1 }
        let info = CommonMark.Parser.Text.trimmed(CommonMark.Parser.Escape.unescape(span.extracting(0..<end)))
        content.start += min(end + 1, span.count)
        return (content, info.isEmpty ? nil : info)
    }

    func isTight(_ list: Int) -> Bool {
        var item = nodes[list].first
        while let current = item {
            let hasNext = nodes[current].next != nil
            if nodes[current].lastLineBlank, hasNext {
                return false
            }
            var child = nodes[current].first
            while let sub = child {
                if hasNext || nodes[sub].next != nil, endsWithBlankLine(sub) {
                    return false
                }
                child = nodes[sub].next
            }
            item = nodes[current].next
        }
        return true
    }

    func endsWithBlankLine(_ index: Int) -> Bool {
        var current: Int? = index
        while let node = current {
            if nodes[node].lastLineBlank { return true }
            switch nodes[node].kind {
            case .list, .item: current = nodes[node].last
            default: current = nil
            }
        }
        return false
    }
}

extension CommonMark.Parser.Blocks {
    func emit(_ source: Span<Byte>, into output: inout CommonMark.Parser.Output) {
        emitChildren(of: 0, source, into: &output)
    }

    func emitChildren(of index: Int, _ source: Span<Byte>, into output: inout CommonMark.Parser.Output) {
        var child = nodes[index].first
        while let current = child {
            emit(current, source, into: &output)
            child = nodes[current].next
        }
    }

    func emit(_ index: Int, _ source: Span<Byte>, into output: inout CommonMark.Parser.Output) {
        let node = nodes[index]
        switch node.kind {
        case .document, .item:
            emitChildren(of: index, source, into: &output)

        case .quote:
            let opened = output.open(.quote(end: 0))
            emitChildren(of: index, source, into: &output)
            output.close(opened)

        case .list(let marker):
            let kind: CommonMark.Block.List.Kind = marker.bullet == nil ? .ordered(start: marker.start) : .bullet
            let opened = output.open(.list(kind: kind, isTight: node.isTight, end: 0))
            var item = node.first
            while let current = item {
                let entry = output.open(.item(end: 0))
                emitChildren(of: current, source, into: &output)
                output.close(entry)
                item = nodes[current].next
            }
            output.close(opened)

        case .paragraph:
            let opened = output.open(.paragraph(end: 0))
            inlines(node.content, source, into: &output)
            output.close(opened)

        case .heading(let level, _):
            let opened = output.open(.heading(level: Cardinal(UInt(level)), end: 0))
            inlines(node.content, source, into: &output)
            output.close(opened)

        case .thematicBreak:
            output.append(.thematicBreak)

        case .code(let fence):
            let text =
                if node.content.isScratch {
                    Self.code(scratch.span.extracting(node.content.range), fenced: fence != nil)
                } else {
                    Self.code(source.extracting(node.content.range), fenced: fence != nil)
                }
            output.append(.code(info: node.info, text: text))

        case .html:
            let text =
                if node.content.isScratch {
                    Self.html(scratch.span.extracting(node.content.range))
                } else {
                    Self.html(source.extracting(node.content.range))
                }
            output.append(.html(text))

        case .extension(let block):
            let mark = output.count
            emitChildren(of: index, source, into: &output)
            let children = output.array(from: mark)
            let blocks = CommonMark.Document.blocks(children, mark..<output.count, base: mark)
            output.nodes.truncate(to: mark)
            let parser = parser
            let references = references
            let finished = block.finish(blocks) { text in
                Self.inlines(of: text, parser: parser, references: references)
            }
            output.append(block: finished)
        }
    }

    static func code(_ bytes: Span<Byte>, fenced: Bool) -> String {
        var text = CommonMark.Parser.Text.string(bytes)
        if let last = bytes.indices.last {
            if bytes[last] != .ascii.lf {
                text.append("\n")
            }
        } else if !fenced {
            text.append("\n")
        }
        return text
    }

    static func html(_ bytes: Span<Byte>) -> String {
        if let last = bytes.indices.last, bytes[last] == .ascii.lf {
            return CommonMark.Parser.Text.string(bytes.extracting(0..<last))
        }
        return CommonMark.Parser.Text.string(bytes)
    }

    func inlines(_ content: Node.Content, _ source: Span<Byte>, into output: inout CommonMark.Parser.Output) {
        if content.isScratch {
            var inlines = CommonMark.Parser.Inlines(scratch.span.extracting(content.range), parser: parser, references: references)
            inlines.parse()
            inlines.emit(into: &output)
        } else {
            var inlines = CommonMark.Parser.Inlines(source.extracting(content.range), parser: parser, references: references)
            inlines.parse()
            inlines.emit(into: &output)
        }
    }

    static func inlines(
        of text: String,
        parser: CommonMark.Parser,
        references: CommonMark.Parser.References
    ) -> [CommonMark.Inline] {
        text.utf8.span.bytes { bytes in
            var inlines = CommonMark.Parser.Inlines(bytes, parser: parser, references: references)
            inlines.parse()
            var output = CommonMark.Parser.Output()
            inlines.emit(into: &output)
            let nodes = output.nodes.array
            return CommonMark.Document.inlines(nodes, 0..<nodes.count, base: 0)
        }
    }
}
