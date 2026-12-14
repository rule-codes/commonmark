extension CommonMark.Parser.Inlines {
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
