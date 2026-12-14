extension CommonMark.Parser {
    enum HTML {}
}

extension CommonMark.Parser.HTML {
    typealias Scan = CommonMark.Parser.Scan

    static let raw: [[UInt8]] = ["script", "pre", "style", "textarea"].map { Array($0.utf8) }

    static let blocks: Set<[UInt8]> = Set(
        [
            "address", "article", "aside", "base", "basefont", "blockquote", "body", "caption", "center",
            "col", "colgroup", "dd", "details", "dialog", "dir", "div", "dl", "dt", "fieldset", "figcaption",
            "figure", "footer", "form", "frame", "frameset", "h1", "h2", "h3", "h4", "h5", "h6", "head",
            "header", "hr", "html", "iframe", "legend", "li", "link", "main", "menu", "menuitem", "nav",
            "noframes", "ol", "optgroup", "option", "p", "param", "search", "section", "summary", "table",
            "tbody", "td", "tfoot", "th", "thead", "title", "tr", "track", "ul",
        ].map { Array($0.utf8) }
    )

    static func starts(_ bytes: [UInt8], at index: Int, with prefix: String, ignoringCase: Bool = false) -> Bool {
        var position = index
        for expected in prefix.utf8 {
            guard let byte = Scan.byte(bytes, position) else { return false }
            let matches = ignoringCase ? Scan.lowercased(byte) == Scan.lowercased(expected) : byte == expected
            guard matches else { return false }
            position += 1
        }
        return true
    }

    static func tagName(_ bytes: [UInt8], at start: Int) -> (name: [UInt8], end: Int)? {
        guard Scan.isLetter(Scan.byte(bytes, start)) else { return nil }
        var index = start + 1
        while let byte = Scan.byte(bytes, index), Scan.isAlphanumeric(byte) || byte == UInt8(ascii: "-") {
            index += 1
        }
        return (bytes[start..<index].map(Scan.lowercased), index)
    }

    static func blockStart(_ bytes: [UInt8], at start: Int, interruptsParagraph: Bool) -> Int? {
        guard Scan.byte(bytes, start) == UInt8(ascii: "<") else { return nil }
        if let name = tagName(bytes, at: start + 1), raw.contains(name.name) {
            let next = Scan.byte(bytes, name.end)
            if next == nil || next == UInt8(ascii: ">") || Scan.isWhitespace(next ?? 0) {
                return 1
            }
        }
        if starts(bytes, at: start, with: "<!--") { return 2 }
        if starts(bytes, at: start, with: "<?") { return 3 }
        if starts(bytes, at: start, with: "<!"), Scan.isLetter(Scan.byte(bytes, start + 2)) { return 4 }
        if starts(bytes, at: start, with: "<![CDATA[") { return 5 }
        let nameStart = Scan.byte(bytes, start + 1) == UInt8(ascii: "/") ? start + 2 : start + 1
        if let name = tagName(bytes, at: nameStart), blocks.contains(name.name) {
            let next = Scan.byte(bytes, name.end)
            if next == nil || next == UInt8(ascii: ">") || Scan.isWhitespace(next ?? 0)
                || (next == UInt8(ascii: "/") && Scan.byte(bytes, name.end + 1) == UInt8(ascii: ">"))
            {
                return 6
            }
        }
        if !interruptsParagraph {
            var end: Int?
            if Scan.byte(bytes, start + 1) == UInt8(ascii: "/") {
                end = closingTag(bytes, at: start)
            } else if let name = tagName(bytes, at: start + 1), !raw.contains(name.name) {
                end = openTag(bytes, at: start)
            }
            if var index = end {
                while Scan.isSpaceOrTab(Scan.byte(bytes, index)) { index += 1 }
                if Scan.isLineEnd(Scan.byte(bytes, index)) { return 7 }
            }
        }
        return nil
    }

    static func blockEnds(_ type: Int, _ bytes: [UInt8], from start: Int) -> Bool {
        switch type {
        case 1:
            return ["</script>", "</pre>", "</style>", "</textarea>"].contains { contains(bytes, from: start, $0, ignoringCase: true) }

        case 2: return contains(bytes, from: start, "-->")
        case 3: return contains(bytes, from: start, "?>")
        case 4: return contains(bytes, from: start, ">")
        case 5: return contains(bytes, from: start, "]]>")
        default: return false
        }
    }

    static func contains(_ bytes: [UInt8], from start: Int, _ needle: String, ignoringCase: Bool = false) -> Bool {
        var index = start
        while index < bytes.count {
            if starts(bytes, at: index, with: needle, ignoringCase: ignoringCase) { return true }
            index += 1
        }
        return false
    }
}

extension CommonMark.Parser.HTML {
    static func inline(_ bytes: [UInt8], at start: Int) -> Int? {
        guard Scan.byte(bytes, start) == UInt8(ascii: "<") else { return nil }
        switch Scan.byte(bytes, start + 1) {
        case UInt8(ascii: "/"):
            return closingTag(bytes, at: start)

        case UInt8(ascii: "?"):
            return until(bytes, from: start + 2, "?>")

        case UInt8(ascii: "!"):
            if starts(bytes, at: start, with: "<!--") {
                if starts(bytes, at: start + 4, with: ">") { return start + 5 }
                if starts(bytes, at: start + 4, with: "->") { return start + 6 }
                return until(bytes, from: start + 4, "-->")
            }
            if starts(bytes, at: start, with: "<![CDATA[") {
                return until(bytes, from: start + 9, "]]>")
            }
            if Scan.isLetter(Scan.byte(bytes, start + 2)) {
                return until(bytes, from: start + 3, ">")
            }
            return nil

        default:
            return openTag(bytes, at: start)
        }
    }

    static func until(_ bytes: [UInt8], from start: Int, _ terminator: String) -> Int? {
        var index = start
        while index < bytes.count {
            if starts(bytes, at: index, with: terminator) { return index + terminator.utf8.count }
            index += 1
        }
        return nil
    }

    static func whitespace(_ bytes: [UInt8], from start: Int) -> Int {
        var index = start
        var lineEnds = 0
        while let byte = Scan.byte(bytes, index) {
            if byte == 0x0A {
                lineEnds += 1
                if lineEnds > 1 { break }
            } else if !Scan.isSpaceOrTab(byte) {
                break
            }
            index += 1
        }
        return index
    }

    static func openTag(_ bytes: [UInt8], at start: Int) -> Int? {
        guard Scan.byte(bytes, start) == UInt8(ascii: "<"), var index = tagName(bytes, at: start + 1)?.end else { return nil }
        while true {
            let afterSpace = whitespace(bytes, from: index)
            guard afterSpace > index, let name = attributeName(bytes, at: afterSpace) else { break }
            index = name
            let beforeEquals = whitespace(bytes, from: index)
            if Scan.byte(bytes, beforeEquals) == UInt8(ascii: "=") {
                let valueStart = whitespace(bytes, from: beforeEquals + 1)
                guard let valueEnd = attributeValue(bytes, at: valueStart) else { return nil }
                index = valueEnd
            }
        }
        index = whitespace(bytes, from: index)
        if Scan.byte(bytes, index) == UInt8(ascii: "/") { index += 1 }
        guard Scan.byte(bytes, index) == UInt8(ascii: ">") else { return nil }
        return index + 1
    }

    static func closingTag(_ bytes: [UInt8], at start: Int) -> Int? {
        guard starts(bytes, at: start, with: "</"), let name = tagName(bytes, at: start + 2) else { return nil }
        let index = whitespace(bytes, from: name.end)
        guard Scan.byte(bytes, index) == UInt8(ascii: ">") else { return nil }
        return index + 1
    }

    static func attributeName(_ bytes: [UInt8], at start: Int) -> Int? {
        guard let first = Scan.byte(bytes, start),
            Scan.isLetter(first) || first == UInt8(ascii: "_") || first == UInt8(ascii: ":")
        else { return nil }
        var index = start + 1
        while let byte = Scan.byte(bytes, index),
            Scan.isAlphanumeric(byte) || byte == UInt8(ascii: "_") || byte == UInt8(ascii: ".")
                || byte == UInt8(ascii: ":") || byte == UInt8(ascii: "-")
        {
            index += 1
        }
        return index
    }

    static func attributeValue(_ bytes: [UInt8], at start: Int) -> Int? {
        guard let first = Scan.byte(bytes, start) else { return nil }
        if first == UInt8(ascii: "'") || first == UInt8(ascii: "\"") {
            var index = start + 1
            while let byte = Scan.byte(bytes, index) {
                if byte == first { return index + 1 }
                index += 1
            }
            return nil
        }
        var index = start
        while let byte = Scan.byte(bytes, index), byte > 0x20,
            byte != UInt8(ascii: "\""), byte != UInt8(ascii: "'"), byte != UInt8(ascii: "="),
            byte != UInt8(ascii: "<"), byte != UInt8(ascii: ">"), byte != UInt8(ascii: "`")
        {
            index += 1
        }
        return index > start ? index : nil
    }
}
