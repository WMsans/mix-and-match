class_name MapSentences
extends RefCounted
## The sentences of a room as the map lists them: complete ones (glowing exactly when they glow in the
## world) and incomplete ones, anchored runs with an empty slot, shown with _ in each gap.

## How far a neighbour's centre may sit from where it would be, along or across the reading axis.
const TOLERANCE := 4.0
const STEPS: Array[Vector2] = [Vector2(16, 0), Vector2(0, 8)]


## Entries {text, glow} whose first word lies in `rect` on a screen in `seen`: complete, then incomplete.
static func list(words: WordSystem, rect: Rect2i, seen: Dictionary, screen_size: Vector2i) -> Array:
	var out := []
	var tiles := words.tiles()
	var shown := func(at: Vector2) -> bool:
		var cell := Vector2i(at.floor())
		return rect.has_point(cell) and seen.has(Vector2i(floori(at.x / screen_size.x), floori(at.y / screen_size.y)))
	for s in words.rules.sentences:
		if shown.call(tiles[s.tiles[0]].global_position):
			out.append({text = s.text(), glow = s in words.rules.active})
	for e: Dictionary in incomplete(words, rect):
		if shown.call(e.at):
			out.append({text = e.text, glow = false})
	return out


## Runs in reading order holding at least one anchored word and one empty slot: {text, at (first centre)}.
## Only words and slots inside `area` (grown by a word) count; an empty `area` means the whole world.
static func incomplete(words: WordSystem, area := Rect2i()) -> Array:
	var near := Rect2(area.grow(16))
	var inside := func(p: Vector2) -> bool: return area.size == Vector2i.ZERO or near.has_point(p)
	var cells := []  # [centre, text or "_", anchored]
	for t in words.tiles():
		if inside.call(t.global_position):
			cells.append([t.global_position, String(t.text), t is FixedWord])
	for slot in words.slots():
		if slot.occupant == null and inside.call(slot.global_position):
			cells.append([slot.global_position, "_", false])
	var out := []
	for step in STEPS:
		for c: Array in cells:
			if _next(cells, c, -step) != null:
				continue  # not a run start
			var run: Array = [c]
			var n: Variant = _next(cells, c, step)
			while n != null and run.size() < cells.size():
				run.append(n)
				n = _next(cells, n, step)
			if run.any(func(x: Array) -> bool: return x[2]) and run.any(func(x: Array) -> bool: return x[1] == "_"):
				out.append({text = " ".join(run.map(func(x: Array) -> String: return x[1])), at = c[0]})
	return out


## ponytail: linear scan per step over one room's words; bucket them if a room ever holds hundreds.
static func _next(cells: Array, from: Array, step: Vector2) -> Variant:
	var want: Vector2 = from[0] + step
	for c: Array in cells:
		if c != from and absf(c[0].x - want.x) <= TOLERANCE and absf(c[0].y - want.y) <= TOLERANCE:
			return c
	return null
