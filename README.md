# commonmark

Markdown read as the CommonMark Spec 0.31.2 defines it, with points where extensions add syntax

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/commonmark", branch: "main")`
- `.product(name: "CommonMark", package: "commonmark")`

## Products

- `CommonMark` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### CommonMark

- `CommonMark` (enum)
- `CommonMark.Block` (enum)
- `CommonMark.Block.Code` (struct)
- `CommonMark.Block.Extension` (protocol)
- `CommonMark.Block.Heading` (struct)
- `CommonMark.Block.List` (struct)
- `CommonMark.Block.List.Item` (struct)
- `CommonMark.Block.List.Kind` (enum)
- `CommonMark.Document` (struct)
- `CommonMark.HTML` (enum)
- `CommonMark.HTML.Element` (enum)
- `CommonMark.HTML.Element.Heading` (enum)
- `CommonMark.HTML.Fragment` (struct)
- `CommonMark.HTML.Fragment.Item` (enum)
- `CommonMark.HTML.Node` (enum)
- `CommonMark.Inline` (enum)
- `CommonMark.Inline.Extension` (protocol)
- `CommonMark.Inline.Image` (struct)
- `CommonMark.Inline.Link` (struct)
- `CommonMark.Node` (enum)
- `CommonMark.Parser` (struct)
- `CommonMark.Parser.Block` (protocol)
- `CommonMark.Parser.Container` (struct)
- `CommonMark.Parser.Container.Kind` (enum)
- `CommonMark.Parser.Continuation` (enum)
- `CommonMark.Parser.Delimiter` (protocol)
- `CommonMark.Parser.Line` (struct)
- `CommonMark.Parser.Line.Unit` (enum)
- `CommonMark.Parser.Opening` (struct)
- `CommonMark.Parser.Punctuation` (enum)
- `CommonMark.Parser.Start` (protocol)
