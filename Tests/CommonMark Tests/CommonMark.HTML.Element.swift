import CommonMark
import WHATWG_HTML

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
