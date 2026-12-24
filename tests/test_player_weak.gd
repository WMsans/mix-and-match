extends RefCounted
# Task 10: DIG and DASH under WEAK and HAS. The world and input helpers are test_player_buttons.gd's:
# a rock floor (player centre y 192 standing, rows 184-199) and a rock wall from x 256, 40 wide, rows 100-199.

const Fixture := preload("res://tests/world_fixture.gd")
const Buttons := preload("res://tests/test_player_buttons.gd")

const WALL := Rect2i(256, 100, 40, 100)

var tree: SceneTree
var _b := Buttons.new()


## The player at `px` (default 240) facing the wall under `lines`, the engine given the rules' matter settings.
func _setup(lines: Array[String], px := 240.0) -> Player:
	_b.tree = tree
	var player := await _b._setup(lines, px, WALL)
	player.get_world_node().set_matter_rules(player.matter.materials)
	await Fixture.frames(tree, 2)
	return player


func _count(world: PixelWorld, rect: Rect2i, material: StringName) -> int:
	var n := 0
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if world.get_material_at(Vector2i(x, y)) == material:
				n += 1
	return n


func _dig(lines: Array[String]) -> Player:
	var player := await _setup(lines)
	await _b._hold([&"jump"], 2)
	await Fixture.frames(tree, 12)
	return player


func test_dig_bores_weak_rock() -> bool:
	var player := await _dig(["JUMP IS 1", "JUMP IS DIG", "ROCK IS WEAK"])
	var world := player.get_world_node()
	return _count(world, Rect2i(256, 184, 16, 16), &"rock") == 0 and player.position.x > 262.0


func test_dig_not_weak_rock_blocked() -> bool:
	var player := await _dig(["JUMP IS 1", "JUMP IS DIG"])
	var world := player.get_world_node()
	return _count(world, WALL, &"rock") == WALL.get_area() and player.position.x < 252.5


func test_dig_sand_not_weak() -> bool:
	var player := await _setup(["JUMP IS 1", "JUMP IS DIG", "SAND IS NOT WEAK"])
	var world := player.get_world_node()
	world.fill_rect(Rect2i(256, 120, 24, 80), &"sand")
	await Fixture.frames(tree, 2)
	var before := _count(world, Rect2i(200, 0, 200, 200), &"sand")
	await _b._hold([&"jump"], 2)
	await Fixture.frames(tree, 12)
	# the player pushing on the sand may knock a cell or two loose; a bore would take a 32 x 16 tunnel
	var after := _count(world, Rect2i(200, 0, 200, 200), &"sand")
	return before - after < 10 and _count(world, Rect2i(256, 184, 16, 16), &"sand") > 200 and player.position.x < 256.0


## ROCK HAS WATER: the bored rock leaves water behind the player, on the cells it has left.
func test_dig_products_behind() -> bool:
	var player := await _dig(["JUMP IS 1", "JUMP IS DIG", "ROCK IS WEAK", "ROCK HAS WATER"])
	var world := player.get_world_node()
	var edge := roundi(player.position.x) + player.body_size.x / 2  # the hitbox's front edge
	var behind := _count(world, Rect2i(256, 100, edge - 256 - 1, 100), &"water")
	var ahead := _count(world, Rect2i(edge, 100, 200, 100), &"water")
	return behind > 0 and ahead == 0


## ROCK HAS SAND: at no tick of the dig (sampled after the bodies move, before the cells do) is there
## product ahead of the player's front edge (cells placed ahead are pushed out and lost), the cells it
## left hold sand (177 of the 192 bored behind it; placing ahead leaves 64), and the dig still reaches its full 32 cells.
func test_dig_products_not_ahead() -> bool:
	var player := await _setup(["JUMP IS 1", "JUMP IS DIG", "ROCK IS WEAK", "ROCK HAS SAND"])
	var world := player.get_world_node()
	var ahead := [0]
	var check := func() -> void:
		var edge := ceili(player.get_body_position().x + player.body_size.x / 2.0)
		ahead[0] += _count(world, Rect2i(edge, 100, 100, 100), &"sand")
	world.bodies_stepped.connect(check)
	await _b._hold([&"jump"], 2)
	await Fixture.frames(tree, 12)
	world.bodies_stepped.disconnect(check)
	return ahead[0] == 0 and _count(world, Rect2i(240, 100, 60, 100), &"sand") >= 120 and player.position.x >= 268.0


## Two products: each cell picks one, so a dig leaves both.
func test_dig_two_products() -> bool:
	var player := await _dig(["JUMP IS 1", "JUMP IS DIG", "ROCK IS WEAK", "ROCK HAS WATER", "ROCK HAS SAND"])
	var world := player.get_world_node()
	var area := Rect2i(240, 100, 60, 100)
	return _count(world, area, &"water") > 20 and _count(world, area, &"sand") > 20


func test_dash_crumbles_weak() -> bool:
	var player := await _setup(["DASH IS 1", "DASH IS DASH", "ROCK IS WEAK"])
	var world := player.get_world_node()
	await _b._hold([&"dash"], 2)
	await Fixture.frames(tree, 16)
	# a ragged hole 16 across centred at the wall's face, half of it in the wall (the rest is floor and air)
	var gone := WALL.get_area() - _count(world, WALL, &"rock")
	return gone >= 60 and gone <= 150 and world.get_material_at(Vector2i(258, 192)) == &"air" \
			and world.get_material_at(Vector2i(258, 160)) == &"rock"


func test_dash_no_crumble_without_weak() -> bool:
	var player := await _setup(["DASH IS 1", "DASH IS DASH"])
	var world := player.get_world_node()
	await _b._hold([&"dash"], 2)
	await Fixture.frames(tree, 16)
	return _count(world, WALL, &"rock") == WALL.get_area()


## A dash that first meets the wall on its last tick (a 75-cell gap) still crumbles it, once.
func test_dash_crumbles_weak_on_last_tick() -> bool:
	var player := await _setup(["DASH IS 1", "DASH IS DASH", "ROCK IS WEAK"], 177.0)
	var world := player.get_world_node()
	await _b._hold([&"dash"], 2)
	await Fixture.frames(tree, 16)
	var gone := WALL.get_area() - _count(world, WALL, &"rock")
	return gone >= 60 and gone <= 150 and world.get_material_at(Vector2i(258, 192)) == &"air"


## ROCK HAS SAND + SAND IS WATER: what would produce sand produces water, so the dig never leaves sand.
func test_dig_product_follows_transform() -> bool:
	var player := await _setup(["JUMP IS 1", "JUMP IS DIG", "ROCK IS WEAK", "ROCK HAS SAND", "SAND IS WATER"])
	var world := player.get_world_node()
	var area := Rect2i(240, 100, 60, 100)
	var sand := [0]
	var check := func() -> void: sand[0] += _count(world, area, &"sand")
	world.bodies_stepped.connect(check)
	await _b._hold([&"jump"], 2)
	await Fixture.frames(tree, 12)
	world.bodies_stepped.disconnect(check)
	return sand[0] == 0 and _count(world, area, &"water") > 20
