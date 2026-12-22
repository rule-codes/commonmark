import ASCII
import Cardinal
import CommonMark

extension CommonMark.Extension {
    struct Box: CommonMark.Block.Extension {
        var lines: [String] = []
        var paragraph = ""
        var blocks: [CommonMark.Block] = []
    }

    struct Fixture: CommonMark.Extension.Start {
        var mark: Byte
        var content: CommonMark.Extension.Content
        var length: Cardinal?
        var paragraph: CommonMark.Extension.Paragraph = .kept
        var places: @Sendable (CommonMark.Extension.Place) -> Bool = { _ in true }
        var readsLines = false

        func open(
            _ line: Span<Byte>,
            after paragraph: Span<Byte>,
            in place: CommonMark.Extension.Place
        ) -> CommonMark.Extension.Match<Box>? {
            guard line[0] == mark, places(place) else { return nil }
            var box = Box()
            box.paragraph = Self.string(paragraph)
            return .init(state: box, content: content, length: length, paragraph: self.paragraph)
        }

        func read(_ line: Span<Byte>, into state: inout Box) -> CommonMark.Extension.Content {
            let text = Self.string(line)
            state.lines.append(text)
            return text == "end" ? .none : content
        }

        func finish(
            _ state: Box,
            blocks: [CommonMark.Block],
            inlines: (String) -> [CommonMark.Inline]
        ) -> CommonMark.Block {
            if readsLines { return .paragraph(inlines(state.lines.joined(separator: "\n"))) }
            var box = state
            box.blocks = blocks
            return .extension(box)
        }

        static func string(_ bytes: Span<Byte>) -> String {
            var result: [UInt8] = []
            for index in bytes.indices { result.append(bytes[index].bitPattern) }
            return String(decoding: result, as: UTF8.self)
        }
    }

    struct Struck: CommonMark.Inline.Extension {
        var content: [CommonMark.Inline]

        var plainText: String { content.plainText }
    }

    struct Strike: CommonMark.Extension.Delimiter {
        var character: Byte { .ascii.tilde }

        func accepts(run count: Cardinal) -> Bool { count == Cardinal(2) }

        func pairs(opener: Cardinal, closer: Cardinal) -> Cardinal? { opener == closer ? opener : nil }

        func node(_ content: [CommonMark.Inline], characters: Cardinal) -> CommonMark.Inline {
            .extension(Struck(content: content))
        }
    }

    static func blocks(_ markdown: String, _ starts: Fixture...) -> [CommonMark.Block] {
        var parser = CommonMark.Parser()
        parser.starts = starts
        return CommonMark.Document(parser.parse(markdown)).blocks
    }
}
