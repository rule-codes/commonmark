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

    static func blocks(_ markdown: String, _ starts: Fixture...) -> [CommonMark.Block] {
        var parser = CommonMark.Parser()
        parser.starts = starts
        return CommonMark.Document(parser.parse(markdown)).blocks
    }
}
