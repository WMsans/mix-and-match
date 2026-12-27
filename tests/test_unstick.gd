extends RefCounted
# The player's box and rock: no jump puts it in, and a box that solid matter does cover only goes where it could
# have gone while that was open.

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/world_fixture.gd")

const FLOOR := 200  # top row of the rock floor
const KEYS: Array[StringName] = [&"jump", &"grab", &"move_down", &"move_right", &"dash"]
const RULES := {
	"JUMP IS 1": ["JUMP IS 1"], "JUMP IS UP": ["JUMP IS 1", "JUMP IS UP"], "JUMP IS 2": ["JUMP IS 2"],
}

var tree: SceneTree
var world: PixelWorld
var player: Player


## 256x256: a rock floor from FLOOR down and what `paint` draws; the player at `at`, COYOTE IS 1 and `lines` standing.
func _setup(paint: Callable, at: Vector2, lines: Array) -> void:
	var img := Fixture.image(256, 256)
	img.fill_rect(Rect2i(0, FLOOR, 256, 256 - FLOOR), Fixture.ROCK)
	paint.call(img)
	player = Fixture.player()
	player.position = at
	world = Fixture.make(tree, img, player)
	var words := WordSystem.new()
	words.world = world
	tree.root.add_child(words)
	player.words = words
	var all: Array[String] = ["GRAVITY IS DOWN", "COYOTE IS 1", "JUMP NEED GROUND"]
	all.append_array(lines)
	player.rules = Fixture.table(all)


func _clear() -> void:
	for k in KEYS:
		Input.action_release(k)
	for child in tree.root.get_children():
		child.free()


func _solids() -> int:
	return world.scan_boxes([player.global_position], [Vector2(player.body_size)]).solid[0]


## Presses `at` ([tick, action, ticks held]) over `ticks` ticks; what went wrong first, "" when nothing: a tick that
## ends with rock in the box, or a box that got over `roof`.
func _play(at: Array, ticks: int, roof: int) -> String:
	for i in ticks:
		for p: Array in at:
			if i == p[0]:
				Input.action_press(p[1])
			elif i == p[0] + p[2]:
				Input.action_release(p[1])
		await Fixture.frames(tree, 1)
		if player.position.y < roof:
			return "tick %d: over the roof, y %.1f" % [i, player.position.y]
		if _solids() > 0:
			return "tick %d: %d cells of rock in the box, y %.2f" % [i, _solids(), player.position.y]
	return ""


func _report(bad: Array) -> bool:
	if not bad.is_empty():
		printerr("%d failed, e.g. %s" % [bad.size(), bad.slice(0, 3)])
	return bad.is_empty()


## Off a loose word, under a roof `gap` over the head: the head stops the jump on the tick it starts, so the word counts as
## floor once more and COYOTE runs; grab holds the player still, and the jump pressed meanwhile fires as it ends.
func _off_a_word(rules: String, carry := false, ducked := false) -> bool:
	var bad := []
	for gap: int in [0, 1, 2, 3, 5, 8]:
		for thick: int in [2, 7, 30]:
			for grab_at: int in [2, 3, 4]:
				var tall := 9 if ducked else 16
				var roof := FLOOR - 16 - tall - gap
				await _setup(func(img: Image) -> void: img.fill_rect(Rect2i(0, roof - thick, 256, thick), Fixture.ROCK),
						Vector2(128, FLOOR - 16 - 8), RULES[rules])
				Objects.add_word(player.words, &"ICE", Vector2(120, FLOOR - 16), &"A")
				Objects.add_word(player.words, &"SAND", Vector2(139, FLOOR - 16), &"A")
				if carry:
					var held := Objects.add_word(player.words, &"WATER", Vector2(200, FLOOR - 16), &"A")
					await Fixture.frames(tree, 2)
					player.carried = player.words.grab(held, true)
				if ducked:
					player._duck()
				player.respawn(Vector2(128, FLOOR - 16 + 8 - tall / 2.0))  # feet on the word: it takes a standing box
				if ducked:
					Input.action_press(&"move_down")
				await Fixture.frames(tree, 12)
				var got := await _play([[0, &"jump", 2], [grab_at, &"grab", 2], [grab_at + 5, &"jump", 6], [grab_at + 20, &"jump", 6]],
						50, roof)
				if got != "":
					bad.append("gap %d, %d thick, grab at %d: %s" % [gap, thick, grab_at, got])
				_clear()
	return _report(bad)


func test_jump_off_a_word_under_a_roof() -> bool:
	return await _off_a_word("JUMP IS 1")


func test_jump_up_off_a_word_under_a_roof() -> bool:
	return await _off_a_word("JUMP IS UP")


func test_two_jumps_off_a_word_under_a_roof() -> bool:
	return await _off_a_word("JUMP IS 2")


func test_jump_off_a_word_with_one_in_hand() -> bool:
	return await _off_a_word("JUMP IS 1", true)


func test_jump_off_a_word_ducked() -> bool:
	return await _off_a_word("JUMP IS 1", false, true)


## The same without a word: off a ledge, a jump in COYOTE's time with the head just under a roof.
func test_coyote_jump_under_a_roof() -> bool:
	var bad := []
	for rules: String in RULES:
		for gap: int in [0, 1, 2, 3, 5, 8]:
			for thick: int in [2, 7, 30]:
				for wait: int in [0, 3, 7]:
					var roof := 150 - 16 - gap
					await _setup(func(img: Image) -> void:
						img.fill_rect(Rect2i(0, 150, 100, 50), Fixture.ROCK)
						img.fill_rect(Rect2i(0, roof - thick, 256, thick), Fixture.ROCK), Vector2(90, 142), RULES[rules])
					await Fixture.frames(tree, 5)
					Input.action_press(&"move_right")
					for i in 40:
						await Fixture.frames(tree, 1)
						if not player.is_on_floor():
							break
					var got := await _play([[wait, &"jump", 10]], 40, roof)
					if got != "":
						bad.append("%s, gap %d, %d thick, %d ticks late: %s" % [rules, gap, thick, wait, got])
					_clear()
	return _report(bad)


## The rooms are measured with these: a jump in COYOTE's time at a run walks its first tick level (49 cells, not 53), and
## one straight up rises at once.
func test_coyote_jumps_keep_their_height() -> bool:
	var ok := true
	for rules: String in ["JUMP IS 1", "JUMP IS UP"]:
		await _setup(func(img: Image) -> void: img.fill_rect(Rect2i(0, 150, 100, 50), Fixture.ROCK), Vector2(90, 142), RULES[rules])
		await Fixture.frames(tree, 5)
		Input.action_press(&"move_right")
		for i in 40:
			await Fixture.frames(tree, 1)
			if not player.is_on_floor():
				break
		await Fixture.frames(tree, 3)
		var from := player.position.y
		var top := from
		Input.action_press(&"jump")
		for i in 40:
			await Fixture.frames(tree, 1)
			top = minf(top, player.position.y)
		_clear()
		var want := 48.8 if rules == "JUMP IS 1" else 102.0
		if absf(from - top - want) > 1.0:
			printerr("%s: %.2f high" % [rules, from - top])
			ok = false
	return ok


# --- covered by solid matter

## Ducking moves the box's centre, not its feet.
func _feet() -> Vector2:
	return player.position + Vector2(0, player.body_size.y / 2.0)


func _still(ticks := 30) -> bool:
	var at := _feet()
	for i in ticks:
		await Fixture.frames(tree, 1)
		if not _feet().is_equal_approx(at):
			printerr("moved from %s to %s" % [at, _feet()])
			return false
	return true


## Rock painted over a player in the open: on top of it at once.
func test_covered_in_the_open_comes_out_on_top() -> bool:
	await _setup(func(_img: Image) -> void: pass, Vector2(128, FLOOR - 8), [])
	await Fixture.frames(tree, 10)
	world.fill_rect(Rect2i(100, FLOOR - 30, 56, 30), &"rock")
	await Fixture.frames(tree, 20)
	return _solids() == 0 and player.is_on_floor() and absf(player.position.y - (FLOOR - 38)) <= 0.5


## The same under a slab: out to the nearer side where that is open, and never up through the slab.
func test_covered_under_a_slab() -> bool:
	await _setup(func(img: Image) -> void: img.fill_rect(Rect2i(0, FLOOR - 32, 256, 4), Fixture.ROCK), Vector2(128, FLOOR - 8), [])
	await Fixture.frames(tree, 10)
	world.fill_rect(Rect2i(108, FLOOR - 28, 28, 28), &"rock")
	await Fixture.frames(tree, 20)
	return _solids() == 0 and player.is_on_floor() and absf(player.position.x - 140) < 1.0 and player.position.y > FLOOR - 28


## No way out: the player stays where they are, without a tremble and whatever they press, and a respawn frees them.
func test_no_way_out_stays_and_respawns() -> bool:
	await _setup(func(img: Image) -> void: img.fill_rect(Rect2i(0, FLOOR - 32, 256, 4), Fixture.ROCK), Vector2(128, FLOOR - 8), RULES["JUMP IS UP"])
	await Fixture.frames(tree, 10)
	world.fill_rect(Rect2i(60, FLOOR - 28, 136, 28), &"rock")
	await Fixture.frames(tree, 2)
	var still := await _still()
	for k in KEYS:
		Input.action_press(k)
		still = await _still(6) and still
		Input.action_release(k)
	player.respawn(Vector2(30, FLOOR))
	await Fixture.frames(tree, 10)
	return still and _solids() == 0 and player.is_on_floor() and absf(player.position.x - 30) < 1.0


## A player swimming `deep` as WATER IS SOLID comes to stand. With a slab over the pool they are held under it, and swim
## again once the water is water.
func _freeze_pool(slab: bool) -> bool:
	await _setup(func(img: Image) -> void:
		img.fill_rect(Rect2i(0, 100, 60, 100), Fixture.ROCK)
		img.fill_rect(Rect2i(196, 100, 60, 100), Fixture.ROCK)
		img.fill_rect(Rect2i(60, 120, 136, 80), Fixture.WATER)
		if slab:
			img.fill_rect(Rect2i(60, 114, 136, 4), Fixture.ROCK), Vector2(128, 160), [])
	await Fixture.frames(tree, 6)
	var in_water := player.is_in_liquid()
	world.set_matter_rules({&"water": {solid = true}})
	await Fixture.frames(tree, 20)
	if not slab:
		return in_water and _solids() == 0 and player.is_on_floor() and player.position.y < 121.0
	var held := player.position.y > 118.0 and await _still()
	world.set_matter_rules({})
	await Fixture.frames(tree, 10)
	return in_water and held and _solids() == 0 and player.position.y > 118.0


func test_water_turned_solid_lifts_to_its_top() -> bool:
	return await _freeze_pool(false)


func test_water_turned_solid_under_a_slab() -> bool:
	return await _freeze_pool(true)


## Sand poured over the player is knocked out of the box, and as it turns solid they come out on top of it.
func test_sand_over_the_player() -> bool:
	await _setup(func(_img: Image) -> void: pass, Vector2(128, FLOOR - 8), [])
	await Fixture.frames(tree, 10)
	world.fill_rect(Rect2i(108, FLOOR - 40, 40, 40), &"sand")
	await Fixture.frames(tree, 20)
	var there := world.get_material_at(Vector2i(128, FLOOR - 1)) != &"" and _solids() == 0
	world.fill_rect(Rect2i(108, FLOOR - 40, 40, 40), &"sand")
	world.set_matter_rules({&"sand": {solid = true}})
	await Fixture.frames(tree, 20)
	return there and _solids() == 0 and player.is_on_floor() and player.position.y < FLOOR - 38


## Shoved into a wall by whatever means: back to where they were, not to its top 20 cells up.
func test_shoved_into_rock_goes_back() -> bool:
	await _setup(func(img: Image) -> void: img.fill_rect(Rect2i(140, FLOOR - 20, 60, 20), Fixture.ROCK), Vector2(130, FLOOR - 8), [])
	await Fixture.frames(tree, 10)
	player.teleport(Vector2(142, FLOOR - 8))
	await Fixture.frames(tree, 10)
	return _solids() == 0 and absf(player.position.x - 130) < 1.0 and absf(player.position.y - (FLOOR - 8)) < 1.0


## Put into solid matter by a respawn there is no earlier place: up to the nearest free one.
func test_respawn_in_solid_comes_out() -> bool:
	await _setup(func(img: Image) -> void: img.fill_rect(Rect2i(140, FLOOR - 40, 60, 40), Fixture.ROCK), Vector2(100, FLOOR - 8), [])
	await Fixture.frames(tree, 10)
	player.respawn(Vector2(170, FLOOR))
	await Fixture.frames(tree, 10)
	return _solids() == 0 and absf(player.position.x - 170) < 1.0 and absf(player.position.y - (FLOOR - 48)) <= 0.5


## A one-way (drop) grate over the player is a wall to a body going up, so solid matter doesn't lift them through it either.
func test_never_through_a_one_way_grate() -> bool:
	await _setup(func(_img: Image) -> void: pass, Vector2(128, FLOOR - 8), [])
	world.add_static_box(Rect2i(0, FLOOR - 26, 256, 4), Vector2i(0, 1))
	await Fixture.frames(tree, 10)
	world.fill_rect(Rect2i(60, FLOOR - 22, 136, 22), &"rock")
	await Fixture.frames(tree, 10)
	return player.position.y > FLOOR - 24
