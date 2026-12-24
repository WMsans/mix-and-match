extends RefCounted

# Input helpers: a chain is one run; `_texts` flattens rows into the tile list.


func _parse(texts: Array, right: Array, down: Array) -> Array[Sentence]:
	var t: Array[StringName] = []
	for w in texts:
		t.append(StringName(w))
	return RuleParser.parse(t, PackedInt32Array(right), PackedInt32Array(down))


## One run of `words`, linked by `right` (or by `down` when vertical).
func _chain(words: Array, vertical := false) -> Array[Sentence]:
	var next: Array = []
	for i in words.size():
		next.append(i + 1 if i < words.size() - 1 else -1)
	var none: Array = []
	none.resize(words.size())
	none.fill(-1)
	return _parse(words, none if vertical else next, next if vertical else none)


func _texts(sentences: Array[Sentence]) -> Array:
	return sentences.map(func(s: Sentence) -> String: return s.text())


func test_simple_sentence() -> bool:
	var s := _chain(["JUMP", "IS", "2"])
	if s.size() != 1 or s[0].text() != "JUMP IS 2" or not s[0].live or s[0].tiles != PackedInt32Array([0, 1, 2]):
		printerr("simple: ", _texts(s))
		return false
	return s[0].key() == "JUMP IS 2" and not s[0].negated and s[0].value == &"2"


func test_vertical_sentence() -> bool:
	var s := _chain(["JUMP", "IS", "2"], true)
	return _texts(s) == ["JUMP IS 2"] and s[0].tiles == PackedInt32Array([0, 1, 2])


func test_crossing() -> bool:
	var s := _parse(["JUMP", "IS", "1", "NEEDS", "GROUND"], [1, 2, -1, -1, -1], [3, -1, -1, 4, -1])
	if _texts(s) != ["JUMP IS 1", "JUMP NEEDS GROUND"]:
		printerr("crossing: ", _texts(s))
		return false
	return s[0].tiles.has(0) and s[1].tiles.has(0) and s[0].live and s[1].live


func test_overlapping() -> bool:
	var s := _chain(["JUMP", "IS", "DASH", "IS", "2"])
	if _texts(s) != ["JUMP IS DASH", "DASH IS 2"]:
		printerr("overlap: ", _texts(s))
		return false
	return s[1].tiles == PackedInt32Array([2, 3, 4])


func test_not() -> bool:
	var s := _chain(["JUMP", "IS", "NOT", "1"])
	if s.size() != 1:
		printerr("not: ", _texts(s))
		return false
	return (s[0].text() == "JUMP IS NOT 1" and s[0].negated and s[0].value == &"1"
		and s[0].tiles.size() == 4 and s[0].key() == "JUMP IS 1")


func test_inert_is_valid_not_live() -> bool:
	var s := _chain(["LIFT", "IS", "2"])
	return s.size() == 1 and not s[0].live


func test_bad_shape_ignored() -> bool:
	return _chain(["IS", "JUMP", "2"]).is_empty()


func test_unlinked_words() -> bool:
	var none := [-1, -1, -1]
	return _parse(["JUMP", "IS", "2"], none, none).is_empty()


func test_order_horizontal_before_vertical_by_start() -> bool:
	# tile 0 starts a horizontal and a vertical run; the horizontal one is listed first.
	var s := _parse(["JUMP", "IS", "1", "NEEDS", "GROUND"], [1, 2, -1, -1, -1], [3, -1, -1, 4, -1])
	return s[0].tiles == PackedInt32Array([0, 1, 2]) and s[1].tiles == PackedInt32Array([0, 3, 4])


func test_unlinked_tile_breaks_run() -> bool:
	# JUMP IS _ 2: the 2 is not linked, so no sentence.
	return _parse(["JUMP", "IS", "2"], [1, -1, -1], [-1, -1, -1]).is_empty()


func test_mechanic_is_itself_is_live() -> bool:
	var s := _chain(["COYOTE", "IS", "COYOTE"])
	return s.size() == 1 and s[0].live
