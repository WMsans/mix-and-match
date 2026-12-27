extends RefCounted
# The Apex's wordless fluid (`radiant`): it falls the way GRAVITY goes and nothing else: no sentence, heat, hit, dig or
# other matter moves, turns or takes a cell of it, and it doesn't harm the player.

const Fixture := preload("res://tests/world_fixture.gd")
const Buttons := preload("res://tests/test_player_buttons.gd")

const RADIANT := &"radiant"
const BOX := Rect2i(20, 20, 88, 88)  # the closed hollow in the bedrock
const POOL := Rect2i(20, 88, 88, 20)
const NOUNS := ["WATER", "ICE", "SAND", "ROCK", "WOOD", "LAVA"]
const VALUES := ["SOLID", "WEAK", "HOT", "COLD", "FLOAT", "UP", "DOWN", "LEFT", "RIGHT", "WATER", "ICE", "SAND", "ROCK", "WOOD", "LAVA"]

var tree: SceneTree


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func _world(lines: Array[String], pool := POOL) -> PixelWorld:
	var img := Fixture.image(128, 128)
	img.fill(Fixture.BEDROCK)
	img.fill_rect(BOX, Color(0, 0, 0, 0))
	var follow := Node2D.new()
	follow.position = Vector2(64, 64)
	var world := Fixture.make(tree, img, follow)
	world.fill_rect(pool, RADIANT)
	world.set_matter_rules(MatterRules.build(Fixture.table(lines)).materials)
	return world


func _count(world: PixelWorld, area := BOX, matter := RADIANT) -> int:
	var n := 0
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			n += int(world.get_material_at(Vector2i(x, y)) == matter)
	return n


func _free_world() -> void:
	for child in tree.root.get_children():
		child.free()


## Every sentence of three or four words about matter or springs, HAS included.
func _sentences() -> Array[String]:
	var out: Array[String] = []
	for noun: String in NOUNS:
		for value: String in VALUES:
			out.append("%s IS %s" % [noun, value])
			out.append("%s IS NOT %s" % [noun, value])
		for value: String in NOUNS:
			out.append("%s HAS %s" % [noun, value])
	for value: String in NOUNS:
		out.append("SPRING IS " + value)
	for object: String in ["WORD", "CRATE", "DOOR", "LIFT", "SPRING"]:
		for value: String in VALUES:
			out.append("%s IS %s" % [object, value])
	return out


func test_follows_gravity() -> bool:
	var ok := true
	for c: Array in [["GRAVITY IS DOWN", Rect2i(20, 86, 88, 22)], ["GRAVITY IS UP", Rect2i(20, 20, 88, 22)],
			["GRAVITY IS LEFT", Rect2i(20, 20, 22, 88)], ["GRAVITY IS RIGHT", Rect2i(86, 20, 22, 88)]]:
		var world := _world([c[0]], Rect2i(20, 54, 88, 20))
		world.step(300)
		ok = _expect(_count(world, c[1]), 88 * 20, "%s: cells on that side" % c[0]) and ok
		_free_world()
	var still := _world([])
	still.step(120)
	return _expect(_count(still, POOL), POOL.get_area(), "no gravity: it stays where it is") and ok


## The rule it gets is the same whatever else is said.
func test_no_sentence_gives_it_a_rule() -> bool:
	var ok := true
	for g: String in ["GRAVITY IS DOWN", "GRAVITY IS LEFT"]:
		var plain: Dictionary = MatterRules.build(Fixture.table([g])).materials[RADIANT]
		for line in _sentences():
			ok = _expect(MatterRules.build(Fixture.table([g, line])).materials[RADIANT], plain, "%s with %s" % [g, line]) and ok
	return ok


## In the world, under every sentence, with heat, cold and hits on it: no cell goes.
func test_no_sentence_takes_a_cell() -> bool:
	var ok := true
	var world := _world([])
	for line in _sentences():
		world.set_matter_rules(MatterRules.build(Fixture.table(["GRAVITY IS DOWN", line])).materials)
		for heat: int in [MatterRules.HOT_TEMP, MatterRules.COLD_TEMP]:
			world.set_temperature_rect(Rect2i(30, 84, 40, 20), heat)
			world.crumble(Vector2i(64, 88), MatterSystem.CRUMBLE_RADIUS)
			world.step(6)
		ok = _expect(_count(world, POOL), POOL.get_area(), line) and ok
	return ok


## All other matter on it and under it: none of it takes a cell, and it takes none of theirs (but for what those lose
## by themselves).
func test_beside_other_matter() -> bool:
	var ok := true
	for matter: StringName in [&"water", &"lava", &"sand", &"ice", &"wood", &"rock", &"fire", &"steam", &"smoke"]:
		for turned: String in ["GRAVITY IS DOWN", "GRAVITY IS UP"]:
			var world := _world([turned])
			world.fill_rect(Rect2i(40, 60, 40, 28), matter)
			world.step(400)
			ok = _expect(_count(world), POOL.get_area(), "%s, %s" % [matter, turned]) and ok
			if matter in [&"water", &"lava", &"sand"]:
				ok = _expect(_count(world, BOX, matter), 40 * 28, "%s itself, %s" % [matter, turned]) and ok
				if turned == "GRAVITY IS DOWN":
					ok = _expect(_count(world, POOL.grow_individual(0, 1, 0, 0)) >= POOL.get_area() - 60, true, "%s lies on it" % matter) and ok
			_free_world()
	return ok


## The player falls in, floats, isn't hurt, touches nothing with a name, and gets out what they went in: no cell is lost.
func test_player_in_it() -> bool:
	var b := Buttons.new()
	b.tree = tree
	var player: Player = await b._setup(["JUMP IS 1", "JUMP NEED GROUND"], 440.0)
	var world := player.get_world_node()
	world.fill_rect(Rect2i(400, 140, 4, 60), &"bedrock")
	world.fill_rect(Rect2i(404, 150, 76, 50), RADIANT)
	var all := Rect2i(300, 0, 180, 200)
	var before := _count(world, all)
	player.teleport(Vector2(440, 100))
	await Fixture.frames(tree, 200)
	var ok := _expect(player.is_in_liquid(), true, "in the fluid") and _expect(player.touching(), [] as Array[StringName], "touches")
	await b._hold([&"jump"], 20)
	player.teleport(Vector2(340, 180))
	await Fixture.frames(tree, 200)
	return ok and _expect(_count(world, all), before, "cells after a splash")


## DIG bores none of it.
func test_dig() -> bool:
	var b := Buttons.new()
	b.tree = tree
	var ok := true
	for line: String in ["", "WATER IS WEAK", "LAVA IS WEAK", "SAND IS WEAK"]:
		var lines: Array[String] = ["JUMP IS 1", "JUMP IS DIG"]
		if line:
			lines.append(line)
		var player: Player = await b._setup(lines)
		var world := player.get_world_node()
		world.fill_rect(Rect2i(248, 160, 32, 40), RADIANT)
		await b._hold([&"move_right", &"jump"], 3)
		await Fixture.frames(tree, 60)
		ok = _expect(_count(world, Rect2i(0, 0, 480, 200)), 32 * 40, "after DIG with '%s'" % line) and ok
		_free_world()
	return ok


## The level files can draw it; it glows; no word names it.
func test_palette_and_set() -> bool:
	var data: WorldData = load("res://levels/world.tres")
	var found: PixelMaterial
	for m: PixelMaterial in (load("res://game/materials/material_set.tres") as PixelMaterialSet).materials:
		if m.get_material_name() == RADIANT:
			found = m
	return (_expect(RADIANT in data.palette.values(), true, "in the palette") and _expect(found != null, true, "in the set")
		and _expect(found.emission_energy > 0.0, true, "glows") and _expect(Player.NOUNS.has(RADIANT), false, "a noun")
		and _expect(MatterRules.MATERIALS.values().has(RADIANT), false, "a word for it"))
