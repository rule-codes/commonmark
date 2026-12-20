public import Cardinal

public import WHATWG_HTML

extension CommonMark.HTML.Element {
    public enum Heading: Sendable, Hashable {
        case h1(WHATWG.HTML.H1.Element)
        case h2(WHATWG.HTML.H2.Element)
        case h3(WHATWG.HTML.H3.Element)
        case h4(WHATWG.HTML.H4.Element)
        case h5(WHATWG.HTML.H5.Element)
        case h6(WHATWG.HTML.H6.Element)
    }
}

extension CommonMark.HTML.Element.Heading {
    public init(level: Cardinal) {
        switch level.rawValue {
        case ...1: self = .h1(.init())
        case 2: self = .h2(.init())
        case 3: self = .h3(.init())
        case 4: self = .h4(.init())
        case 5: self = .h5(.init())
        default: self = .h6(.init())
        }
    }

    public var level: Cardinal {
        switch self {
        case .h1: 1
        case .h2: 2
        case .h3: 3
        case .h4: 4
        case .h5: 5
        case .h6: 6
        }
    }
}
