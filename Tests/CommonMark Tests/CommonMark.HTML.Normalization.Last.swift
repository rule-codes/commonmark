import CommonMark
import WHATWG_HTML
import WHATWG_HTML_Tokenizer

extension CommonMark.HTML.Normalization {
    enum Last {
        case none
        case start
        case end
        case data
        case comment
    }
}
