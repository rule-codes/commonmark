import ASCII
import Cardinal
import Text

extension CommonMark.Parser {
    struct Blocks {
        let parser: CommonMark.Parser
        var nodes = Small<Node>(repeating: Node(kind: .document, startLine: 0))
        var tip = 0
        var references = References()
        var lineNumber = 0
        var scratch: [Byte] = []
        var lineStart = 0
        var lineEnd = 0
        var lineNext = 0
        var isPlain = true
        let isLocated: Bool
        var origin = Origin()
        var lineStarts: [Text::Text.Position] = []

        init(parser: CommonMark.Parser, isLocated: Bool) {
            self.parser = parser
            self.isLocated = isLocated
            if isLocated { lineStarts.append(Origin.position(0)) }
            nodes.append(Node(kind: .document, startLine: 0))
        }
    }
}

extension CommonMark.Parser.Blocks {
    typealias Node = CommonMark.Parser.Node
    typealias Line = CommonMark.Parser.Line
    typealias Scan = CommonMark.Parser.Scan
    typealias Grammar = CommonMark.Parser.Grammar
    typealias Origin = CommonMark.Parser.Origin

    var hasExtensions: Bool { !parser.starts.isEmpty }

    mutating func process(_ source: Span<Byte>) {
        var start = 0
        while start < source.count {
            var end = start
            while end < source.count, source[end] != .ascii.lf, source[end] != .ascii.cr {
                end += 1
            }
            var next = end
            if next < source.count {
                let crlf = source[next] == .ascii.cr && next + 1 < source.count && source[next + 1] == .ascii.lf
                next += crlf ? 2 : 1
                if isLocated { lineStarts.append(Origin.position(next)) }
            }
            process(source, start, end, next)
            start = next
        }
        finish(source)
    }

    mutating func process(_ source: Span<Byte>, _ start: Int, _ end: Int, _ next: Int) {
        lineNumber += 1
        lineStart = start
        lineEnd = end
        lineNext = next
        isPlain = next == end || source[end] == .ascii.lf
        var line = Line(bytes: source.extracting(start..<end))
        line.findNextNonspace()
        if closes(line, source) { return }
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
}

extension CommonMark.Parser.Blocks {
    mutating func closes(_ line: borrowing Line, _ source: Span<Byte>) -> Bool {
        guard hasExtensions, let byte = line.byte(at: line.nextNonspace) else { return false }
        switch nodes[tip].kind {
        case .code, .html: return false
        default: break
        }
        var current: Int? = tip
        while let node = current {
            if case .extension(let block) = nodes[node].kind, nodes[node].isOpen, block.content.closing == byte {
                while tip != node {
                    tip = finalize(tip, source)
                }
                nodes[node].end = lineEnd
                tip = finalize(node, source)
                return true
            }
            current = nodes[node].parent
        }
        return false
    }

    mutating func continueOpenBlocks(_ line: inout Line, _ source: Span<Byte>, allMatched: inout Bool) -> Int? {
        allMatched = false
        var container = 0
        while let last = nodes[container].last, nodes[last].isOpen {
            let parent = container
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
                    nodes[container].end = lineEnd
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
                        nodes[container].end = lineEnd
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
                switch block.content {
                case .none:
                    matched = false

                case .lines:
                    break

                case .text:
                    matched = !line.isBlank

                case .blocks:
                    guard !line.isBlank else { break }
                    let indentation = block.indentation ?? line.indent
                    block.indentation = indentation
                    line.advance(by: min(line.indent, indentation), columns: true)
                    line.findNextNonspace()
                    nodes[container].kind = .extension(block)
                }
            }
            if !matched {
                return parent
            }
        }
        allMatched = true
        return container
    }
}

extension CommonMark.Parser.Blocks {
    mutating func openNewBlocks(_ line: inout Line, _ source: Span<Byte>, container: inout Int, allMatched: Bool) {
        var maybeLazy = nodes[tip].isParagraph
        while !nodes[container].acceptsLines || nodes[container].isInterruptible {
            line.findNextNonspace()
            let indented = line.isIndented
            let next = line.byte(at: line.nextNonspace)
            let isParagraph = nodes[container].isParagraph
            let start = lineStart + line.nextNonspace

            if let opened = openExtension(&line, source, container: container) {
                container = opened
                if case .extension(let block) = nodes[opened].kind, block.content.closing == nil {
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
                container = add(.quote, to: container, at: start, source)
            } else if !indented, let heading = Grammar.Heading().match(line.bytes, at: line.nextNonspace)?.output {
                line.advance(by: line.nextNonspace + heading.length - line.offset, columns: false)
                container = add(.heading(level: heading.level, isSetext: false), to: container, at: start, source)
            } else if !indented, let fence = Grammar.Fence().match(line.bytes, at: line.nextNonspace)?.output {
                let offset = line.nextNonspace - line.offset
                container = add(
                    .code(Node.Fence(character: fence.character, length: fence.length, offset: offset)),
                    to: container,
                    at: start,
                    source
                )
                line.advance(by: line.nextNonspace + fence.length - line.offset, columns: false)
            } else if !indented,
                let type = Grammar.HTML.Block(interruptsParagraph: isParagraph).match(line.bytes, at: line.nextNonspace)?.output
            {
                container = add(.html(type), to: container, at: lineStart + line.offset, source)
            } else if !indented, isParagraph, let level = Grammar.Setext().match(line.bytes, at: line.nextNonspace)?.output {
                if define(in: container, source) {
                    nodes[container].kind = .heading(level: level, isSetext: true)
                    nodes[container].end = lineEnd
                    line.advance(by: line.bytes.count - line.offset, columns: false)
                }
            } else if !indented, !(isParagraph && !allMatched), Grammar.Break().match(line.bytes, at: line.nextNonspace) != nil {
                container = add(.thematicBreak, to: container, at: start, source)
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
                    container = add(.list(marker), to: container, at: start, source)
                }
                container = add(.item(marker), to: container, at: start, source)
            } else if indented, !maybeLazy, !line.isBlank {
                line.advance(by: 4, columns: true)
                container = add(.code(nil), to: container, at: lineStart + line.offset, source)
            } else {
                break
            }

            if nodes[container].acceptsLines {
                break
            }
            maybeLazy = false
        }
    }

    mutating func openExtension(_ line: inout Line, _ source: Span<Byte>, container: Int) -> Int? {
        guard hasExtensions, !line.isIndented, !line.isBlank else { return nil }
        let node = nodes[container]
        let last = node.isParagraph ? lastLine(of: node.content, source) : 0..<0
        for index in parser.starts.indices {
            guard let place = place(at: container, start: index) else { return nil }
            let start = parser.starts[index]
            let opening =
                if node.content.isScratch {
                    start.opening(
                        self.line(line),
                        after: .init(scratch.span.extracting(last), start: isLocated ? origin.position(of: last.lowerBound) : nil),
                        in: place,
                        index: index
                    )
                } else {
                    start.opening(
                        self.line(line),
                        after: .init(source.extracting(last), start: isLocated ? last.lowerBound : nil),
                        in: place,
                        index: index
                    )
                }
            guard let opening else { continue }
            let first = lineStart + line.nextNonspace
            let end = opening.length.map { line.nextNonspace + min($0, line.content.count) } ?? line.bytes.count
            line.advance(by: end - line.offset, columns: false)
            line.findNextNonspace()
            if opening.paragraph == .taken, node.isParagraph {
                if last.lowerBound > node.content.start {
                    var before = Node(kind: .paragraph, startLine: node.startLine)
                    before.content = Node.Content(
                        start: node.content.start,
                        end: last.lowerBound,
                        isScratch: node.content.isScratch
                    )
                    before.isOpen = false
                    let inserted = insert(before, before: container)
                    if !define(in: inserted, source) {
                        remove(inserted, source)
                    }
                }
                nodes[container].content = Node.Content(
                    start: node.content.end,
                    end: node.content.end,
                    isScratch: node.content.isScratch
                )
                nodes[container].kind = .extension(opening.block)
                nodes[container].start = node.content.isScratch ? origin.position(of: last.lowerBound) : last.lowerBound
                nodes[container].end = lineStart + end
                return container
            }
            let opened = add(.extension(opening.block), to: container, at: first, source)
            nodes[opened].end = lineStart + end
            return opened
        }
        return nil
    }

    @_lifetime(copy line)
    func line(_ line: borrowing Line) -> CommonMark.Extension.Line {
        CommonMark.Extension.Line(line.content, start: isLocated ? lineStart + min(line.nextNonspace, line.bytes.count) : nil)
    }

    func place(at index: Int, start: Int) -> CommonMark.Extension.Place? {
        switch nodes[index].kind {
        case .document: .document
        case .quote: .quote
        case .list: .list
        case .item: .item(isEmpty: nodes[index].first == nil)
        case .extension(let block): block.index == start && block.content.closing != nil ? .own : .extension
        case .paragraph: nodes[index].parent.flatMap { place(at: $0, start: start) }
        case .heading, .thematicBreak, .code, .html: nil
        }
    }

    func lastLine(of content: Node.Content, _ source: Span<Byte>) -> Range<Int> {
        func byte(_ index: Int) -> Byte { content.isScratch ? scratch[index] : source[index] }
        var end = content.range.upperBound
        if end > content.start, byte(end - 1) == .ascii.lf { end -= 1 }
        var start = end
        while start > content.start, byte(start - 1) != .ascii.lf { start -= 1 }
        return start..<end
    }
}

extension CommonMark.Parser.Blocks {
    mutating func addText(_ line: inout Line, _ source: Span<Byte>, container: Int, lastMatched: Int) {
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
        case .code(let fence):
            add(line.position, to: container, source)
            if fence != nil || !line.isBlank {
                nodes[container].end = lineEnd
            }

        case .html(let type):
            add(line.position, to: container, source)
            nodes[container].end = lineEnd
            if CommonMark.Parser.HTML.blockEnds(type, line.bytes, from: line.nextNonspace) {
                container = finalize(container, source)
            }

        case .extension(var block) where block.content.acceptsLines:
            if !line.isBlank || (block.content == .lines && nodes[container].startLine != lineNumber) {
                block.read(self.line(line))
                nodes[container].kind = .extension(block)
                nodes[container].end = lineEnd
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
                container = add(.paragraph, to: container, at: lineStart + line.nextNonspace, source)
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
                    if isLocated {
                        origin.append(at: scratch.count, content.isScratch ? origin.position(of: index) : index)
                    }
                    scratch.append(content.isScratch ? scratch[index] : source[index])
                }
                content = Node.Content(start: start, end: scratch.count, isScratch: true)
            }
            for _ in 0..<spaces {
                scratch.append(.ascii.space)
            }
            if isLocated { origin.append(at: scratch.count, from) }
            for index in from..<lineEnd {
                scratch.append(source[index])
            }
            if isLocated { origin.append(at: scratch.count, max(lineEnd, lineNext - 1)) }
            scratch.append(.ascii.lf)
            content.end = scratch.count
        }
        nodes[index].content = content
    }

    mutating func add(_ kind: Node.Kind, to parent: Int, at start: Int, _ source: Span<Byte>) -> Int {
        var parent = parent
        while !nodes[parent].canContain(kind) {
            parent = finalize(parent, source)
        }
        var node = Node(kind: kind, startLine: lineNumber)
        node.start = start
        node.end = lineEnd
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

    mutating func remove(_ index: Int, _ source: Span<Byte>) {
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
        if isLocated, let parent = node.parent {
            nodes[parent].end = max(nodes[parent].end, end(of: node, source))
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
                remove(index, source)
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
    func origin(of content: Node.Content) -> Origin {
        content.isScratch ? Origin(shift: content.start, runs: origin.runs) : Origin(shift: content.start)
    }

    func end(of node: Node, _ source: Span<Byte>) -> Int {
        let content = node.content
        guard content.end > 0 else { return node.end }
        let last = content.isScratch ? scratch[content.end - 1] : source[content.end - 1]
        let end = content.end - (last == .ascii.lf ? 1 : 0)
        return content.isScratch ? origin.end(of: end) : end
    }

    func extent(of node: Node, _ source: Span<Byte>) -> CommonMark.Extent? {
        guard isLocated else { return nil }
        let start =
            switch node.kind {
            case .paragraph, .heading(_, isSetext: true): origin(of: node.content).position(of: 0)
            default: node.start
            }
        let end = node.isParagraph ? end(of: node, source) : node.end
        return CommonMark.Extent(Origin.range(start, max(start, end)))
    }
}

extension CommonMark.Parser.Blocks {
    func emit(_ source: Span<Byte>, into output: inout CommonMark.Parser.Output) {
        _ = emitChildren(of: 0, source, into: &output)
    }

    func emitChildren(of index: Int, _ source: Span<Byte>, into output: inout CommonMark.Parser.Output) -> Int? {
        var last: Int?
        var child = nodes[index].first
        while let current = child {
            last = output.count
            emit(current, source, into: &output)
            child = nodes[current].next
        }
        return last
    }

    func emit(_ index: Int, _ source: Span<Byte>, into output: inout CommonMark.Parser.Output) {
        let node = nodes[index]
        switch node.kind {
        case .document:
            break

        case .quote:
            emit(.quote(end: 0), of: index, source, into: &output)

        case .item:
            emit(.item(end: 0), of: index, source, into: &output)

        case .list(let marker):
            let kind: CommonMark.Block.List.Kind = marker.bullet == nil ? .ordered(start: marker.start) : .bullet
            emit(.list(kind: kind, isTight: node.isTight, end: 0), of: index, source, into: &output)

        case .paragraph:
            let opened = output.open(.paragraph(end: 0), extent(of: node, source))
            inlines(node.content, source, into: &output)
            output.close(opened)

        case .heading(let level, _):
            let opened = output.open(.heading(level: Cardinal(UInt(level)), end: 0), extent(of: node, source))
            inlines(node.content, source, into: &output)
            output.close(opened)

        case .thematicBreak:
            output.append(.thematicBreak, extent(of: node, source))

        case .code(let fence):
            let text =
                if node.content.isScratch {
                    Self.code(scratch.span.extracting(node.content.range), fenced: fence != nil)
                } else {
                    Self.code(source.extracting(node.content.range), fenced: fence != nil)
                }
            output.append(.code(info: node.info, text: text), extent(of: node, source))

        case .html:
            let text =
                if node.content.isScratch {
                    Self.html(scratch.span.extracting(node.content.range))
                } else {
                    Self.html(source.extracting(node.content.range))
                }
            output.append(.html(text), extent(of: node, source))

        case .extension(let block):
            finish(block, of: index, source, into: &output)
        }
    }

    func emit(_ node: CommonMark.Node, of index: Int, _ source: Span<Byte>, into output: inout CommonMark.Parser.Output) {
        let opened = output.open(node, extent(of: nodes[index], source))
        if let last = emitChildren(of: index, source, into: &output) {
            output.extend(opened, over: last)
        }
        output.close(opened)
    }

    func finish(
        _ block: some CommonMark.Parser.Block,
        of index: Int,
        _ source: Span<Byte>,
        into output: inout CommonMark.Parser.Output
    ) {
        let mark = output.count
        var extent = extent(of: nodes[index], source)
        let last = emitChildren(of: index, source, into: &output)
        let children = output.array(from: mark)
        var blocks = CommonMark.Located(CommonMark.Document.blocks(children, mark..<output.count, base: mark))
        if let own = extent {
            blocks.extents = CommonMark.Document.extents(children, Array(output.extents[mark...]), mark..<output.count, base: mark)
            if let last {
                extent?.range = CommonMark.Parser.Output.range(own.range, over: output.extents[last].range)
            }
        }
        output.truncate(to: mark)
        let parser = parser
        let references = references
        let finished = block.finish(blocks) { passage in
            Self.inlines(of: passage, parser: parser, references: references)
        }
        extent?.children = finished.extents
        output.append(block: finished.value, extent)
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
        let origin = isLocated ? origin(of: content) : nil
        if content.isScratch {
            Self.inlines(scratch.span.extracting(content.range), parser, references, origin, into: &output)
        } else {
            Self.inlines(source.extracting(content.range), parser, references, origin, into: &output)
        }
    }

    static func inlines(
        _ bytes: Span<Byte>,
        _ parser: CommonMark.Parser,
        _ references: CommonMark.Parser.References,
        _ origin: Origin?,
        into output: inout CommonMark.Parser.Output
    ) {
        var inlines = CommonMark.Parser.Inlines(bytes, parser: parser, references: references, origin: origin)
        inlines.parse()
        inlines.emit(into: &output)
    }

    static func inlines(
        of passage: CommonMark.Extension.Passage,
        parser: CommonMark.Parser,
        references: CommonMark.Parser.References
    ) -> CommonMark.Located<[CommonMark.Inline]> {
        var output = CommonMark.Parser.Output()
        inlines(passage.bytes.span, parser, references, passage.origin, into: &output)
        return output.inlines()
    }
}
