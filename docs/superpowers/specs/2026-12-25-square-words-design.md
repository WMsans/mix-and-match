# Square word tiles with auto-sized text

Status: approved 2026-12-25.

## Intent
Words become square tiles like Baba Is You's, and every word's text fits its tile. Sentences should
read at a glance and stack evenly in both directions.

## Goals
- Loose words, anchored words, slots and home glyphs are 16x16 cells, in the game and the level editor.
- Text is sized by the [AutoSizeText](https://github.com/SpielmannSpiel/AutoSizeText) add-on (MIT), on
  every word tile: loose, anchored, carried, home glyph, editor.
- C-01 to C-05 can still be finished: their recorded routes pass.

Non-goals: redesigning unbuilt rooms; new word art; resizing text on doors, lifts and other objects.
Anti-goals: a sentence nobody can reach; a text that is clipped or split unevenly (GROUN/D).

## Approaches
- **16x16 (picked):** same width as before and the size of a crate. The rooms' words must move.
- **8x8:** the rooms barely change, but GRAVITY would need a size 1 font.
- **Draw the text ourselves with a fitted font size:** less code, but the add-on was asked for.

## Design
1. **Size.** One tile size, 16x16. Neighbours sit 16 cells apart in both directions; snapping, carrying,
   throwing, homing, validation, mockups and the map's sentence list follow it.
2. **Text.** The add-on goes into `addons/AutoSizeText` with its licence. It fits by line count and breaks
   a long word at an uneven place, so words of five or more letters are first split into two even
   lines (GRO/UND, NEE/DS). The label needs wrapping and clipping set before its size, or it grows to
   its text. It may be laid out larger and scaled down for finer font steps.
3. **Grab reach** goes from 16 to 20 cells: a tile standing on the same edge has its centre 4 cells higher.
4. **Rooms.** All nine rooms with words: each sentence keeps its bottom edge and grows upward into
   the rock. C-01's three-row crossing is rearranged so the `1` stays in standing reach.
5. **Checks.** Tests updated; the level check and the routes of C-01 to C-05 rerun.
6. **Design docs.** The word size is updated, and the planned rooms a 16-tall word breaks (the
   14-cell throw slits of the north-west) are listed, not redesigned.

## Left to the builder
Font limits, how the labels are attached, and C-01's exact arrangement.
