extension CommonMark.Parser.Inlines {
    typealias Unicode = CommonMark.Parser.Unicode

    mutating func delimiter(_ character: UInt8) {
        let start = position
        let before = Unicode.scalar(bytes, before: start)
        let isQuote = character == UInt8(ascii: "'") || character == UInt8(ascii: "\"")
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
        if character == UInt8(ascii: "_") {
            canOpen = left && (!right || Unicode.isPunctuation(before))
            canClose = right && (!left || Unicode.isPunctuation(after))
        } else if isQuote {
            canOpen = left && !right && before != "]" && before != ")"
            canClose = right
        } else {
            canOpen = left
            canClose = right
        }
        let text: [UInt8] =
            if character == UInt8(ascii: "'") {
                Array("\u{2019}".utf8)
            } else if character == UInt8(ascii: "\"") {
                Array((canClose ? "\u{201D}" : "\u{201C}").utf8)
            } else {
                Array(bytes[start..<position])
            }
        let piece = append(text)
        let rule = character == UInt8(ascii: "*") || character == UInt8(ascii: "_") || isQuote ? nil : rule(for: character)
        if let rule, !rule.accepts(run: count) {
            return
        }
        guard canOpen || canClose else { return }
        let run = Run(character: character, count: count, canOpen: canOpen, canClose: canClose, piece: piece, rule: rule)
        if isQuote {
            run.previous = quotes
            quotes?.next = run
            quotes = run
            return
        }
        run.previous = top
        top?.next = run
        top = run
    }

    mutating func remove(_ run: Run) {
        run.previous?.next = run.next
        if let next = run.next {
            next.previous = run.previous
        } else {
            top = run.previous
        }
    }

    mutating func processEmphasis(bottom: Run?) {
        var openersBottom: [Int: Run] = [:]
        var closer = top
        while let current = closer, current.previous !== bottom {
            closer = current.previous
        }
        while let current = closer {
            guard current.canClose else {
                closer = current.next
                continue
            }
            let isEmphasis = current.character == UInt8(ascii: "*") || current.character == UInt8(ascii: "_")
            let key =
                isEmphasis
                ? Int(current.character) * 8 + (current.canOpen ? 4 : 0) + current.original % 3
                : Int(current.character) * 8
            var opener = current.previous
            var found = false
            var used = 0
            while let candidate = opener, candidate !== bottom, candidate !== openersBottom[key] {
                if candidate.character == current.character, candidate.canOpen {
                    if isEmphasis {
                        let odd =
                            (current.canOpen || candidate.canClose) && current.original % 3 != 0
                            && (candidate.original + current.original) % 3 == 0
                        if !odd {
                            found = true
                            used = current.count >= 2 && candidate.count >= 2 ? 2 : 1
                            break
                        }
                    } else if let rule = current.rule, let pairs = rule.pairs(opener: candidate.count, closer: current.count) {
                        found = true
                        used = pairs
                        break
                    }
                }
                opener = candidate.previous
            }
            closer = if found, let opener { match(opener: opener, closer: current, used: used) } else { current.next }
            if !found {
                if let previous = current.previous {
                    openersBottom[key] = previous
                } else {
                    openersBottom.removeValue(forKey: key)
                }
                if !current.canOpen {
                    remove(current)
                }
            }
        }
        while let current = top, current !== bottom {
            remove(current)
        }
    }

    mutating func match(opener: Run, closer: Run, used: Int) -> Run? {
        opener.count -= used
        closer.count -= used
        opener.piece.text.removeLast(used)
        closer.piece.text.removeLast(used)
        let content = collect(after: opener.piece, before: closer.piece)
        let node: CommonMark.Inline
        if let rule = closer.rule {
            node = rule.node(content, characters: used)
        } else {
            node = used == 1 ? .emphasis(content) : .strong(content)
        }
        _ = replace(after: opener.piece, before: closer.piece, with: node)
        var between = closer.previous
        while let run = between, run !== opener {
            between = run.previous
            remove(run)
        }
        if opener.count == 0 {
            remove(opener.piece)
            remove(opener)
        }
        if closer.count == 0 {
            let next = closer.next
            remove(closer.piece)
            remove(closer)
            return next
        }
        return closer
    }

    mutating func removeQuote(_ run: Run) {
        run.previous?.next = run.next
        if let next = run.next {
            next.previous = run.previous
        } else {
            quotes = run.previous
        }
    }

    mutating func processQuotes(bottom: Run?) {
        var openersBottom: [UInt8: Run] = [:]
        var closer = quotes
        while let current = closer, current.previous !== bottom {
            closer = current.previous
        }
        while let current = closer {
            closer = current.next
            guard current.canClose else { continue }
            let isSingle = current.character == UInt8(ascii: "'")
            var opener = current.previous
            while let candidate = opener, candidate !== bottom, candidate !== openersBottom[current.character] {
                if candidate.canOpen, candidate.character == current.character { break }
                opener = candidate.previous
            }
            if let candidate = opener, candidate === bottom || candidate === openersBottom[current.character] {
                opener = nil
            }
            current.piece.text = Array((isSingle ? "\u{2019}" : "\u{201D}").utf8)
            if let opener {
                opener.piece.text = Array((isSingle ? "\u{2018}" : "\u{201C}").utf8)
                var between = current.previous
                while let run = between, run !== opener {
                    between = run.previous
                    removeQuote(run)
                }
                removeQuote(opener)
                removeQuote(current)
            } else {
                openersBottom[current.character] = current.previous
                if !current.canOpen {
                    removeQuote(current)
                }
            }
        }
        while let current = quotes, current !== bottom {
            removeQuote(current)
        }
    }
}
