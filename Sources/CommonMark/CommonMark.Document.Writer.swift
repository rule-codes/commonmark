import Cardinal

extension CommonMark.Document {
    public var markdown: String {
        var writer = Writer()
        return writer.lines(blocks).joined(separator: "\n")
    }
}

extension CommonMark.Document {
    struct Writer {
        var markers: [Bool] = []
    }
}

extension CommonMark.Document.Writer {
    mutating func lines(_ blocks: [CommonMark.Block], separator: [String] = [""]) -> [String] {
        var result: [String] = []
        var previous: CommonMark.Block.List.Kind?
        var flip = false
        for block in blocks {
            if case .extension = block { continue }
            var next: [String]
            if case .list(let list) = block {
                flip = previous.map { Self.sameFamily($0, list.kind) && !flip } ?? false
                previous = list.kind
                next = self.list(list, alternate: flip)
            } else {
                previous = nil
                flip = false
                next = self.block(block)
            }
            if !result.isEmpty { result += separator }
            result += next
        }
        return result
    }

    static func sameFamily(_ a: CommonMark.Block.List.Kind, _ b: CommonMark.Block.List.Kind) -> Bool {
        switch (a, b) {
        case (.bullet, .bullet), (.ordered, .ordered): true
        default: false
        }
    }

    mutating func block(_ block: CommonMark.Block) -> [String] {
        switch block {
        case .paragraph(let content):
            return Self.split(Self.inlines(content, atStart: true))

        case .heading(let heading):
            var level = 1
            for candidate in 2...6 where Cardinal(UInt(candidate)) <= heading.level {
                level = candidate
            }
            let text = Self.inlines(heading.content, atStart: false).replacing("\n", with: " ")
            return [String(repeating: "#", count: level) + " " + text]

        case .thematicBreak:
            return ["***"]

        case .code(let code):
            var fence = 3
            for line in code.text.split(separator: "\n", omittingEmptySubsequences: false) {
                var run = 0
                for character in line {
                    run = character == "`" ? run + 1 : 0
                    fence = max(fence, run + 1)
                }
            }
            let ticks = String(repeating: "`", count: fence)
            var body = code.text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
            if body.last?.isEmpty == true { body.removeLast() }
            return [ticks + (code.info ?? "")] + body + [ticks]

        case .html(let html):
            var lines = html.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
            if lines.last?.isEmpty == true { lines.removeLast() }
            return lines

        case .quote(let blocks):
            let inner = lines(blocks)
            return inner.isEmpty ? [">"] : inner.map { $0.isEmpty ? ">" : "> " + $0 }

        case .list(let list):
            return self.list(list, alternate: false)

        case .extension:
            return []
        }
    }

    mutating func list(_ list: CommonMark.Block.List, alternate: Bool) -> [String] {
        var result: [String] = []
        var number = 0
        if case .ordered(let start) = list.kind { number = start }
        for (offset, item) in list.items.enumerated() {
            let marker: String
            switch list.kind {
            case .bullet: marker = alternate ? "*" : "-"
            case .ordered: marker = "\(number + offset)" + (alternate ? ")" : ".")
            }
            let inner = lines(item.blocks, separator: list.isTight ? [] : [""])
            let indent = String(repeating: " ", count: marker.count + 1)
            if offset > 0, !list.isTight { result.append("") }
            if inner.isEmpty {
                result.append(marker)
                continue
            }
            for (index, line) in inner.enumerated() {
                if index == 0 {
                    result.append(marker + " " + line)
                } else {
                    result.append(line.isEmpty ? "" : indent + line)
                }
            }
        }
        return result
    }

    static func split(_ text: String) -> [String] {
        text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
    }
}

extension CommonMark.Document.Writer {
    static func inlines(_ content: [CommonMark.Inline], atStart: Bool, alternate: Bool = false) -> String {
        var result = ""
        for (index, inline) in content.enumerated() {
            let first = atStart && index == 0
            switch inline {
            case .text(let text):
                result += escaped(text, atStart: first)

            case .code(let code):
                result += span(code)

            case .emphasis(let inner):
                let mark = alternate ? "_" : "*"
                result += mark + Self.inlines(inner, atStart: false, alternate: !alternate) + mark

            case .strong(let inner):
                let mark = alternate ? "__" : "**"
                result += mark + Self.inlines(inner, atStart: false, alternate: !alternate) + mark

            case .link(let link):
                result += "[" + Self.inlines(link.content, atStart: false) + "]" + target(link.destination, link.title)

            case .image(let image):
                result += "![" + Self.inlines(image.description, atStart: false) + "]" + target(image.source, image.title)

            case .html(let html):
                result += html

            case .softBreak:
                result += "\n"

            case .lineBreak:
                result += "\\\n"

            case .extension:
                break
            }
        }
        return result
    }

    static func escaped(_ text: String, atStart: Bool) -> String {
        var result = ""
        var digits = atStart
        var start = atStart
        for character in text {
            switch character {
            case "\\", "`", "*", "_", "[", "]", "<", ">", "&", "!", "#", "(", ")", "~", "|":
                result.append("\\")
                result.append(character)
                digits = false

            case "-", "+", "=":
                if start { result.append("\\") }
                result.append(character)
                digits = false

            case ".":
                if digits, result.last?.isNumber == true { result.append("\\") }
                result.append(character)
                digits = false

            default:
                result.append(character)
                if !character.isNumber { digits = false }
            }
            start = false
        }
        return result
    }

    static func span(_ code: String) -> String {
        var longest = 0
        var run = 0
        for character in code {
            run = character == "`" ? run + 1 : 0
            longest = max(longest, run)
        }
        let ticks = String(repeating: "`", count: longest == 0 ? 1 : longest + 1)
        let pad = code.hasPrefix("`") || code.hasSuffix("`") || (code.hasPrefix(" ") && code.hasSuffix(" "))
        return ticks + (pad ? " " + code + " " : code) + ticks
    }

    static func target(_ destination: String, _ title: String?) -> String {
        var result = "("
        var plain = !destination.isEmpty
        for character in destination where character.isWhitespace || character.isNewline || character == "<" || character == ">" {
            plain = false
        }
        var escapedDestination = ""
        for character in destination {
            switch character {
            case "\\", "&": escapedDestination += "\\" + String(character)
            case "(", ")": escapedDestination += plain ? "\\" + String(character) : String(character)
            case "<", ">": escapedDestination += "\\" + String(character)
            default: escapedDestination.append(character)
            }
        }
        result += plain ? escapedDestination : "<" + escapedDestination + ">"
        if let title {
            var escapedTitle = ""
            for character in title {
                if character == "\"" || character == "\\" || character == "&" { escapedTitle += "\\" }
                escapedTitle.append(character)
            }
            result += " \"" + escapedTitle + "\""
        }
        return result + ")"
    }
}
