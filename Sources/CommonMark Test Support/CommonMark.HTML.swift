import ASCII

public import CommonMark

extension CommonMark {
    public struct HTML {
        public var block: (any CommonMark.Block.Extension, CommonMark.HTML) -> String
        public var inline: (any CommonMark.Inline.Extension, CommonMark.HTML) -> String
        public var raw: (String) -> String

        public init(
            block: @escaping (any CommonMark.Block.Extension, CommonMark.HTML) -> String = { _, _ in "" },
            inline: @escaping (any CommonMark.Inline.Extension, CommonMark.HTML) -> String = { _, _ in "" },
            raw: @escaping (String) -> String = { $0 }
        ) {
            self.block = block
            self.inline = inline
            self.raw = raw
        }
    }
}

extension CommonMark.HTML {
    public func render(_ document: CommonMark.Document) -> String {
        render(document.blocks, isTight: false)
    }

    public func render(_ blocks: [CommonMark.Block], isTight: Bool) -> String {
        var output = ""
        for block in blocks {
            write(block, isTight: isTight, into: &output)
        }
        return output
    }

    static func newline(_ output: inout String) {
        if !output.isEmpty, output.last != "\n" {
            output += "\n"
        }
    }

    func write(_ block: CommonMark.Block, isTight: Bool, into output: inout String) {
        switch block {
        case .paragraph(let content):
            if isTight {
                output += render(content)
            } else {
                Self.newline(&output)
                output += "<p>" + render(content) + "</p>\n"
            }

        case .heading(let heading):
            Self.newline(&output)
            output += "<h\(heading.level)>" + render(heading.content) + "</h\(heading.level)>\n"

        case .thematicBreak:
            Self.newline(&output)
            output += "<hr />\n"

        case .code(let code):
            Self.newline(&output)
            output += "<pre><code"
            if let info = code.info, let language = info.split(whereSeparator: { $0 == " " || $0 == "\t" }).first {
                output += " class=\"language-" + Self.escape(String(language)) + "\""
            }
            output += ">" + Self.escape(code.text) + "</code></pre>\n"

        case .html(let html):
            Self.newline(&output)
            output += raw(html)
            Self.newline(&output)

        case .quote(let blocks):
            Self.newline(&output)
            output += "<blockquote>\n"
            for child in blocks {
                write(child, isTight: false, into: &output)
            }
            Self.newline(&output)
            output += "</blockquote>\n"

        case .list(let list):
            Self.newline(&output)
            switch list.kind {
            case .bullet:
                output += "<ul>\n"

            case .ordered(let start):
                output += start == 1 ? "<ol>\n" : "<ol start=\"\(start)\">\n"
            }
            for item in list.items {
                Self.newline(&output)
                output += "<li>"
                for child in item.blocks {
                    write(child, isTight: list.isTight, into: &output)
                }
                output += "</li>\n"
            }
            Self.newline(&output)
            if case .bullet = list.kind {
                output += "</ul>\n"
            } else {
                output += "</ol>\n"
            }

        case .extension(let node):
            Self.newline(&output)
            output += self.block(node, self)
        }
    }

    public func render(_ inlines: [CommonMark.Inline]) -> String {
        var result = ""
        for inline in inlines {
            result += render(inline)
        }
        return result
    }

    public func render(_ inline: CommonMark.Inline) -> String {
        switch inline {
        case .text(let text):
            return Self.escape(text)

        case .code(let code):
            return "<code>" + Self.escape(code) + "</code>"

        case .emphasis(let content):
            return "<em>" + render(content) + "</em>"

        case .strong(let content):
            return "<strong>" + render(content) + "</strong>"

        case .link(let link):
            var open = "<a href=\"" + Self.escape(href: link.destination) + "\""
            if let title = link.title {
                open += " title=\"" + Self.escape(title) + "\""
            }
            return open + ">" + render(link.content) + "</a>"

        case .image(let image):
            var tag = "<img src=\"" + Self.escape(href: image.source) + "\" alt=\""
            tag += Self.escape(image.description.plainText) + "\""
            if let title = image.title {
                tag += " title=\"" + Self.escape(title) + "\""
            }
            return tag + " />"

        case .html(let html):
            return raw(html)

        case .softBreak:
            return "\n"

        case .lineBreak:
            return "<br />\n"

        case .extension(let node):
            return self.inline(node, self)
        }
    }
}

extension CommonMark.HTML {
    public static func escape(_ text: String) -> String {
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

    public static func escape(href: String) -> String {
        let safe = Set([Byte](utf8: "-_.+!*(),%#@?=;:/$~"))
        var result: [Byte] = []
        for byte in [Byte](utf8: href) {
            if CommonMark.HTML.isAlphanumeric(byte) || safe.contains(byte) {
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
}

extension CommonMark.HTML {
    static func isAlphanumeric(_ byte: Byte) -> Bool {
        do throws(ASCII.Code.Error) {
            return try ASCII.Code(byte).isAlphanumeric
        } catch {
            return false
        }
    }
}
