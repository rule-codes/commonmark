import ASCII
import Cardinal
import CommonMark

extension CommonMark.Extension {
    struct Box: CommonMark.Block.Extension {
        var lines: [String] = []
        var paragraph = ""
        var place: Range<Int>?
        var blocks: [CommonMark.Block] = []
        var passage = CommonMark.Extension.Passage()
    }

    struct Fixture: CommonMark.Extension.Start {
        var mark: Byte
        var content: CommonMark.Extension.Content
        var length: Cardinal?
        var paragraph: CommonMark.Extension.Paragraph = .kept
        var notesPlace = false
        var places: @Sendable (CommonMark.Extension.Place) -> Bool = { _ in true }
        var readsLines = false

        func open(
            _ line: CommonMark.Extension.Line,
            after paragraph: CommonMark.Extension.Line,
            in place: CommonMark.Extension.Place
        ) -> CommonMark.Extension.Match<Box>? {
            guard line.bytes[0] == mark, places(place) else { return nil }
            var box = Box()
            box.paragraph = Self.string(paragraph.bytes)
            if notesPlace { box.place = paragraph.range(of: paragraph.bytes.indices).map { CommonMark.Extent($0).offsets } }
            return .init(state: box, content: content, length: length, paragraph: self.paragraph)
        }

        func read(_ line: CommonMark.Extension.Line, into state: inout Box) -> CommonMark.Extension.Content {
            let text = Self.string(line.bytes)
            if !state.passage.bytes.isEmpty { state.passage.breakLine() }
            state.passage.append(line)
            state.lines.append(text)
            return text == "end" ? .none : content
        }

        func finish(
            _ state: Box,
            blocks: CommonMark.Located<[CommonMark.Block]>,
            inlines: (CommonMark.Extension.Passage) -> CommonMark.Located<[CommonMark.Inline]>
        ) -> CommonMark.Located<CommonMark.Block> {
            if readsLines {
                let content = inlines(state.passage)
                return .init(.paragraph(content.value), extents: content.extents)
            }
            var box = state
            box.passage = .init()
            box.blocks = blocks.value
            return .init(.extension(box), extents: blocks.extents)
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

        func node(
            _ content: CommonMark.Located<[CommonMark.Inline]>,
            characters: Cardinal
        ) -> CommonMark.Located<CommonMark.Inline> {
            .init(.extension(Struck(content: content.value)), extents: content.extents)
        }
    }

    struct Reading: CommonMark.Extension.Start {
        var passages: [[Byte]]
        var length: Cardinal?

        func open(
            _ line: CommonMark.Extension.Line,
            after paragraph: CommonMark.Extension.Line,
            in place: CommonMark.Extension.Place
        ) -> CommonMark.Extension.Match<[[Byte]]>? {
            .init(state: passages, content: .none, length: length)
        }

        func read(_ line: CommonMark.Extension.Line, into state: inout [[Byte]]) -> CommonMark.Extension.Content { .none }

        func finish(
            _ state: [[Byte]],
            blocks: CommonMark.Located<[CommonMark.Block]>,
            inlines: (CommonMark.Extension.Passage) -> CommonMark.Located<[CommonMark.Inline]>
        ) -> CommonMark.Located<CommonMark.Block> {
            var passage = CommonMark.Extension.Passage()
            for bytes in state { passage.append(CommonMark.Extension.Line(bytes.span)) }
            return .init(.paragraph(inlines(passage).value))
        }
    }

    struct Pair: CommonMark.Extension.Delimiter {
        var character: Byte { .ascii.tilde }
        var count: Cardinal?

        func accepts(run count: Cardinal) -> Bool { true }

        func pairs(opener: Cardinal, closer: Cardinal) -> Cardinal? { count }

        func node(
            _ content: CommonMark.Located<[CommonMark.Inline]>,
            characters: Cardinal
        ) -> CommonMark.Located<CommonMark.Inline> {
            .init(.extension(Struck(content: content.value)), extents: content.extents)
        }
    }

    static func blocks(_ markdown: String, _ starts: Fixture...) -> [CommonMark.Block] {
        var parser = CommonMark.Parser()
        parser.starts = starts
        return CommonMark.Document(parser.parse(markdown)).blocks
    }
}
