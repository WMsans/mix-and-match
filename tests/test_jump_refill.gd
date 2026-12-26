extends RefCounted
# A jump off a loose body: the body is still floor on the tick after take-off (Box2D's contacts are those from
# before the step), and that must not refill the button that jumped. The arena is test_crates.gd's.

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/world_fixture.gd")
const Crates := preload("res://tests/test_crates.gd")

const X := 100
const TOP := Crates.FLOOR_Y - 16

var tree: SceneTree
var _c: Crates


## The player standing on a loose word, a crate or a rock block, each 16 high, with `lines` as rules.
func _stand(on: String, lines: Array[String]) -> Player:
	_c = Crates.new()
	_c.tree = tree
	var block := Rect2i(X - 12, TOP, 24, 16)
	_c._setup(func(img: Image) -> void:
		if on == "rock":
			img.fill_rect(block, Fixture.ROCK), Vector2(X, TOP - 8))
	if on == "word":
		Objects.add_word(_c.words, &"DOOR", Vector2(X - 8, TOP), &"A")
	elif on == "crate":
		_c._crate(block.position.x, block.position.y, block.size)
	_c._rules(lines)
	await Fixture.frames(tree, 20)
	return _c.player


## Frees the arena, for the next one of the same test.
func _clear() -> void:
	for child in tree.root.get_children():
		child.free()


## Presses `action` `presses` times, `apart` frames held and 2 let go; returns the highest rise in 90 frames.
func _rise(player: Player, presses: int, apart := 14, action := &"jump") -> float:
	var from := player.position.y
	var top := from
	for i in 90:
		var press := i / (apart + 2)
		if press < presses and i % (apart + 2) == 0:
			Input.action_press(action)
		elif press >= presses or i % (apart + 2) == apart:
			Input.action_release(action)
		await Fixture.frames(tree, 1)
		top = minf(top, player.position.y)
	Input.action_release(action)
	return from - top


func _within(actual: float, from: float, to: float, what: String) -> bool:
	return _c._expect(actual >= from and actual <= to, true, "%s: %.1f, expected %.0f..%.0f" % [what, actual, from, to])


func _rises(lines: Array[String], presses: int, from: float, to: float, action := &"jump") -> bool:
	var ok := true
	for on: String in ["rock", "word", "crate"]:
		for apart: int in [1, 6, 14]:
			var player := await _stand(on, lines)
			var rise := await _rise(player, presses, apart, action)
			if apart == 14:  # a full first hold; the short ones only must not go higher
				ok = _within(rise, from, to, "%s off a %s" % [lines, on]) and ok
			else:
				ok = _within(rise, 0.0, to, "%s off a %s, %d frames held" % [lines, on, apart]) and ok
			_clear()
	return ok


func test_one_charge_is_one_jump() -> bool:
	return await _rises(["JUMP IS 1", "JUMP NEED GROUND"], 2, 50.0, 57.0)


func test_one_charge_up_is_one_jump() -> bool:
	return await _rises(["JUMP IS 1", "JUMP IS UP", "JUMP NEED GROUND"], 2, 97.0, 104.0)


## The third press finds no charge.
func test_two_charges_are_two_jumps() -> bool:
	return await _rises(["JUMP IS 2", "JUMP NEED GROUND"], 3, 95.0, 109.0)


## The dash button jumping has the same charge rule.
func test_dash_button_that_jumps() -> bool:
	return await _rises(["DASH IS 1", "DASH IS JUMP", "DASH NEED GROUND"], 2, 50.0, 57.0, &"dash")


func test_dash_up_is_one_dash() -> bool:
	var tops := {}
	for on: String in ["rock", "word", "crate"]:
		var player := await _stand(on, ["DASH IS 1", "DASH IS UP", "DASH NEED GROUND"])
		tops[on] = await _rise(player, 4, 14, &"dash")
		_clear()
	return (_within(tops.word, tops.rock - 3.0, tops.rock + 3.0, "dashes up off a word")
		and _within(tops.crate, tops.rock - 3.0, tops.rock + 3.0, "dashes up off a crate"))


## Landing back on the body refills, also for a press buffered just before the landing.
func test_landing_on_it_refills() -> bool:
	var ok := true
	for on: String in ["word", "crate"]:
		var player := await _stand(on, ["JUMP IS 1", "JUMP NEED GROUND"])
		var from := player.position.y
		await _rise(player, 1)
		ok = _c._expect(player.is_on_floor() and absf(player.position.y - from) < 2.0, true, "back on the " + on) and ok
		ok = _c._expect(player.jump_state.charges, 1, "charges back on the " + on) and ok
		ok = _within(await _rise(player, 1), 50.0, 57.0, "the next jump off the " + on) and ok
		_clear()
		player = await _stand(on, ["JUMP IS 1", "JUMP NEED GROUND"])
		Input.action_press(&"jump")
		var hops := 0
		var rising := false
		for i in 180:
			await Fixture.frames(tree, 1)
			if player.velocity.y < -200.0 and not rising:
				hops += 1
			rising = player.velocity.y < -200.0
			if player.velocity.y > 0.0 and player.position.y > from - 8.0:
				Input.action_release(&"jump")
				await Fixture.frames(tree, 1)
				Input.action_press(&"jump")
		Input.action_release(&"jump")
		ok = _c._expect(hops >= 3, true, "%d hops in a row on the %s" % [hops, on]) and ok
		_clear()
	return ok


## No NEED refills constantly: every press jumps, the one right after take-off too.
func test_no_need_still_flies() -> bool:
	var player := await _stand("word", ["JUMP IS 1"])
	return _within(await _rise(player, 5, 6), 90.0, 300.0, "five presses without a NEED")
