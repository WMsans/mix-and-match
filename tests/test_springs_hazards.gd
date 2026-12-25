extends RefCounted
# Springs emit their matter at their rate; grates stop the player, words and dashes and pass matter.

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/world_fixture.gd")
const Levels := preload("res://tests/level_fixture.gd")
const MAIN := preload("res://game/main.tscn")

const W := 320
const H := 256
const FLOOR_Y := 232
## A two-way grate wall standing on the floor, its left face at x 120.
const WALL := Rect2i(120, FLOOR_Y - 40, 4, 40)

var tree: SceneTree
var world: PixelWorld
var objects: ObjectSystem
var words: WordSystem
var player: Player


## W x H arena with a rock floor from FLOOR_Y down. Sets `world`, `words`, `objects`, and `player`
## (centred at `player_at`) when `player_at` isn't zero.
func _setup(player_at := Vector2.ZERO) -> void:
	var img := Fixture.image(W, H)
	img.fill_rect(Rect2i(0, FLOOR_Y, W, H - FLOOR_Y), Fixture.ROCK)
	player = Fixture.player() if player_at != Vector2.ZERO else null
	var follow: Node2D = player if player else Node2D.new()
	follow.position = player_at if player else Vector2(W / 2.0, H / 2.0)
	world = Fixture.make(tree, img, follow)
	words = WordSystem.new()
	words.world = world
	tree.root.add_child(words)
	objects = ObjectSystem.new()
	objects.world = world
	objects.words = words
	objects.player = player
	tree.root.add_child(objects)
	if player:
		player.objects = objects
		player.words = words


func _rules(lines: Array[String]) -> void:
	var all := lines.duplicate()
	all.append("GRAVITY IS DOWN")
	var t := Fixture.table(all)
	world.set_matter_rules(MatterRules.build(t).materials.merged(ObjectRules.build(t).cell_rules()))
	objects.apply(t)
	if player:
		player.rules = t


func _count(rect: Rect2i, mat: StringName) -> int:
	var n := 0
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if world.get_material_at(Vector2i(x, y)) == mat:
				n += 1
	return n


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


## Water cells near the floor after `frames` frames of a spring of `rate` just above it.
func _emitted(rate: float, frames := 60) -> int:
	_setup()
	_rules([])
	Objects.add_spring(objects, Vector2i(160, FLOOR_Y - 4), &"water", rate, &"A")
	await Fixture.frames(tree, frames)
	return _count(Rect2i(0, FLOOR_Y - 40, W, 40), &"water")


## The non-air matter on the spring's cell right after each of `frames` ticks (read after ObjectSystem's tick,
## before the cell sim moves it).
func _watch_spring(spring: RoomSpring, frames: int) -> Array[StringName]:
	var seen: Array[StringName] = []
	var read := func() -> void:
		var m := world.get_material_at(spring.cell)
		if m != &"air":
			seen.append(m)
	world.bodies_stepped.connect(read)
	await Fixture.frames(tree, frames)
	world.bodies_stepped.disconnect(read)
	return seen


func test_spring_rate() -> bool:
	var fast := await _emitted(60.0)
	for child: Node in tree.root.get_children():
		child.free()
	var slow := await _emitted(6.0)
	for child: Node in tree.root.get_children():
		child.free()
	var gush := await _emitted(120.0)
	return (_expect(absi(fast - 60) <= 2, true, "rate 60 made %d" % fast)
		and _expect(absi(slow - 6) <= 1, true, "rate 6 made %d" % slow)
		and _expect(absi(gush - 120) <= 6, true, "rate 120 made %d" % gush))


func test_spring_waits_when_blocked() -> bool:
	_setup()
	_rules([])
	var cell := Vector2i(160, FLOOR_Y - 4)
	world.set_cell(cell, &"rock")
	Objects.add_spring(objects, cell, &"water", 60.0, &"A")
	await Fixture.frames(tree, 30)
	return (_expect(_count(Rect2i(0, FLOOR_Y - 40, W, 40), &"water"), 0, "water made")
		and _expect(world.get_material_at(cell), &"rock", "its cell"))


func test_spring_is_lava() -> bool:
	_setup()
	var spring := Objects.add_spring(objects, Vector2i(160, 100), &"water", 60.0, &"A")
	_rules(["SPRING IS LAVA"])
	var lava := await _watch_spring(spring, 10)
	_rules([])
	var water := await _watch_spring(spring, 10)
	return (_expect(lava.size() >= 8 and lava.all(func(m: StringName) -> bool: return m == &"lava"), true, "while SPRING IS LAVA: %s" % [lava])
		and _expect(water.size() >= 8 and water.all(func(m: StringName) -> bool: return m == &"water"), true, "after: %s" % [water]))


## Two targets come out cell by cell in turn.
func test_spring_takes_turns() -> bool:
	_setup()
	var spring := Objects.add_spring(objects, Vector2i(160, 100), &"water", 60.0, &"A")
	_rules(["SPRING IS LAVA", "SPRING IS SAND"])
	var seen := await _watch_spring(spring, 10)
	var turns := seen.size() >= 8
	for i in range(1, seen.size()):
		turns = turns and seen[i] != seen[i - 1]
	return _expect(turns and &"lava" in seen and &"sand" in seen, true, "emitted %s" % [seen])


func test_spring_is_spring_protects() -> bool:
	_setup()
	var spring := Objects.add_spring(objects, Vector2i(160, 100), &"water", 60.0, &"A")
	_rules(["SPRING IS LAVA", "SPRING IS SPRING"])
	var seen := await _watch_spring(spring, 10)
	return _expect(seen.size() >= 8 and seen.all(func(m: StringName) -> bool: return m == &"water"), true, "emitted %s" % [seen])


func test_spring_paused_with_room() -> bool:
	_setup()
	_rules([])
	objects.current_room = &"B"
	Objects.add_spring(objects, Vector2i(160, FLOOR_Y - 4), &"water", 60.0, &"A")
	await Fixture.frames(tree, 30)
	var paused := _count(Rect2i(0, FLOOR_Y - 40, W, 40), &"water")
	objects.current_room = &"A"
	await Fixture.frames(tree, 30)
	return (_expect(paused, 0, "water while paused")
		and _expect(_count(Rect2i(0, FLOOR_Y - 40, W, 40), &"water") > 0, true, "water in its room"))


func test_jump_needs_spring() -> bool:
	_setup(Vector2(100, FLOOR_Y - 8))
	Objects.add_spring(objects, Vector2i(250, FLOOR_Y - 4), &"water", 6.0, &"A")
	_rules(["JUMP IS 1", "JUMP NEED SPRING"])
	await Fixture.frames(tree, 10)
	var away := player.jump_state.charges
	player.teleport(Vector2(250, FLOOR_Y - 8))  # its box over the spring's
	await Fixture.frames(tree, 10)
	return _expect(away, 0, "charges away from the spring") and _expect(player.jump_state.charges, 1, "charges at the spring")


func test_crushers_listed() -> bool:
	_setup()
	Objects.add_crusher(objects, Rect2i(40, 100, 32, 8), &"A")
	return _expect(objects.crushers(), [Rect2i(40, 100, 32, 8)] as Array[Rect2i], "crushers")


## Facing the grate wall with its right edge 16 cells short: a 32-cell dash ends against the grate.
func _dash_at_grate(lines: Array[String], action: StringName) -> bool:
	_setup(Vector2(100, FLOOR_Y - 8))
	Objects.add_grate(objects, WALL, false, &"A")
	_rules(lines)
	await Fixture.frames(tree, 10)
	var x0 := player.position.x
	Input.action_press(action)
	await Fixture.frames(tree, 2)
	Input.action_release(action)
	var furthest := x0
	for i in 20:
		await tree.physics_frame
		furthest = maxf(furthest, player.position.x)
	var right := furthest + player.body_size.x / 2.0
	return (_expect(right <= WALL.position.x + 0.5, true, "right edge reached %.2f" % right)
		and _expect(right >= WALL.position.x - 2.0, true, "dashed to the grate, right edge %.2f" % right))


func test_dash_stops_at_grate() -> bool:
	return await _dash_at_grate(["DASH IS 1", "DASH NEED GROUND"], &"dash")


func test_dig_stops_at_grate() -> bool:
	return await _dash_at_grate(["JUMP IS 1", "JUMP IS DIG"], &"jump")


func test_thrown_word_stops_at_grate() -> bool:
	_setup()
	var wall := Rect2i(200, FLOOR_Y - 80, 4, 80)
	Objects.add_grate(objects, wall, false, &"A")
	_rules([])
	var w := Objects.add_word(words, &"ROCK", Vector2(100, FLOOR_Y - 60), &"A")
	await Fixture.frames(tree, 2)
	words.release(words.grab(w, false), Vector2(160, FLOOR_Y - 40), Vector2(Fixture.THROW_SPEED, 0))
	var furthest := 0.0
	for i in 60:
		await tree.physics_frame
		furthest = maxf(furthest, w.global_position.x + Word.SIZE.x / 2.0)
	return (_expect(furthest <= wall.position.x + 0.5, true, "right edge reached %.2f" % furthest)
		and _expect(furthest >= wall.position.x - 2.0, true, "flew to the grate, right edge %.2f" % furthest))


## A 3x1 world of 64x96 screens through main.gd: room A has a two-way grate wall at x 40 standing on its
## floor (rows 92+) and a two-way grate shelf at rows 60-63; room B a drop grate shelf at rows 40-43.
func test_grate_from_room() -> bool:
	var dir := "user://lv/grates"
	Levels.write_valid(dir, 3, 96)
	Levels.edit_room(dir, "A", func(room: Room) -> void:
		room.get_node("Word").anchored = true
		var x := 80.0
		for text: StringName in [&"GRAVITY", &"IS", &"DOWN"]:
			var word: RoomWord = Objects.make("word")
			word.name = String(text)
			word.text = text
			word.anchored = true
			word.position = Vector2(x, 4)
			room.add_child(word)
			x += 16.0
		room.add_child(_grate("Wall", Rect2i(40, 52, 4, 40), false))
		room.add_child(_grate("Shelf", Rect2i(64, 60, 32, 4), false)))
	Levels.edit_room(dir, "B", func(room: Room) -> void:
		room.add_child(_grate("Drop", Rect2i(8, 40, 40, 4), true)))
	var main := MAIN.instantiate()
	main.levels_dir = dir
	tree.root.add_child(main)
	world = main.world
	var p: Player = main.player
	world.fill_rect(Rect2i(76, 40, 8, 4), &"sand")
	Input.action_press(&"move_right")
	var furthest := 0.0
	for i in 90:
		await tree.physics_frame
		furthest = maxf(furthest, p.position.x + p.body_size.x / 2.0)
	Input.action_release(&"move_right")
	var above := _count(Rect2i(60, 30, 40, 34), &"sand")
	var below := _count(Rect2i(60, 64, 40, 28), &"sand")
	p.teleport(Vector2(128 + 42, 30))  # in room B, over the drop grate, clear of B's word (x 148..163)
	await Fixture.frames(tree, 60)
	var fell := p.position.y
	main.free()
	return (_expect(furthest <= 40.5 and furthest >= 36.0, true, "walked to the wall grate, right edge %.2f" % furthest)
		and _expect(above, 0, "sand left above the shelf")
		and _expect(below > 0, true, "sand fell through the shelf")
		and _expect(absf(fell - 84.0) <= 1.0, true, "fell through the drop grate to the floor, y %.2f" % fell))


static func _grate(name: String, rect: Rect2i, drop: bool) -> RoomGrate:
	var g: RoomGrate = Objects.make("grate")
	g.name = name
	g.position = Vector2(rect.position)
	g.size = rect.size
	g.drop = drop
	return g


## A grate's hatching stays inside it, on a tall narrow grate and a wide flat one.
func test_grate_hatching_inside() -> bool:
	var ok := true
	for size: Vector2i in [Vector2i(10, 64), Vector2i(60, 4), Vector2i(16, 16)]:
		var lines := RoomGrate.hatch(size)
		var outside := Array(lines).filter(func(p: Vector2) -> bool:
			return p.x < 0 or p.y < 0 or p.x > size.x or p.y > size.y)
		ok = (ok and _expect(lines.size() > 0 and lines.size() % 2 == 0, true, "%s: %d points" % [size, lines.size()])
			and _expect(outside, [], "%s: points outside" % size))
	return ok
