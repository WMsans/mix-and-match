extends RefCounted
# The Core's seals (rock_seal, ice_seal, wood_seal): each goes by its own sentence only, whatever else heats,
# hits, digs or transforms it. Plain rock, ice and wood keep every rule they had.

const Fixture := preload("res://tests/world_fixture.gd")
const Buttons := preload("res://tests/test_player_buttons.gd")

const FLOOR_Y := 120
const BLOCK := Rect2i(100, 88, 32, 32)
const SEALS: Array[StringName] = [&"rock_seal", &"ice_seal", &"wood_seal"]
const NOUN := {&"rock_seal": "ROCK", &"ice_seal": "ICE", &"wood_seal": "WOOD"}
const PLAIN := {&"rock_seal": &"rock", &"ice_seal": &"ice", &"wood_seal": &"wood"}
## The sentences that open it. ROCK IS WEAK needs a hit besides: see OPEN_BY_HIT.
const OPEN := {&"rock_seal": "ROCK IS SAND", &"ice_seal": "ICE IS WATER", &"wood_seal": "WOOD IS HOT"}
const OPEN_BY_HIT := {&"rock_seal": "ROCK IS WEAK"}
const VALUES := ["SOLID", "WEAK", "HOT", "COLD", "FLOAT", "NOT SOLID", "NOT WEAK", "NOT HOT",
	"WATER", "ICE", "SAND", "ROCK", "WOOD", "LAVA"]

var tree: SceneTree


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


## BLOCK of `matter` on a bedrock floor, with `lines` and gravity as the rules.
func _world(matter: StringName, lines: Array[String]) -> PixelWorld:
	var img := Fixture.image(256, 128)
	img.fill_rect(Rect2i(0, FLOOR_Y, 256, 128 - FLOOR_Y), Fixture.BEDROCK)
	var follow := Node2D.new()
	follow.position = Vector2(128, 64)
	var world := Fixture.make(tree, img, follow)
	world.fill_rect(BLOCK, matter)
	world.set_matter_rules(_rules(lines).materials)
	return world


func _rules(lines: Array[String]) -> MatterRules:
	var all: Array[String] = ["GRAVITY IS DOWN"]
	all.append_array(lines)
	return MatterRules.build(Fixture.table(all))


func _count(world: PixelWorld, matter: StringName) -> int:
	var n := 0
	for y in range(BLOCK.position.y, BLOCK.end.y):
		for x in range(BLOCK.position.x, BLOCK.end.x):
			n += int(world.get_material_at(Vector2i(x, y)) == matter)
	return n


## Heat 12 cells deep into the top of the block and a hit on its side, every 10 ticks.
func _abuse(world: PixelWorld, ticks: int) -> void:
	for i in ticks / 10:
		world.set_temperature_rect(Rect2i(108, 82, 18, 18), MatterRules.HOT_TEMP)
		world.crumble(Vector2i(100, 104), MatterSystem.CRUMBLE_RADIUS)
		world.step(10)


func _free_world() -> void:
	for child in tree.root.get_children():
		child.free()


func test_own_sentence_opens() -> bool:
	for seal in SEALS:
		var world := _world(seal, [OPEN[seal]])
		if not _expect(_count(world, seal), BLOCK.get_area(), "%s cells at the start" % seal):
			return false
		world.step(600)
		if not _expect(_count(world, seal), 0, "%s cells left by %s" % [seal, OPEN[seal]]) \
				or not _expect(_count(world, PLAIN[seal]), 0, "%s cells left by %s" % [PLAIN[seal], OPEN[seal]]):
			return false
		_free_world()
	return true


func test_wood_seal_burns_with_smoke() -> bool:
	var world := _world(&"wood_seal", ["WOOD IS HOT"])
	var smoke := false
	for i in 60:
		world.step(5)
		for y in range(20, FLOOR_Y, 2):
			for x in range(90, 142, 2):
				smoke = smoke or world.get_material_at(Vector2i(x, y)) == &"smoke"
	return _expect(smoke, true, "smoke rose")


func test_weak_rock_seal_needs_a_hit() -> bool:
	var world := _world(&"rock_seal", ["ROCK IS WEAK"])
	world.step(60)
	var whole := _count(world, &"rock_seal")
	world.crumble(Vector2i(100, 104), MatterSystem.CRUMBLE_RADIUS)
	return _expect(whole, BLOCK.get_area(), "untouched") and _expect(_count(world, &"rock_seal") < whole - 50, true, "hit")


## Every sentence about every matter, one at a time, under heat and hits: only the seal's own open it.
func test_no_other_sentence_takes_a_cell() -> bool:
	var ok := true
	for seal in SEALS:
		for noun: String in ["WATER", "ICE", "SAND", "ROCK", "WOOD", "LAVA"]:
			for value: String in VALUES:
				var line := "%s IS %s" % [noun, value]
				if line in [OPEN[seal], OPEN_BY_HIT.get(seal, "")]:
					continue
				var world := _world(seal, [line])
				_abuse(world, 60)
				ok = _expect(_count(world, seal), BLOCK.get_area(), "%s under %s" % [seal, line]) and ok
				_free_world()
	return ok


## What the seals are proof against still takes plain matter.
func test_plain_matter_is_unchanged() -> bool:
	var ok := true
	for c: Array in [[&"ice", "ICE IS HOT"], [&"ice", "ICE IS WEAK"], [&"ice", ""], [&"wood", "WOOD IS WEAK"], [&"wood", ""],
			[&"rock", "ROCK IS WATER"], [&"rock", "ROCK IS WEAK"], [&"rock", "ROCK IS SAND"]]:
		var lines: Array[String] = []
		if c[1]:
			lines.append(c[1])
		var world := _world(c[0], lines)
		_abuse(world, 120)
		ok = _expect(_count(world, c[0]) < BLOCK.get_area() - 50, true, "%s lost cells under heat, hits and '%s'" % c) and ok
		_free_world()
	return ok


## HAS says what matter leaves, never that it goes.
func test_has_takes_nothing() -> bool:
	var ok := true
	for seal in SEALS:
		var world := _world(seal, ["%s HAS WATER" % NOUN[seal], "%s HAS LAVA" % NOUN[seal]])
		_abuse(world, 120)
		ok = _expect(_count(world, seal), BLOCK.get_area(), "%s with HAS" % seal) and ok
		_free_world()
	return ok


## X IS X stops the transforms, HOT and COLD cancel.
func test_blocked_sentences_stay_blocked() -> bool:
	var ok := true
	for c: Array in [[&"rock_seal", ["ROCK IS SAND", "ROCK IS ROCK"]], [&"ice_seal", ["ICE IS WATER", "ICE IS ICE"]],
			[&"wood_seal", ["WOOD IS HOT", "WOOD IS COLD"]]]:
		var lines: Array[String] = []
		lines.assign(c[1])
		var world := _world(c[0], lines)
		_abuse(world, 120)
		ok = _expect(_count(world, c[0]), BLOCK.get_area(), "%s under %s" % c) and ok
		_free_world()
	return ok


## Two sentences about one seal: another sentence beside it neither stops its own nor adds a way in. NOT takes WEAK back.
func test_two_sentences_at_once() -> bool:
	var ok := true
	for c: Array in [[&"ice_seal", ["ICE IS WATER", "ICE IS SAND"], true], [&"rock_seal", ["ROCK IS WEAK", "ROCK IS NOT WEAK"], false],
			[&"rock_seal", ["ROCK IS SAND", "ROCK IS NOT WEAK"], true], [&"wood_seal", ["WOOD IS HOT", "WOOD IS WOOD"], true],
			[&"ice_seal", ["ICE IS SAND", "ICE IS HOT"], false], [&"wood_seal", ["WOOD IS WEAK", "WOOD IS WATER"], false]]:
		var lines: Array[String] = []
		lines.assign(c[1])
		var world := _world(c[0], lines)
		_abuse(world, 600)
		ok = _expect(_count(world, c[0]), 0 if c[2] else BLOCK.get_area(), "%s under %s" % [c[0], c[1]]) and ok
		_free_world()
	return ok


## Lava, fire, water, sand and burning wood beside and on it.
func test_neighbours_take_nothing() -> bool:
	var ok := true
	for seal in SEALS:
		for matter: StringName in [&"lava", &"fire", &"water", &"sand", &"wood", &"steam"]:
			var world := _world(seal, [])
			for r: Rect2i in [Rect2i(80, 88, 20, 32), Rect2i(132, 88, 20, 32), Rect2i(100, 78, 32, 10)]:
				world.fill_rect(r, matter)
				if matter == &"wood":
					world.set_temperature_rect(r, MatterRules.HOT_TEMP)
			world.step(300)
			ok = _expect(_count(world, seal), BLOCK.get_area(), "%s beside %s" % [seal, matter]) and ok
			_free_world()
	return ok


## DIG takes ice and WEAK matter, but of the seals only the rock one under ROCK IS WEAK.
func test_dig() -> bool:
	var b := Buttons.new()
	b.tree = tree
	var ok := true
	for c: Array in [[&"ice", "", true], [&"ice_seal", "", false], [&"ice_seal", "ICE IS WEAK", false],
			[&"wood_seal", "WOOD IS WEAK", false], [&"rock_seal", "", false], [&"rock_seal", "ROCK IS WEAK", true]]:
		var lines: Array[String] = ["JUMP IS 1", "JUMP IS DIG"]
		if c[1]:
			lines.append(c[1])
		var player: Player = await b._setup(lines)
		var world := player.get_world_node()
		world.set_matter_rules(player.matter.materials)
		world.fill_rect(Rect2i(248, 160, 32, 40), c[0])
		await b._hold([&"move_right", &"jump"], 3)
		await Fixture.frames(tree, 30)
		var whole := true
		for y in range(160, 200):
			for x in range(248, 280):
				whole = whole and world.get_material_at(Vector2i(x, y)) == c[0]
		ok = _expect(not whole, c[2], "DIG bored %s with '%s'" % [c[0], c[1]]) and ok
		_free_world()
	return ok


## A NEED sentence takes a seal for its matter.
func test_need_reads_the_noun() -> bool:
	var b := Buttons.new()
	b.tree = tree
	var ok := true
	for seal in SEALS:
		var player: Player = await b._setup([])
		player.get_world_node().fill_rect(Rect2i(220, 200, 40, 8), seal)
		await Fixture.frames(tree, 5)
		ok = _expect(StringName(NOUN[seal]) in player.touching(), true, "standing on %s" % seal) and ok
		_free_world()
	return ok


## The level files can draw them, and they don't look like plain matter.
func test_palette_and_set() -> bool:
	var data: WorldData = load("res://levels/world.tres")
	var names := {}
	for m: PixelMaterial in (load("res://game/materials/material_set.tres") as PixelMaterialSet).materials:
		names[m.get_material_name()] = m
	var ok := true
	for seal in SEALS:
		ok = _expect(seal in data.palette.values(), true, "%s in the palette" % seal) and ok
		ok = _expect(names.has(seal) and names[seal].texture != null and names[seal].texture != names[PLAIN[seal]].texture
				and names[seal].crust_texture == names[&"bedrock"].crust_texture, true, "%s has its own look, edged like bedrock" % seal) and ok
	return ok


## Roughening treats a seal as its matter: wood keeps its edge as drawn, rock and ice get a natural one.
func test_roughen_kinds() -> bool:
	var ok := true
	for seal in SEALS:
		var kinds := []
		for m: StringName in [seal, PLAIN[seal]]:
			var img := Fixture.image(1, 1)
			img.fill(Color.RED)
			kinds.append(TerrainShaper.classify(img, {Color.RED: m})[0])
		ok = _expect(kinds[0], kinds[1], "roughening kind of %s" % seal) and ok
	return ok
