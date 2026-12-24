import ASCII
import Cardinal

extension CommonMark.Parser {
    struct Inlines: ~Escapable {
        let bytes: Span<Byte>
        let parser: CommonMark.Parser
        let references: References
        let origin: Origin?
        var position = 0
        var pieces = Small<Piece>(repeating: Piece(kind: .head))
        var tail = 0
        var runs = Small<Run>(repeating: Run(character: .ascii.nul, count: 0, canOpen: false, canClose: false, piece: 0))
        var top: Int?
        var quotes: Int?
        var brackets = Small<Bracket>(repeating: Bracket(piece: 0, isImage: false, position: 0, delimiter: nil, quote: nil))
        var backticks = Small<Int>(repeating: -1)
        var scannedBackticks = false

        @_lifetime(copy content)
        init(_ content: Span<Byte>, parser: CommonMark.Parser, references: References, origin: Origin?) {
            var end = content.count
            while end > 0, Scan.isWhitespace(content[end - 1]) { end -= 1 }
            self.bytes = content.extracting(0..<end)
            self.parser = parser
            self.references = references
            self.origin = origin
            pieces.append(Piece(kind: .head))
        }
    }
}

extension CommonMark.Parser.Inlines {
    typealias Scan = CommonMark.Parser.Scan
    typealias Link = CommonMark.Parser.Link
    typealias Piece = CommonMark.Parser.Piece
    typealias Run = CommonMark.Parser.Run
    typealias Bracket = CommonMark.Parser.Bracket
    typealias Grammar = CommonMark.Parser.Grammar
    typealias Text = CommonMark.Parser.Text
    typealias Escape = CommonMark.Parser.Escape
    typealias Origin = CommonMark.Parser.Origin

    var isSmart: Bool { parser.punctuation == .smart }

    mutating func parse() {
        while position < bytes.count {
            parseOne()
        }
        processQuotes(bottom: nil)
        processEmphasis(bottom: nil)
    }

    mutating func insert(_ kind: Piece.Kind, _ lower: Int, _ upper: Int, after piece: Int) -> Int {
        let index = pieces.count
        let next = pieces[piece].next
        pieces.append(Piece(kind: kind, lower: lower, upper: upper, previous: piece, next: next))
        if let next {
            pieces[next].previous = index
        }
        pieces[piece].next = index
        return index
    }

    @discardableResult
    mutating func append(_ kind: Piece.Kind, from lower: Int) -> Int {
        let index = insert(kind, lower, position, after: tail)
        tail = index
        return index
    }

    mutating func append(_ kind: Piece.Kind, _ lower: Int, _ upper: Int) {
        tail = insert(kind, lower, upper, after: tail)
    }

    mutating func append(text start: Int, _ end: Int) {
        append(.text(start: start, end: end), start, end)
    }

    mutating func unlink(_ piece: Int) {
        let previous = pieces[piece].previous
        let next = pieces[piece].next
        if let previous {
            pieces[previous].next = next
        }
        if let next {
            pieces[next].previous = previous
        }
        pieces[piece].next = nil
        pieces[piece].previous = nil
    }

    mutating func remove(piece: Int) {
        if tail == piece, let previous = pieces[piece].previous {
            tail = previous
        }
        unlink(piece)
    }

    mutating func shrink(opener piece: Int, by used: Int) -> Int {
        guard case .text(let start, let end) = pieces[piece].kind else { return pieces[piece].upper }
        let upper = max(start, end - used)
        pieces[piece].upper = upper
        pieces[piece].kind = .text(start: start, end: upper)
        return upper
    }

    mutating func shrink(closer piece: Int, by used: Int) -> Int {
        guard case .text(let start, let end) = pieces[piece].kind else { return pieces[piece].lower }
        let lower = min(start + used, end)
        pieces[piece].lower = lower
        pieces[piece].kind = .text(start: lower, end: end)
        return lower
    }
}

extension CommonMark.Parser.Inlines {
    func isSpecial(_ byte: Byte) -> Bool {
        switch byte {
        case .ascii.lf, .ascii.backtick, .ascii.backslash, .ascii.ampersand, .ascii.lessThanSign,
            .ascii.asterisk, .ascii.underscore, .ascii.leftSquareBracket, .ascii.rightSquareBracket, .ascii.exclamationMark:
            return true

        case .ascii.apostrophe, .ascii.quotationMark, .ascii.hyphen, .ascii.period:
            return isSmart

        default:
            return rule(for: byte) != nil
        }
    }

    func rule(for byte: Byte) -> (any CommonMark.Extension.Delimiter)? {
        guard !parser.delimiters.isEmpty else { return nil }
        return parser.delimiters.first { $0.character == byte }
    }

    mutating func parseOne() {
        let byte = bytes[position]
        switch byte {
        case .ascii.lf:
            newline()

        case .ascii.backtick:
            codeSpan()

        case .ascii.backslash:
            backslash()

        case .ascii.ampersand:
            if let entity = Escape.reference(bytes, at: position) {
                let start = position
                position = entity.end
                append(.string(entity.output), from: start)
            } else {
                position += 1
                append(text: position - 1, position)
            }

        case .ascii.lessThanSign:
            angle()

        case .ascii.asterisk, .ascii.underscore:
            delimiter(byte)

        case .ascii.apostrophe where isSmart, .ascii.quotationMark where isSmart:
            delimiter(byte)

        case .ascii.leftSquareBracket:
            position += 1
            let piece = append(.text(start: position - 1, end: position), from: position - 1)
            push(Bracket(piece: piece, isImage: false, position: position, delimiter: top, quote: quotes))

        case .ascii.exclamationMark:
            position += 1
            if Scan.byte(bytes, position) == .ascii.leftSquareBracket {
                position += 1
                let piece = append(.text(start: position - 2, end: position), from: position - 2)
                push(Bracket(piece: piece, isImage: true, position: position, delimiter: top, quote: quotes))
            } else {
                append(text: position - 1, position)
            }

        case .ascii.rightSquareBracket:
            closeBracket()

        case .ascii.hyphen where isSmart:
            hyphens()

        case .ascii.period where isSmart:
            period()

        default:
            if rule(for: byte) != nil {
                delimiter(byte)
            } else {
                text()
            }
        }
    }

    mutating func push(_ bracket: Bracket) {
        if !brackets.isEmpty {
            brackets[brackets.endIndex - 1].hasBracketAfter = true
        }
        brackets.append(bracket)
    }

    mutating func text() {
        let start = position
        position += 1
        while position < bytes.count, !isSpecial(bytes[position]) {
            position += 1
        }
        var end = position
        if Scan.byte(bytes, position) == .ascii.lf {
            while end > start, Scan.isWhitespace(bytes[end - 1]) { end -= 1 }
        }
        append(text: start, end)
    }

    mutating func newline() {
        let breakPosition = position
        position += 1
        while Scan.isSpaceOrTab(Scan.byte(bytes, position)) { position += 1 }
        if breakPosition >= 2, bytes[breakPosition - 1] == .ascii.space, bytes[breakPosition - 2] == .ascii.space {
            var start = breakPosition
            while start > 0, Scan.isSpaceOrTab(bytes[start - 1]) { start -= 1 }
            append(.leaf(.lineBreak), start, breakPosition + 1)
        } else {
            append(.leaf(.softBreak), breakPosition, breakPosition + 1)
        }
    }

    mutating func backslash() {
        position += 1
        let next = Scan.byte(bytes, position)
        if let next, Scan.isPunctuation(next) {
            position += 1
            append(.text(start: position - 1, end: position), from: position - 2)
        } else if next == .ascii.lf {
            let start = position - 1
            position += 1
            while Scan.isSpaceOrTab(Scan.byte(bytes, position)) { position += 1 }
            append(.leaf(.lineBreak), start, start + 2)
        } else {
            append(text: position - 1, position)
        }
    }

    mutating func codeSpan() {
        let start = position
        while Scan.byte(bytes, position) == .ascii.backtick { position += 1 }
        let length = position - start
        guard let end = closingBackticks(length) else {
            append(text: start, position)
            return
        }
        var lower = position
        var upper = end - length
        var breaks = false
        var blank = true
        for index in lower..<upper {
            if bytes[index] == .ascii.lf { breaks = true }
            if bytes[index] != .ascii.lf, bytes[index] != .ascii.space { blank = false }
        }
        if upper - lower >= 2, Self.isSpace(bytes[lower]), Self.isSpace(bytes[upper - 1]), !blank {
            lower += 1
            upper -= 1
        }
        let code: String
        if breaks {
            var copy: [Byte] = []
            copy.reserveCapacity(upper - lower)
            for index in lower..<upper {
                copy.append(bytes[index] == .ascii.lf ? .ascii.space : bytes[index])
            }
            code = Text.string(copy.span)
        } else {
            code = Text.string(bytes.extracting(lower..<upper))
        }
        position = end
        append(.leaf(.span(code)), from: start)
    }

    static func isSpace(_ byte: Byte) -> Bool {
        byte == .ascii.space || byte == .ascii.lf
    }

    mutating func closingBackticks(_ length: Int) -> Int? {
        if scannedBackticks, (length < backticks.count ? backticks[length] : -1) <= position {
            return nil
        }
        var index = position
        while index < bytes.count {
            while index < bytes.count, bytes[index] != .ascii.backtick { index += 1 }
            if index >= bytes.count { break }
            let start = index
            while index < bytes.count, bytes[index] == .ascii.backtick { index += 1 }
            let count = index - start
            while backticks.count <= count {
                backticks.append(-1)
            }
            backticks[count] = start
            if count == length {
                return index
            }
        }
        scannedBackticks = true
        return nil
    }
}

extension CommonMark.Parser.Inlines {
    mutating func angle() {
        if autolink() {
            return
        }
        if let end = Grammar.HTML.Inline().match(bytes, at: position)?.end {
            append(.leaf(.raw(Text.string(bytes.extracting(position..<end)))), position, end)
            position = end
            return
        }
        position += 1
        append(text: position - 1, position)
    }

    mutating func autolink() -> Bool {
        if let uri = Grammar.Autolink().match(bytes, at: position) {
            let destination = Text.string(bytes.extracting(uri.output))
            link(destination, text: destination, uri.output, end: uri.end)
            return true
        }
        if let email = Grammar.Autolink.Email().match(bytes, at: position) {
            let address = Text.string(bytes.extracting(email.output))
            link("mailto:" + address, text: address, email.output, end: email.end)
            return true
        }
        return false
    }

    mutating func link(_ destination: String, text: String, _ content: Range<Int>, end: Int) {
        append(.open(.link(destination: destination, title: nil, end: 0)), position, end)
        append(.string(text), content.lowerBound, content.upperBound)
        append(.close, position, end)
        position = end
    }
}

extension CommonMark.Parser.Inlines {
    mutating func hyphens() {
        let start = position
        while Scan.byte(bytes, position) == .ascii.hyphen { position += 1 }
        let count = position - start
        if count == 1 {
            append(text: start, position)
            return
        }
        var en = 0
        var em = 0
        if count % 3 == 0 {
            em = count / 3
        } else if count % 2 == 0 {
            en = count / 2
        } else if count % 3 == 2 {
            en = 1
            em = (count - 2) / 3
        } else {
            en = 2
            em = (count - 4) / 3
        }
        var text = ""
        for _ in 0..<em { text.append("\u{2014}") }
        for _ in 0..<en { text.append("\u{2013}") }
        append(.string(text), from: start)
    }

    mutating func period() {
        position += 1
        guard Scan.byte(bytes, position) == .ascii.period else {
            append(text: position - 1, position)
            return
        }
        position += 1
        if Scan.byte(bytes, position) == .ascii.period {
            position += 1
            append(.string("\u{2026}"), from: position - 3)
        } else {
            append(text: position - 2, position)
        }
    }
}

extension CommonMark.Parser.Inlines {
    typealias Unicode = CommonMark.Parser.Unicode

    mutating func delimiter(_ character: Byte) {
        let start = position
        let before = Unicode.scalar(bytes, before: start)
        let isQuote = character == .ascii.apostrophe || character == .ascii.quotationMark
        if isQuote {
            position += 1
        } else {
            while Scan.byte(bytes, position) == character { position += 1 }
        }
        let count = position - start
        let after = Unicode.scalar(bytes, at: position)
        let left =
            !Unicode.isWhitespace(after)
            && (!Unicode.isPunctuation(after) || Unicode.isWhitespace(before) || Unicode.isPunctuation(before))
        let right =
            !Unicode.isWhitespace(before)
            && (!Unicode.isPunctuation(before) || Unicode.isWhitespace(after) || Unicode.isPunctuation(after))
        let canOpen: Bool
        let canClose: Bool
        if character == .ascii.underscore {
            canOpen = left && (!right || Unicode.isPunctuation(before))
            canClose = right && (!left || Unicode.isPunctuation(after))
        } else if isQuote {
            canOpen = left && !right && before != "]" && before != ")"
            canClose = right
        } else {
            canOpen = left
            canClose = right
        }
        let kind: Piece.Kind =
            if character == .ascii.apostrophe {
                .string("\u{2019}")
            } else if character == .ascii.quotationMark {
                .string(canClose ? "\u{201D}" : "\u{201C}")
            } else {
                .text(start: start, end: position)
            }
        let piece = append(kind, from: start)
        let rule = character == .ascii.asterisk || character == .ascii.underscore || isQuote ? nil : rule(for: character)
        if let rule, !rule.accepts(run: Cardinal(UInt(count))) {
            return
        }
        guard canOpen || canClose else { return }
        var run = Run(character: character, count: count, canOpen: canOpen, canClose: canClose, piece: piece)
        run.rule = rule
        let index = runs.count
        if isQuote {
            run.previous = quotes
            runs.append(run)
            if let quotes {
                runs[quotes].next = index
            }
            quotes = index
            return
        }
        run.previous = top
        runs.append(run)
        if let top {
            runs[top].next = index
        }
        top = index
    }

    mutating func remove(run index: Int) {
        let previous = runs[index].previous
        let next = runs[index].next
        if let previous {
            runs[previous].next = next
        }
        if let next {
            runs[next].previous = previous
        } else {
            top = previous
        }
    }

    mutating func remove(quote index: Int) {
        let previous = runs[index].previous
        let next = runs[index].next
        if let previous {
            runs[previous].next = next
        }
        if let next {
            runs[next].previous = previous
        } else {
            quotes = previous
        }
    }

    mutating func processEmphasis(bottom: Int?) {
        var floors = CommonMark.Parser.Small<Floor>(
            repeating: Floor(bottom: Bottom(character: .ascii.nul, canOpen: false, remainder: 0), run: nil)
        )
        var closer = top
        while let current = closer, runs[current].previous != bottom {
            closer = runs[current].previous
        }
        while let current = closer {
            let run = runs[current]
            guard run.canClose else {
                closer = run.next
                continue
            }
            let isEmphasis = run.character == .ascii.asterisk || run.character == .ascii.underscore
            let key =
                isEmphasis
                ? Bottom(character: run.character, canOpen: run.canOpen, remainder: run.original % 3)
                : Bottom(character: run.character, canOpen: false, remainder: 0)
            var slot: Int?
            for index in 0..<floors.count where floors[index].bottom == key {
                slot = index
                break
            }
            let floor = slot.flatMap { floors[$0].run }
            var opener = run.previous
            var found = false
            var used = 0
            while let candidate = opener, candidate != bottom, candidate != floor {
                let open = runs[candidate]
                if open.character == run.character, open.canOpen {
                    if isEmphasis {
                        let odd =
                            (run.canOpen || open.canClose) && run.original % 3 != 0
                            && (open.original + run.original) % 3 == 0
                        if !odd {
                            found = true
                            used = run.count >= 2 && open.count >= 2 ? 2 : 1
                            break
                        }
                    } else if let rule = run.rule, let pairs = rule.pairs(opener: Cardinal(UInt(open.count)), closer: Cardinal(UInt(run.count))) {
                        found = true
                        used = Int(clamping: pairs)
                        break
                    }
                }
                opener = open.previous
            }
            closer = if found, let opener { match(opener: opener, closer: current, used: used) } else { run.next }
            if !found {
                if let slot {
                    floors[slot].run = run.previous
                } else {
                    floors.append(Floor(bottom: key, run: run.previous))
                }
                if !run.canOpen {
                    remove(run: current)
                }
            }
        }
        while let current = top, current != bottom {
            remove(run: current)
        }
    }

    mutating func match(opener: Int, closer: Int, used: Int) -> Int? {
        runs[opener].count -= used
        runs[closer].count -= used
        let openerPiece = runs[opener].piece
        let closerPiece = runs[closer].piece
        let lower = shrink(opener: openerPiece, by: used)
        let upper = shrink(closer: closerPiece, by: used)
        if let rule = runs[closer].rule {
            var output = CommonMark.Parser.Output()
            emit(after: openerPiece, before: closerPiece, into: &output)
            let content = output.inlines()
            var current = pieces[openerPiece].next
            while let piece = current, piece != closerPiece {
                current = pieces[piece].next
                unlink(piece)
            }
            _ = insert(.inline(rule.node(content, characters: Cardinal(UInt(used)))), lower, upper, after: openerPiece)
        } else {
            _ = insert(.open(used == 1 ? .emphasis(end: 0) : .strong(end: 0)), lower, upper, after: openerPiece)
            if let last = pieces[closerPiece].previous {
                _ = insert(.close, lower, upper, after: last)
            }
        }
        var between = runs[closer].previous
        while let run = between, run != opener {
            between = runs[run].previous
            remove(run: run)
        }
        if runs[opener].count == 0 {
            remove(piece: openerPiece)
            remove(run: opener)
        }
        if runs[closer].count == 0 {
            let next = runs[closer].next
            remove(piece: closerPiece)
            remove(run: closer)
            return next
        }
        return closer
    }

    mutating func processQuotes(bottom: Int?) {
        var single: Int?
        var double: Int?
        var closer = quotes
        while let current = closer, runs[current].previous != bottom {
            closer = runs[current].previous
        }
        while let current = closer {
            let run = runs[current]
            closer = run.next
            guard run.canClose else { continue }
            let isSingle = run.character == .ascii.apostrophe
            let floor = isSingle ? single : double
            var opener = run.previous
            while let candidate = opener, candidate != bottom, candidate != floor {
                if runs[candidate].canOpen, runs[candidate].character == run.character { break }
                opener = runs[candidate].previous
            }
            if let candidate = opener, candidate == bottom || candidate == floor {
                opener = nil
            }
            pieces[run.piece].kind = .string(isSingle ? "\u{2019}" : "\u{201D}")
            if let opener {
                pieces[runs[opener].piece].kind = .string(isSingle ? "\u{2018}" : "\u{201C}")
                var between = run.previous
                while let inner = between, inner != opener {
                    between = runs[inner].previous
                    remove(quote: inner)
                }
                remove(quote: opener)
                remove(quote: current)
            } else {
                if isSingle {
                    single = run.previous
                } else {
                    double = run.previous
                }
                if !run.canOpen {
                    remove(quote: current)
                }
            }
        }
        while let current = quotes, current != bottom {
            remove(quote: current)
        }
    }
}

extension CommonMark.Parser.Inlines {
    mutating func closeBracket() {
        position += 1
        let initial = position
        guard let opener = brackets.last else {
            append(text: initial - 1, initial)
            return
        }
        guard opener.isActive else {
            brackets.removeLast()
            append(text: initial - 1, initial)
            return
        }
        var destination: String?
        var title: String?
        if Scan.byte(bytes, position) == .ascii.leftParenthesis,
            case let start = Link.spaces(bytes, from: position + 1),
            let parsed = Grammar.Link.Destination().match(bytes, at: start)
        {
            let titleStart = Link.spaces(bytes, from: parsed.end)
            var titleEnd = titleStart
            var raw: Range<Int>?
            if titleStart != parsed.end, let candidate = Grammar.Link.Title().match(bytes, at: titleStart) {
                raw = candidate.output
                titleEnd = candidate.end
            }
            let end = Link.spaces(bytes, from: titleEnd)
            if Scan.byte(bytes, end) == .ascii.rightParenthesis {
                position = end + 1
                destination = Escape.unescape(bytes.extracting(parsed.output))
                if let raw {
                    title = Escape.unescape(bytes.extracting(raw))
                }
            }
        }
        if destination == nil {
            var label: Range<Int>?
            if let parsed = Grammar.Link.Label().match(bytes, at: position) {
                position = parsed.end
                if Scan.hasContent(bytes, parsed.output) {
                    label = parsed.output
                }
            } else {
                position = initial
            }
            if label == nil, !opener.hasBracketAfter {
                label = opener.position..<(initial - 1)
            }
            if let label, let definition = references.definition(for: bytes.extracting(label)) {
                destination = definition.destination
                title = definition.title
            }
        }
        guard let destination else {
            brackets.removeLast()
            position = initial
            append(text: initial - 1, initial)
            return
        }
        processQuotes(bottom: opener.quote)
        processEmphasis(bottom: opener.delimiter)
        let node: CommonMark.Node =
            opener.isImage
            ? .image(source: destination, title: title, end: 0)
            : .link(destination: destination, title: title, end: 0)
        let start = pieces[opener.piece].lower
        let opened = insert(.open(node), start, position, after: opener.piece)
        if tail == opener.piece {
            tail = opened
        }
        remove(piece: opener.piece)
        append(.close, from: start)
        brackets.removeLast()
        if !opener.isImage {
            for index in brackets.indices where !brackets[index].isImage {
                brackets[index].isActive = false
            }
        }
    }
}

extension CommonMark.Parser.Inlines {
    func emit(into output: inout CommonMark.Parser.Output) {
        emit(after: 0, before: nil, into: &output)
    }

    func emit(after start: Int, before end: Int?, into output: inout CommonMark.Parser.Output) {
        var pending: (text: String, lower: Int, upper: Int)?
        var stack = CommonMark.Parser.Small<Int>(repeating: 0)
        var current = pieces[start].next
        while let index = current, index != end {
            let piece = pieces[index]
            switch piece.kind {
            case .head:
                break

            case .text(let lower, let upper):
                if lower < upper {
                    Self.append(Text.string(bytes.extracting(lower..<upper)), piece, to: &pending)
                }

            case .string(let text):
                Self.append(text, piece, to: &pending)

            case .leaf(let node):
                flush(&pending, into: &output)
                output.append(node, extent(node, piece.lower, piece.upper))

            case .open(let node):
                flush(&pending, into: &output)
                stack.append(output.open(node, extent(node, piece.lower, piece.upper)))

            case .close:
                flush(&pending, into: &output)
                if !stack.isEmpty {
                    output.close(stack.removeLast())
                }

            case .inline(let inline):
                flush(&pending, into: &output)
                let range = origin?.range(piece.lower, piece.upper)
                output.append(inline: inline.value, range.map { CommonMark.Extent($0, children: inline.extents) })
            }
            current = piece.next
        }
        flush(&pending, into: &output)
        while !stack.isEmpty {
            output.close(stack.removeLast())
        }
    }

    static func append(_ text: String, _ piece: Piece, to pending: inout (text: String, lower: Int, upper: Int)?) {
        if pending == nil {
            pending = (text, piece.lower, piece.upper)
        } else {
            pending?.text.append(text)
            pending?.upper = piece.upper
        }
    }

    func flush(_ pending: inout (text: String, lower: Int, upper: Int)?, into output: inout CommonMark.Parser.Output) {
        if let pending, !pending.text.isEmpty {
            let node = CommonMark.Node.text(pending.text)
            output.append(node, extent(node, pending.lower, pending.upper))
        }
        pending = nil
    }

    func extent(_ node: CommonMark.Node, _ lower: Int, _ upper: Int) -> CommonMark.Extent? {
        guard let origin else { return nil }
        if case .softBreak = node {
            return CommonMark.Extent(Origin.range(origin.end(of: lower), origin.end(of: upper)))
        }
        return CommonMark.Extent(origin.range(lower, upper))
    }
}

extension CommonMark.Parser.Inlines {
    mutating func source(of part: Range<Int>) -> Range<Int> {
        var lower: Int?
        var length = 0
        while position < bytes.count {
            let start = position
            let byte = bytes[start]
            switch byte {
            case .ascii.backslash, .ascii.ampersand: parseOne()
            case .ascii.apostrophe where isSmart, .ascii.quotationMark where isSmart: parseOne()
            case .ascii.hyphen where isSmart, .ascii.period where isSmart: parseOne()

            default:
                position += 1
                append(text: start, start + 1)
            }
            let piece = pieces[tail]
            let count =
                switch piece.kind {
                case .text(let start, let end): Text.string(bytes.extracting(start..<end)).utf8.count
                case .string(let text): text.utf8.count
                default: 0
                }
            let isLiteral = count == piece.upper - piece.lower
            if lower == nil, part.lowerBound < length + count {
                lower = piece.lower + (isLiteral ? part.lowerBound - length : 0)
            }
            if part.upperBound <= length + count {
                let upper = isLiteral ? piece.lower + max(0, part.upperBound - length) : piece.upper
                return min(lower ?? upper, upper)..<upper
            }
            length += count
        }
        let rest = bytes.count - length
        return (lower ?? rest + part.lowerBound)..<(rest + part.upperBound)
    }
}
