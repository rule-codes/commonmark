import ASCII
public import CommonMark
import WHATWG_HTML

extension CommonMark.HTML {
    public static func serialized(_ nodes: [Node]) -> String {
        var output = ""
        for node in nodes {
            write(node, within: .block, into: &output)
        }
        return output
    }
}

extension CommonMark.HTML {
    enum Level {
        case block
        case inline
    }

    static func newline(_ output: inout String) {
        if !output.isEmpty, output.last != "\n" {
            output += "\n"
        }
    }

    static func write(_ node: Node, within level: Level, into output: inout String) {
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

    static func write(_ element: Element, children: [Node], into output: inout String) {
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

extension CommonMark.HTML.Element {
    var tag: String {
        switch self {
        case .paragraph: WHATWG.HTML.Paragraph.Element.tag
        case .heading(.h1): WHATWG.HTML.H1.Element.tag
        case .heading(.h2): WHATWG.HTML.H2.Element.tag
        case .heading(.h3): WHATWG.HTML.H3.Element.tag
        case .heading(.h4): WHATWG.HTML.H4.Element.tag
        case .heading(.h5): WHATWG.HTML.H5.Element.tag
        case .heading(.h6): WHATWG.HTML.H6.Element.tag
        case .thematicBreak: WHATWG.HTML.ThematicBreak.Element.tag
        case .preformattedText: WHATWG.HTML.PreformattedText.Element.tag
        case .code: WHATWG.HTML.Code.Element.tag
        case .blockQuote: WHATWG.HTML.BlockQuote.Element.tag
        case .unorderedList: WHATWG.HTML.UnorderedList.Element.tag
        case .orderedList: WHATWG.HTML.OrderedList.Element.tag
        case .listItem: WHATWG.HTML.ListItem.Element.tag
        case .emphasis: WHATWG.HTML.Emphasis.Element.tag
        case .strongImportance: WHATWG.HTML.StrongImportance.Element.tag
        case .anchor: WHATWG.HTML.Anchor.Element.tag
        case .image: WHATWG.HTML.Image.Element.tag
        case .lineBreak: WHATWG.HTML.BR.Element.tag
        }
    }

    var attributes: [(String, String?)] {
        switch self {
        case .code(_, let `class`?):
            return [(WHATWG.HTML.Class.Attribute.attribute, `class`.serialized)]

        case .orderedList(let list):
            guard let start = list.start else { return [] }
            return [(WHATWG.HTML.Start.Attribute.attribute, start.serialized)]

        case .anchor(let anchor, let title):
            var result: [(String, String?)] = [(WHATWG.HTML.Href.Attribute.attribute, anchor.href?.serialized ?? "")]
            if let title { result.append((WHATWG.HTML.Title.Attribute.attribute, title.serialized)) }
            return result

        case .image(let image, let title):
            var result: [(String, String?)] = [
                (WHATWG.HTML.Src.Attribute.attribute, image.src?.serialized ?? ""),
                (WHATWG.HTML.Alt.Attribute.attribute, image.alt?.serialized ?? ""),
            ]
            if let title { result.append((WHATWG.HTML.Title.Attribute.attribute, title.serialized)) }
            return result

        default:
            return []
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
