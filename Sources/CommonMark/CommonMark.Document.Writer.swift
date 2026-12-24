import Cardinal

extension CommonMark.Document {
    public var markdown: String {
        var writer = Writer(nodes: nodes)
        writer.blocks(0..<nodes.count, isTight: false)
        return writer.result
    }
}

extension CommonMark.Document {
    public struct Writer {
        let nodes: [CommonMark.Node]
        var result = ""
        var lines = 0
        var first = ""
        var rest = ""
        var kept = 0
        var isFresh = false
        var isSingleLine = false

        init(nodes: [CommonMark.Node]) { self.nodes = nodes }
    }
}

extension CommonMark.Document.Writer {
    mutating func begin() {
        if lines > 0 { result.append("\n") }
        lines += 1
        isFresh = true
    }

    mutating func end() {
        if isFresh {
            var length = first.utf8.count
            for byte in first.utf8.reversed() {
                guard length > kept, byte == UInt8(ascii: " ") else { break }
                length -= 1
            }
            result.append(contentsOf: first.prefix(length))
            isFresh = false
        }
        first = rest
        kept = 0
    }

    mutating func blank() {
        begin()
        end()
    }

    mutating func put(_ character: Character) {
        if character == "\n" {
            guard isSingleLine else {
                end()
                begin()
                return
            }
            put(" ")
            return
        }
        if isFresh {
            result.append(first)
            isFresh = false
        }
        result.append(character)
    }

    mutating func put(_ text: String) {
        guard !text.isEmpty else { return }
        if text.utf8.contains(UInt8(ascii: "\n")) {
            for character in text { put(character) }
            return
        }
        if isFresh {
            result.append(first)
            isFresh = false
        }
        result.append(text)
    }

    mutating func put(_ character: Character, count: Int) {
        for _ in 0..<count { put(character) }
    }

    mutating func put(lines text: String) {
        guard !text.isEmpty else { return }
        begin()
        if text.last == "\n" {
            for character in text.dropLast() { put(character) }
        } else {
            put(text)
        }
        end()
    }
}

extension CommonMark.Document.Writer {
    mutating func blocks(_ range: Range<Int>, isTight: Bool) {
        let start = lines
        var previous: CommonMark.Block.List.Kind?
        var flip = false
        var index = range.lowerBound
        while index < range.upperBound {
            let end = nodes[index].end(at: index, within: range.upperBound)
            defer { index = end }
            guard nodes[index].isWritten else { continue }
            if lines > start, !isTight { blank() }
            if case .list(let kind, let isTight, _) = nodes[index] {
                flip = previous.map { Self.sameFamily($0, kind) && !flip } ?? false
                previous = kind
                list(kind, isTight: isTight, (index + 1)..<end, alternate: flip)
            } else {
                previous = nil
                flip = false
                block(index, end)
            }
        }
    }

    static func sameFamily(_ a: CommonMark.Block.List.Kind, _ b: CommonMark.Block.List.Kind) -> Bool {
        switch (a, b) {
        case (.bullet, .bullet), (.ordered, .ordered): true
        default: false
        }
    }

    mutating func block(_ index: Int, _ end: Int) {
        let inner = (index + 1)..<end
        switch nodes[index] {
        case .paragraph:
            begin()
            inlines(inner, atStart: true)
            self.end()

        case .heading(let heading, _):
            var level = 1
            for candidate in 2...6 where Cardinal(UInt(candidate)) <= heading {
                level = candidate
            }
            begin()
            put("#", count: level)
            put(" ")
            isSingleLine = true
            inlines(inner, atStart: false)
            isSingleLine = false
            self.end()

        case .thematicBreak:
            begin()
            put("***")
            self.end()

        case .code(let info, let text):
            code(info: info, text)

        case .html(let html):
            put(lines: html)

        case .quote:
            quote(inner)

        default:
            break
        }
    }

    mutating func code(info: String?, _ text: String) {
        let fence = max(3, Self.longestRun(in: text) + 1)
        begin()
        put("`", count: fence)
        put(info ?? "")
        end()
        put(lines: text)
        begin()
        put("`", count: fence)
        end()
    }

    public static func longestRun(in text: String) -> Int {
        var longest = 0
        var run = 0
        for character in text {
            run = character == "`" ? run + 1 : 0
            longest = max(longest, run)
        }
        return longest
    }

    mutating func quote(_ range: Range<Int>) {
        let start = lines
        first.append("> ")
        rest.append("> ")
        blocks(range, isTight: false)
        if lines == start { blank() }
        rest.removeLast(2)
        first = rest
    }

    mutating func list(_ kind: CommonMark.Block.List.Kind, isTight: Bool, _ range: Range<Int>, alternate: Bool) {
        let start = lines
        var number = 0
        if case .ordered(let start) = kind { number = start }
        var index = range.lowerBound
        while index < range.upperBound {
            let end = nodes[index].end(at: index, within: range.upperBound)
            if lines > start, !isTight { blank() }
            let marker: String
            switch kind {
            case .bullet: marker = alternate ? "*" : "-"
            case .ordered: marker = "\(number)" + (alternate ? ")" : ".")
            }
            if case .item = nodes[index] {
                item(marker, (index + 1)..<end, isTight: isTight)
            } else {
                item(marker, index..<end, isTight: isTight)
            }
            number += 1
            index = end
        }
    }

    mutating func item(_ marker: String, _ range: Range<Int>, isTight: Bool) {
        let start = lines
        let width = marker.utf8.count + 1
        first.append(marker)
        let bare = first.utf8.count
        first.append(" ")
        kept = first.utf8.count
        for _ in 0..<width { rest.append(" ") }
        blocks(range, isTight: isTight)
        if lines == start {
            first.removeLast(first.utf8.count - bare)
            kept = bare
            blank()
        }
        rest.removeLast(width)
        first = rest
    }
}

extension CommonMark.Document.Writer {
    mutating func inlines(_ range: Range<Int>, atStart: Bool, alternate: Bool = false) {
        var isFirst = atStart
        var index = range.lowerBound
        while index < range.upperBound {
            let end = nodes[index].end(at: index, within: range.upperBound)
            inline(index, end, atStart: isFirst, alternate: alternate)
            isFirst = false
            index = end
        }
    }

    mutating func inline(_ index: Int, _ end: Int, atStart: Bool, alternate: Bool) {
        let inner = (index + 1)..<end
        switch nodes[index] {
        case .text(let text):
            escaped(text, atStart: atStart)

        case .span(let code):
            span(code)

        case .emphasis:
            let mark = alternate ? "_" : "*"
            put(mark)
            inlines(inner, atStart: false, alternate: !alternate)
            put(mark)

        case .strong:
            let mark = alternate ? "__" : "**"
            put(mark)
            inlines(inner, atStart: false, alternate: !alternate)
            put(mark)

        case .link(let destination, let title, _):
            put("[")
            inlines(inner, atStart: false)
            put("]")
            target(destination, title)

        case .image(let source, let title, _):
            put("![")
            inlines(inner, atStart: false)
            put("]")
            target(source, title)

        case .raw(let html):
            put(html)

        case .softBreak:
            put("\n" as Character)

        case .lineBreak:
            put("\\")
            put("\n" as Character)

        default:
            break
        }
    }

    mutating func escaped(_ text: String, atStart: Bool) {
        var digits = atStart
        var start = atStart
        for character in text {
            switch character {
            case "\\", "`", "*", "_", "[", "]", "<", ">", "&", "!", "#", "(", ")", "~", "|":
                put("\\")
                digits = false

            case "-", "+", "=":
                if start { put("\\") }
                digits = false

            case ".":
                if digits, !start { put("\\") }
                digits = false

            default:
                if !character.isNumber { digits = false }
            }
            put(character)
            start = false
        }
    }

    mutating func span(_ code: String) {
        let ticks = Self.longestRun(in: code) + 1
        let pad = code.hasPrefix("`") || code.hasSuffix("`") || (code.hasPrefix(" ") && code.hasSuffix(" "))
        put("`", count: ticks)
        if pad { put(" ") }
        put(code)
        if pad { put(" ") }
        put("`", count: ticks)
    }

    mutating func target(_ destination: String, _ title: String?) {
        let plain =
            !destination.isEmpty
            && !destination.contains { $0.isWhitespace || $0.isNewline || $0 == "<" || $0 == ">" }
        put("(")
        if !plain { put("<") }
        for character in destination {
            switch character {
            case "\\", "&", "<", ">": put("\\")
            case "(", ")": if plain { put("\\") }
            default: break
            }
            put(character)
        }
        if !plain { put(">") }
        if let title {
            put(" \"")
            for character in title {
                if character == "\"" || character == "\\" || character == "&" { put("\\") }
                put(character)
            }
            put("\"")
        }
        put(")")
    }
}
