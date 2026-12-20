import ASCII
import CommonMark
import WHATWG_HTML
import WHATWG_HTML_Tokenizer

extension CommonMark.HTML {
    static func serialized(_ nodes: [Node]) -> String {
        var output = ""
        for node in Fragment(nodes) {
            write(node, within: .block, into: &output)
        }
        return output
    }
}

extension CommonMark.HTML {
    static func normalized(_ html: String) -> String {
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

    static func newline(_ output: inout String) {
        if !output.isEmpty, output.last != "\n" {
            output += "\n"
        }
    }

    static func write(_ node: Fragment.Item, within level: Level, into output: inout String) {
        switch node {
        case .element(let element, let children):
            write(element, children: children, into: &output)

        case .text(let text):
            output += escape(text)

        case .raw(let html):
            if case .block = level {
                newline(&output)
                output += html
                newline(&output)
            } else {
                output += html
            }

        case .block, .inline:
            break
        }
    }

    static func write(_ element: Element, children: Fragment, into output: inout String) {
        let name = element.tag
        let attributes = element.attributes
        var open = "<" + name
        for (key, value) in attributes {
            guard let value else { continue }
            open += " " + key + "=\"" + (key == "href" || key == "src" ? escape(href: value) : escape(value)) + "\""
        }
        switch element {
        case .thematicBreak:
            newline(&output)
            output += open + " />\n"

        case .lineBreak, .image:
            output += open + " />"

        case .paragraph, .heading, .preformattedText:
            newline(&output)
            output += open + ">"
            for child in children {
                write(child, within: .inline, into: &output)
            }
            output += "</" + name + ">\n"

        case .blockQuote, .unorderedList, .orderedList:
            newline(&output)
            output += open + ">\n"
            for child in children {
                write(child, within: .block, into: &output)
            }
            newline(&output)
            output += "</" + name + ">\n"

        case .listItem:
            newline(&output)
            output += open + ">"
            for child in children {
                write(child, within: .block, into: &output)
            }
            output += "</" + name + ">\n"

        case .code, .emphasis, .strongImportance, .anchor:
            output += open + ">"
            for child in children {
                write(child, within: .inline, into: &output)
            }
            output += "</" + name + ">"
        }
    }
}

extension CommonMark.HTML {
    static func escape(_ text: String) -> String {
        var result = ""
        for character in text {
            switch character {
            case "&": result += "&amp;"
            case "<": result += "&lt;"
            case ">": result += "&gt;"
            case "\"": result += "&quot;"
            default: result.append(character)
            }
        }
        return result
    }

    static func escape(href: String) -> String {
        let safe = Set([Byte](utf8: "-_.+!*(),%#@?=;:/$~"))
        var result: [Byte] = []
        for byte in [Byte](utf8: href) {
            if isAlphanumeric(byte) || safe.contains(byte) {
                result.append(byte)
            } else if byte == .ascii.ampersand {
                result.append(contentsOf: [Byte](utf8: "&amp;"))
            } else if byte == .ascii.apostrophe {
                result.append(contentsOf: [Byte](utf8: "&#x27;"))
            } else {
                result.append(.ascii.percentSign)
                for nibble in [byte.bitPattern >> 4, byte.bitPattern & 0x0F] {
                    if let digit = ASCII.Hexadecimal.code(nibble) { result.append(digit.byte) }
                }
            }
        }
        return String(decoding: result, as: UTF8.self)
    }

    static func isAlphanumeric(_ byte: Byte) -> Bool {
        do throws(ASCII.Code.Error) {
            return try ASCII.Code(byte).isAlphanumeric
        } catch {
            return false
        }
    }
}
