extension CommonMark.Parser {
    struct Small<Element> {
        var inline: InlineArray<8, Element>
        var heap: [Element] = []
        var isSpilled = false
        var stored = 0

        init(repeating filler: Element) {
            self.inline = InlineArray(repeating: filler)
        }
    }
}

extension CommonMark.Parser.Small {
    var count: Int { isSpilled ? heap.count : stored }

    var isEmpty: Bool { count == 0 }

    var last: Element? {
        let end = count
        return end == 0 ? nil : self[end &- 1]
    }

    subscript(index: Int) -> Element {
        get { isSpilled ? heap[index] : inline[index] }
        set {
            if isSpilled {
                heap[index] = newValue
            } else {
                inline[index] = newValue
            }
        }
    }

    mutating func append(_ element: Element) {
        if isSpilled {
            heap.append(element)
            return
        }
        if stored < inline.count {
            stored &+= 1
            self[stored &- 1] = element
            return
        }
        heap.reserveCapacity(2 * inline.count + 1)
        for index in indices {
            heap.append(self[index])
        }
        heap.append(element)
        isSpilled = true
    }

    mutating func truncate(to end: Int) {
        if isSpilled {
            while heap.count > end { _ = heap.popLast() }
        } else {
            stored = end
        }
    }

    var array: [Element] {
        if isSpilled {
            return heap
        }
        var result: [Element] = []
        result.reserveCapacity(stored)
        for index in indices {
            result.append(self[index])
        }
        return result
    }
}

extension CommonMark.Parser.Small {
    var indices: Range<Int> { CommonMark.Parser.Scan.range(0, count) }
}
