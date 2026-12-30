# commonmark

Markdown read as the CommonMark Spec 0.31.2 defines it, with points where extensions add syntax

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/commonmark", branch: "main")`
- `.product(name: "CommonMark", package: "commonmark")`
- `.product(name: "CommonMark Test Support", package: "commonmark")`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `CommonMark` (library)
- `CommonMark Test Support` (library)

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
- `CommonMark.Extension` (enum)
- `CommonMark.Extension.Content` (enum)
- `CommonMark.Extension.Delimiter` (protocol)
- `CommonMark.Extension.Line` (struct)
- `CommonMark.Extension.Match` (struct)
- `CommonMark.Extension.Paragraph` (enum)
- `CommonMark.Extension.Passage` (struct)
- `CommonMark.Extension.Place` (enum)
- `CommonMark.Extension.Start` (protocol)
- `CommonMark.Extent` (struct)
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
- `CommonMark.Located` (struct)
- `CommonMark.Node` (enum)
- `CommonMark.Parser` (struct)
- `CommonMark.Parser.Punctuation` (enum)

### CommonMark_Test_Support

- `CommonMark.Specification` (enum)
- `CommonMark.Specification.Example` (struct)
