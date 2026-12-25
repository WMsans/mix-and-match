# Square Words Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Words are 16x16 tiles whose text always fits.

**Architecture:** `RoomWord.SIZE` becomes the one tile size; every hard-coded 16x8 reads it. A `WordText` helper
asks an `AutoSizeLabel` once per text for the font size and caches it, so the existing immediate drawing (loose,
anchored, carried, glyph, editor) stays and all tiles look alike. Rooms move with the level tool.

**Tech Stack:** Godot 4.8, GDScript, AutoSizeText 3d5c9ed (MIT).

**Spec:** docs/superpowers/specs/2026-12-25-square-words-design.md

## Global Constraints
- Tile 16x16 cells; `GRAB_REACH` 20.0. Words of five or more letters: two even lines, longer half last (GRO/UND, NE/EDS or NEE/DS).
- Sentences keep their bottom edge. The working tree holds unrelated user changes: commit by path only.
- Run tests with `tests/run.sh [file...]`; expected `ALL TESTS PASSED`.

## Review Focus
- Every vocabulary word fits its tile on every line (Task 1 test over `LevelLoader.VOCABULARY`).
- Words stacked vertically link and stay 16 apart (Task 2, test_word_snap).
- A slot still takes a word thrown from its open side (Task 3, C-01 pull-one and C-02 put-back routes).
- Without a jump, C-01's floor is walkable both ways (Task 3, pull-one and one-in-hand routes).
- A save made before the change doesn't put words inside rock (Task 2, check the save's room check covers it).

### Task 1: Text that fits
**Files:** Create `addons/AutoSizeText/` (the label script, licence, readme), `addons/mm_level/word_text.gd`, `tests/test_word_text.gd`.
**Produces:** `WordText.lines(text: String) -> PackedStringArray`, `WordText.font_size(text: String, box: Vector2) -> int`, `WordText.draw(item: CanvasItem, rect: Rect2, text: String, color: Color)`.
- [ ] Failing tests: `lines("JUMP") == ["JUMP"]`, `lines("GROUND") == ["GRO", "UND"]`; for each vocabulary word every line's width <= 16 and lines x height <= 16 at `font_size`.
- [ ] Implement; run `tests/run.sh test_word_text.gd`; commit.

### Task 2: 16x16 everywhere in code
**Files:** Modify `addons/mm_level/{room_word,room_slot,room_object,level_session,level_loader,mockup}.gd`, `game/words/{word,word_slot,word_system}.gd`, `game/map/map_sentences.gd`, `game/player.gd`, affected tests.
**Produces:** `RoomWord.SIZE := Vector2i(16, 16)`, `Word.SIZE := RoomWord.SIZE`.
- [ ] Change the size tests first (vertical links 16 apart), see them fail, then replace the constants and draw through `WordText`.
- [ ] Update test coordinates that assumed 8-tall words. Behaviour assertions stay as strict.
- [ ] Whole suite passes except level and route tests; commit together with Task 3 so no commit has broken rooms.

### Task 3: Rooms
**Files:** `levels/rooms/*`, `levels/routes/C-01/*`, `docs/level-authoring.md`.
- [ ] Move words up: a single row by 8; in a stack, 8 / 16 / 24 from the bottom. C-03's upper row by 16, so the rows don't touch. Carve the 8 cells above each slot and loose word, and the same on its open side.
- [ ] C-01: Ground, NOT-row at y 129; Needs 113; Jump, Is, slot, One at 97. Open air under Is and slot. Floor: 45° ramp (112,163)-(146,129), plateau y 129 to the mound at x 191; `start` at (164,128).
- [ ] `level.gd -- play all` passes; look at a picture of each built room; whole suite; commit.

### Task 4: Design docs
- [ ] `16x8` -> `16x16`, word top `8c` -> `16c`, reach 16 -> 20 in the design docs; a list of planned rooms with openings under 16 cells in `02-world.md`; commit.
