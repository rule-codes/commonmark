public import CommonMark
import WHATWG_HTML
import WHATWG_HTML_Tokenizer

extension CommonMark.HTML {
    public static func normalized(_ html: String) -> String {
        var normalization = Normalization()
        var tokenizer = WHATWG.HTML.Tokenizer(html)
        var text = ""
        while let token = tokenizer.next() {
            if case .text(let data) = token {
                text += data
                continue
            }
            if !text.isEmpty {
                normalization.data(text)
                text = ""
            }
            normalization.token(token)
        }
        if !text.isEmpty {
            normalization.data(text)
        }
        return normalization.output.trimmed
    }
}

extension CommonMark.HTML {
    struct Normalization {
        var output = ""
        var last: Last = .none
        var tag = ""
        var isPreformatted = false
    }
}

extension CommonMark.HTML.Normalization {
    static let blocks: Set<String> = [
        "article", "header", "aside", "hgroup", "blockquote", "hr", "iframe", "body", "li", "map", "button",
        "object", "canvas", "ol", "caption", "output", "col", "p", "colgroup", "pre", "dd", "progress", "div",
        "section", "dl", "table", "td", "dt", "tbody", "embed", "textarea", "fieldset", "tfoot", "figcaption",
        "th", "figure", "thead", "footer", "tr", "form", "ul", "h1", "h2", "h3", "h4", "h5", "h6", "video",
        "script", "style",
    ]
}

extension CommonMark.HTML.Normalization {
    mutating func data(_ text: String) {
        var data = text
        let afterTag = last == .start || last == .end
        let afterBlock = afterTag && Self.blocks.contains(tag)
        if afterTag, tag == "br" {
            data = String(data.drop { $0 == "\n" })
        }
        if !isPreformatted {
            data = Self.collapsed(data)
        }
        if afterBlock, !isPreformatted {
            data = last == .start ? String(data.drop { $0 == " " }) : data.trimmed
        }
        output += CommonMark.HTML.escape(data)
        last = .data
    }

    mutating func token(_ token: WHATWG.HTML.Token) {
        switch token {
        case .start(let start):
            if start.name == "pre" { isPreformatted = true }
            if Self.blocks.contains(start.name) { output = output.trailingTrimmed }
            output += "<" + start.name
            let attributes = start.attributes.sorted { ($0.name, $0.value) < ($1.name, $1.value) }
            for attribute in attributes {
                output += " " + attribute.name + "=\"" + CommonMark.HTML.escape(attribute.value) + "\""
            }
            output += ">"
            tag = start.name
            last = start.selfClosing ? .end : .start

        case .end(let end):
            if end.name == "pre" {
                isPreformatted = false
            } else if Self.blocks.contains(end.name) {
                output = output.trailingTrimmed
            }
            output += "</" + end.name + ">"
            tag = end.name
            last = .end

        case .comment(let comment):
            output += "<!--" + comment + "-->"
            last = .comment

        case .doctype(let doctype):
            output += "<!" + (doctype.name ?? "") + ">"

        case .instruction(let instruction):
            output += "<?" + instruction.target + instruction.data + ">"

        case .text(let text):
            data(text)
        }
    }

    static func collapsed(_ text: String) -> String {
        var result = ""
        var isSpace = false
        for character in text {
            if character == " " || character == "\t" || character == "\n" || character == "\r" || character == "\u{0C}" {
                if !isSpace { result.append(" ") }
                isSpace = true
            } else {
                result.append(character)
                isSpace = false
            }
        }
        return result
    }
}

extension String {
    var trimmed: String {
        String(drop { $0.isWhitespace }.trailingTrimmed)
    }
}

extension StringProtocol {
    var trailingTrimmed: String {
        var end = endIndex
        while end > startIndex, self[index(before: end)].isWhitespace {
            end = index(before: end)
        }
        return String(self[..<end])
    }
}
