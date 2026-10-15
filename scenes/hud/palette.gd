class_name Palette
extends RefCounted
## HUD colours: panels and buttons look like the pages of an old book; text on them is ink.
## Text drawn straight over the map (the clock, messages) stays light with a dark outline.

const PAPER := Color("e9dcbf")
## Buttons and item cells: a shade deeper than the page.
const PAPER_DEEP := Color("dccaa3")
const PAPER_PRESSED := Color("c9b285")
const PAPER_HOVER := Color("e3d3b0")
const BORDER := Color("8b6f4b")
const INK := Color("3a2a1c")
const INK_SOFT := Color("6e5b44")
## Headings on paper.
const TITLE := Color("7a3a16")
const GOOD := Color("3f6a2c")
const BAD := Color("a03a24")
## Real-world notes in the codex.
const NOTE := Color("2f5a7a")
## The selected item, and cells a dragged thing fits into.
const SELECTED := Color("f6e39a")
const FITS := Color("b7d48c")
