extends RefCounted

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/world_fixture.gd")

var tree: SceneTree


## 256x128 world, rock floor rows 100-127 (plus an optional rock `ledge`), and a WordSystem on it.
func _ws(ledge := Rect2i()) -> WordSystem:
	var img := Fixture.image(256, 128)
	img.fill_rect(Rect2i(0, 100, 256, 28), Fixture.ROCK)
	img.fill_rect(ledge, Fixture.ROCK)
	var follow := Node2D.new()
	follow.position = Vector2(128, 64)
	var ws := WordSystem.new()
	ws.world = Fixture.make(tree, img, follow)
	tree.root.add_child(ws)
	return ws


func _no_links(w: Node2D) -> bool:
	return w.links == [null, null, null, null]


func test_aligned_words_snap() -> bool:
	var ws := _ws()
	var jump := Objects.add_word(ws, &"JUMP", Vector2(40, 84), &"r")
	var is_word := Objects.add_word(ws, &"IS", Vector2(57, 84), &"r")
	await Fixture.frames(tree, 30)
	if jump.links[Word.RIGHT] != is_word or is_word.links[Word.LEFT] != jump:
		return false
	Objects.add_word(ws, &"2", Vector2(74, 84), &"r")
	await Fixture.frames(tree, 30)
	return ws.rules.describe() == PackedStringArray(["JUMP IS 2"])


func test_non_grammatical_pair_stays_loose() -> bool:
	var ws := _ws()
	var jump := Objects.add_word(ws, &"JUMP", Vector2(40, 84), &"r")
	var door := Objects.add_word(ws, &"DOOR", Vector2(57, 84), &"r")
	await Fixture.frames(tree, 30)
	return _no_links(jump) and _no_links(door)


func test_vertical_stack_by_grammar() -> bool:
	var ws := _ws()
	var two := Objects.add_word(ws, &"2", Vector2(40, 84), &"r")
	var is_word := Objects.add_word(ws, &"IS", Vector2(41, 62), &"r")
	var jump := Objects.add_word(ws, &"JUMP", Vector2(120, 84), &"r")
	var door := Objects.add_word(ws, &"DOOR", Vector2(121, 62), &"r")
	await Fixture.frames(tree, 60)
	return is_word.links[Word.DOWN] == two and two.links[Word.UP] == is_word and _no_links(jump) and _no_links(door)


func test_glow() -> bool:
	var ws := _ws()
	var live: Array[Word] = [Objects.add_word(ws, &"JUMP", Vector2(40, 84), &"r"), Objects.add_word(ws, &"IS", Vector2(57, 84), &"r"),
			Objects.add_word(ws, &"2", Vector2(74, 84), &"r")]
	var dark: Array[Word] = [Objects.add_word(ws, &"UP", Vector2(120, 84), &"r"), Objects.add_word(ws, &"LIFT", Vector2(150, 84), &"r"),
			Objects.add_word(ws, &"IS", Vector2(167, 84), &"r"), Objects.add_word(ws, &"2", Vector2(184, 84), &"r")]
	await Fixture.frames(tree, 30)
	if dark[2].links[Word.LEFT] != dark[1] or dark[2].links[Word.RIGHT] != dark[3]:
		return false  # LIFT IS 2 must be snapped, so it is dark for being inert
	return live.all(func(w: Word) -> bool: return w.glowing) and not dark.any(func(w: Word) -> bool: return w.glowing)


func test_slot_holds_word() -> bool:
	var ws := _ws()
	Objects.add_fixed(ws, &"DOOR", Vector2(40, 40))
	Objects.add_fixed(ws, &"IS", Vector2(56, 40))
	var slot := Objects.add_slot(ws, Vector2(72, 40))
	var up := Objects.add_word(ws, &"UP", Vector2(73, 41), &"r")
	await Fixture.frames(tree, 60)
	return (slot.occupant == up and up.slot == slot and up.global_position.distance_to(slot.global_position) < 1.5
			and "DOOR IS UP" in ws.rules.describe())


func test_fixed_word_is_bedrock() -> bool:
	var ws := _ws()
	Objects.add_fixed(ws, &"IS", Vector2(40, 40))
	return ws.world.get_material_at(Vector2i(47, 43)) == &"bedrock"


func test_stretched_sentence_parses_same() -> bool:
	var ws := _ws()
	Objects.add_word(ws, &"JUMP", Vector2(40, 84), &"r")
	Objects.add_word(ws, &"IS", Vector2(57, 84), &"r")
	var two := Objects.add_word(ws, &"2", Vector2(74, 84), &"r")
	await Fixture.frames(tree, 30)
	if ws.rules.describe() != PackedStringArray(["JUMP IS 2"]):
		return false
	var emitted := [0]
	ws.rules_changed.connect(func(_t: RuleTable) -> void: emitted[0] += 1)
	# per unit mass: a plain 400 on a 320-mass word is 1.25 c/s and stretches nothing
	var rest_y := two.global_position.y
	two.apply_impulse(Vector2(0, -400) * two.get_mass())
	var stretch := 0.0
	for i in 30:
		await Fixture.frames(tree, 1)
		stretch = maxf(stretch, rest_y - two.global_position.y)
	# visibly stretched (about 2.6 cells), yet the links keep the reading
	return stretch > 2.0 and emitted[0] == 0 and ws.rules.describe() == PackedStringArray(["JUMP IS 2"])


## Review Focus 1. At 900 c/s (15 cells a tick) the word's centre is never within the snap
## tolerance of the slot at a tick boundary (76, then 91, against 80): only the swept test
## catches it. The sentence stands vertically above the slot so nothing blocks the flight.
func test_fast_word_snaps_into_slot() -> bool:
	var ws := _ws()
	Objects.add_fixed(ws, &"DOOR", Vector2(72, 8))
	Objects.add_fixed(ws, &"IS", Vector2(72, 24))
	var slot := Objects.add_slot(ws, Vector2(72, 40))
	var up := Objects.add_word(ws, &"UP", Vector2(8, 41), &"r")
	up.gravity_scale = 0.0
	await Fixture.frames(tree, 1)
	up.linear_velocity = Vector2(900, 0)
	for i in 10:
		await Fixture.frames(tree, 1)
		if slot.occupant == up:
			await Fixture.frames(tree, 30)
			return up.global_position.distance_to(slot.global_position) < 1.5 and "DOOR IS UP" in ws.rules.describe()
	return false


## Review Focus 2.
func test_room_placed_sentence_live_at_start() -> bool:
	var ws := _ws()
	for spec: Array in [[&"JUMP", 40, 40], [&"IS", 56, 40], [&"1", 72, 40], [&"NEED", 40, 56], [&"GROUND", 40, 72]]:
		Objects.add_fixed(ws, spec[0], Vector2(spec[1], spec[2]))
	await Fixture.frames(tree, 2)
	return (ws.rules.describe() == PackedStringArray(["JUMP IS 1", "JUMP NEED GROUND"])
			and ws.tiles().all(func(t: Node2D) -> bool: return t.glowing))


## Review Focus 4.
func test_square_block_links() -> bool:
	var ws := _ws()
	var jump := Objects.add_word(ws, &"JUMP", Vector2(40, 68), &"r")
	var is_top := Objects.add_word(ws, &"IS", Vector2(56, 68), &"r")
	var is_left := Objects.add_word(ws, &"IS", Vector2(40, 84), &"r")
	var two := Objects.add_word(ws, &"2", Vector2(56, 84), &"r")
	await Fixture.frames(tree, 30)
	var words: Array[Word] = [jump, is_top, is_left, two]
	var ends := 0
	for w in words:
		ends += 4 - w.links.count(null)
	if not (ends == 8 and jump.links[Word.RIGHT] == is_top and jump.links[Word.DOWN] == is_left
			and is_top.links[Word.DOWN] == two and is_left.links[Word.RIGHT] == two):
		return false
	var before := words.map(func(w: Word) -> Vector2: return w.global_position)
	await Fixture.frames(tree, 60)
	for i in words.size():
		if words[i].global_position.distance_to(before[i]) > 0.5:
			return false
	return true


## One tick's path (centre x 61 -> 76) passes the slot (centre 64, only by sweeping) and ends
## at the free DOWN end of a fixed JUMP above the row (centre x 76, close now). JUMP is
## processed first, so it links IS with no teleport; IS must then not also take the slot from
## its stale sweep, or two static welds 12 cells apart fight forever.
func test_one_path_never_snaps_twice() -> bool:
	var ws := _ws()
	var jump := Objects.add_fixed(ws, &"JUMP", Vector2(68, 24))
	var slot := Objects.add_slot(ws, Vector2(56, 40))
	var is_word := Objects.add_word(ws, &"IS", Vector2(8, 41), &"r")
	is_word.gravity_scale = 0.0
	await Fixture.frames(tree, 1)
	is_word.linear_velocity = Vector2(900, 0)
	await Fixture.frames(tree, 30)
	return (is_word.links[Word.UP] == jump and slot.occupant == null and is_word.slot == null
			and is_word.global_position.distance_to(jump.global_position + Vector2(0, 16)) < 1.5)


## A fast word flying up past the free end of a resting loose JUMP IS (on a ledge) snaps from
## its swept point and takes IS's velocity instead of keeping its own 900 c/s.
func test_fast_word_snaps_to_free_end() -> bool:
	var ws := _ws(Rect2i(30, 60, 42, 4))
	Objects.add_word(ws, &"JUMP", Vector2(40, 44), &"r")
	var is_word := Objects.add_word(ws, &"IS", Vector2(57, 44), &"r")
	await Fixture.frames(tree, 30)
	var two := Objects.add_word(ws, &"2", Vector2(74, 82), &"r")
	two.gravity_scale = 0.0
	await Fixture.frames(tree, 1)
	two.linear_velocity = Vector2(0, -900)
	for i in 10:
		await Fixture.frames(tree, 1)
		if is_word.links[Word.RIGHT] == two:
			return (two.linear_velocity.distance_to(is_word.linear_velocity) < 1.0
					and ws.rules.describe() == PackedStringArray(["JUMP IS 2"]))
	return false


## A slot between two anchored words is exactly as wide as a word (`C-01`'s `JUMP NEED _ GROUND`): one let go of 18 cells
## from it and thrown at it, within snap_skew of its middle, goes in, from below as from above; one farther off hits
## the words beside it.
func test_throw_fills_a_slot_between_words() -> bool:
	var ok := true
	for v: Vector2 in [Vector2(0, -460), Vector2(0, 460)]:
		for off: float in [-5.0, -2.7, -1.0, -0.02, 0.0, 0.3, 1.5, 2.7, 5.0]:
			var got: Array = await _throw_at_middle_slot(v, off, false)
			ok = _expect_in(got, absf(off) < 3.0, "thrown %s, %.2f off the middle" % [v, off]) and ok
	return ok


## With a loose word in the way it stays on its own side of that.
func test_throw_does_not_pass_a_word_before_the_slot() -> bool:
	return _expect_in(await _throw_at_middle_slot(Vector2(0, -460), 1.0, true), false, "thrown with a word between")


func _expect_in(got: Array, want: bool, what: String) -> bool:
	if got[0] != want:
		printerr("%s: %s, word at %s" % [what, "in" if got[0] else "not in", got[1]])
	return got[0] == want


## [is it in the slot, where is it] after a throw by `release`, as from the player's hands.
func _throw_at_middle_slot(v: Vector2, off: float, blocked: bool) -> Array:
	var ws := _ws(Rect2i(0, 0, 256, 20) if v.y < 0.0 else Rect2i())
	var y := 20 if v.y < 0.0 else 84
	Objects.add_fixed(ws, &"NEED", Vector2(84, y))
	var slot := Objects.add_slot(ws, Vector2(100, y))
	Objects.add_fixed(ws, &"GROUND", Vector2(116, y))
	var w := Objects.add_word(ws, &"NOT", Vector2(30, 84), &"r")
	await Fixture.frames(tree, 5)
	if blocked:
		var other := Objects.add_word(ws, &"DOOR", Vector2(100, y + 17), &"r")
		other.gravity_scale = 0.0
		await Fixture.frames(tree, 2)
	ws.release(ws.grab(w, false), Vector2(108 + off, y + 8 - signf(v.y) * (24 if blocked else 18)), v)
	await Fixture.frames(tree, 40)
	var got := [slot.occupant == w, w.get_body_position()]
	for child in tree.root.get_children():
		child.free()
	return got
