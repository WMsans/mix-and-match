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


## A jump straight up and back down, then right held from the landing: how far it walks in 7 frames.
func _walk_after_landing(player: Player) -> float:
	Input.action_press(&"jump")
	await Fixture.frames(tree, 3)
	Input.action_release(&"jump")
	var left := false
	for i in 90:
		await Fixture.frames(tree, 1)
		left = left or not player.is_on_floor()
		if left and player.is_on_floor():
			break
	var from := player.position
	Input.action_press(&"move_right")
	await Fixture.frames(tree, 7)
	Input.action_release(&"move_right")
	return player.position.x - from.x if left else 0.0


## A body underfoot pushes the player back up a little: that is no launch, so a directed jump is over.
func test_walks_after_a_directed_landing() -> bool:
	var ok := true
	for lines: Array[String] in [["JUMP IS 1", "JUMP IS UP"] as Array[String],
			["JUMP IS 1", "JUMP IS UP", "JUMP NEED GROUND"] as Array[String]]:
		for on: String in ["rock", "word", "crate"]:
			var player := await _stand(on, lines)
			ok = _within(await _walk_after_landing(player), 5.0, 14.0, "walked on a %s, %s" % [on, lines]) and ok
			ok = _c._expect(player._directed, false, "still in a directed jump on a " + on) and ok
			_clear()
	return ok


## The launch itself has no steering, off a body as off rock: right held from the press moves nothing before the apex.
func test_directed_launch_is_not_steered() -> bool:
	var ok := true
	for on: String in ["rock", "word", "crate"]:
		var player := await _stand(on, ["JUMP IS 1", "JUMP IS UP", "JUMP NEED GROUND"])
		var from := player.position
		Input.action_press(&"jump")
		Input.action_press(&"move_right")
		var ticks := 0
		for i in 40:
			await Fixture.frames(tree, 1)
			if i > 1 and player.velocity.y >= 0.0:
				break
			ticks += 1
		Input.action_release(&"jump")
		Input.action_release(&"move_right")
		ok = _within(player.position.x - from.x, -0.5, 3.0, "steered off a " + on) and ok
		ok = _c._expect(ticks > 15, true, "%d ticks to the apex off a %s" % [ticks, on]) and ok
		_clear()
	return ok


## A jump and a grab on the same tick: the rise waits out the pickup on the body, and is still a launch after it.
func test_jump_with_a_pickup_keeps_its_rise() -> bool:
	var rises := {}
	for on: String in ["rock", "crate"]:
		var player := await _stand(on, ["JUMP IS 1", "JUMP IS UP", "JUMP NEED GROUND"])
		player.words = _c.words
		Objects.add_word(_c.words, &"DOOR", Vector2(X - 8, TOP - 34), &"A")  # just over the head
		await Fixture.frames(tree, 2)
		Input.action_press(&"grab")
		rises[on] = await _rise(player, 1, 40)
		Input.action_release(&"grab")
		if not _c._expect(player.carried.size(), 1, "words picked up on " + on):
			return false
		_clear()
	return _within(rises.rock, 95.0, 106.0, "rise off rock") and _within(rises.crate, 95.0, 106.0, "rise off a crate")


## A jump pressed in a dash along the floor starts when the dash ends, on the floor: a launch, with its full rise.
func test_jump_out_of_a_dash_keeps_its_rise() -> bool:
	var player := await _stand("rock", ["DASH IS 1", "DASH IS LEFT", "JUMP IS 1", "JUMP IS UP"])
	player.teleport(Vector2(200, Crates.FLOOR_Y - 8))
	await Fixture.frames(tree, 5)
	Input.action_press(&"dash")
	await Fixture.frames(tree, 6)
	Input.action_release(&"dash")
	return _within(await _rise(player, 1, 40), 95.0, 106.0, "rise out of a dash")


## A held level launch slides off the body and flies on level: it has no speed along gravity, so the body it is still over
## for a few ticks must not read as a landing.
func test_level_launch_keeps_its_hold() -> bool:
	var ok := true
	for on: String in ["word", "crate"]:
		var player := await _stand(on, ["JUMP IS 1", "JUMP IS LEFT"])
		var from := player.position
		Input.action_press(&"jump")
		await Fixture.frames(tree, 14)
		Input.action_release(&"jump")
		ok = _within(from.x - player.position.x, 68.0, 73.0, "flew left off a " + on) and ok
		ok = _within(player.position.y - from.y, -1.0, 1.0, "fell in the hold off a " + on) and ok
		_clear()
	return ok


## A hold that lasts until the landing is over there too, though its time can end a hair above 0.
func test_walks_after_a_held_downward_jump() -> bool:
	var ok := true
	for on: String in ["word", "crate"]:
		var player := await _stand(on, ["JUMP IS 1", "JUMP IS DOWN"])
		Input.action_press(&"jump")
		await Fixture.frames(tree, 40)
		var from := player.position
		Input.action_press(&"move_right")
		await Fixture.frames(tree, 7)
		Input.action_release(&"move_right")
		Input.action_release(&"jump")
		ok = _within(player.position.x - from.x, 5.0, 14.0, "walked on a " + on) and ok
		_clear()
	return ok


## The same landing on the ceiling, under a body that falls up.
func test_walks_after_a_directed_landing_upside_down() -> bool:
	var ok := true
	for on: String in ["word", "crate"]:
		_c = Crates.new()
		_c.tree = tree
		_c._setup(func(img: Image) -> void: img.fill_rect(Rect2i(0, 0, Crates.W, 16), Fixture.ROCK), Vector2(X, 40))
		var body: PixelRigidBody
		if on == "word":
			body = Objects.add_word(_c.words, &"DOOR", Vector2(X - 8, 16), &"A")
		else:
			body = _c._crate(X - 12, 16, Vector2i(24, 16))
		var t := Fixture.table(["JUMP IS 1", "JUMP IS UP", "GRAVITY IS UP", "CRATE IS UP"])
		_c.objects.apply(t)
		_c.player.rules = t
		body.gravity_direction = Vector2.UP
		await Fixture.frames(tree, 20)
		ok = _within(_c.player.position.y, 38.0, 42.0, "stands under the " + on) and ok
		ok = _within(await _walk_after_landing(_c.player), 5.0, 14.0, "walked under a " + on) and ok
		_clear()
	return ok
