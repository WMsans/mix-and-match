extends RefCounted
# A bare PixelCharacter in a gravity frame: floor_dir turns the hitbox, CharacterSystem reads the
# floor, walls, step-up and snap relative to it.

const Fixture := preload("res://tests/world_fixture.gd")

var tree: SceneTree


## 256x256 arena (bedrock border) with `paint` drawn on it; a character at `at` pulled along `floor`.
func _setup(paint: Callable, at: Vector2, floor: Vector2i) -> PixelCharacter:
	var img := Fixture.image(256, 256)
	paint.call(img)
	var c := PixelCharacter.new()
	c.position = at
	Fixture.make(tree, img, c)
	c.floor_dir = floor
	c.gravity_direction = Vector2(floor)
	return c


func test_local_sides_table() -> bool:
	return (CharacterSystem.local_sides(PixelWorld.SIDE_LEFT, Vector2i(-1, 0)) == PixelWorld.SIDE_FLOOR
		and CharacterSystem.local_sides(PixelWorld.SIDE_FLOOR, Vector2i(0, -1)) == PixelWorld.SIDE_CEILING
		and CharacterSystem.local_sides(PixelWorld.SIDE_CEILING, Vector2i(0, -1)) == PixelWorld.SIDE_FLOOR
		and CharacterSystem.local_sides(PixelWorld.SIDE_CEILING, Vector2i(-1, 0)) == PixelWorld.SIDE_LEFT
		and CharacterSystem.local_sides(PixelWorld.SIDE_FLOOR | PixelWorld.SIDE_RIGHT, Vector2i(0, 1))
			== PixelWorld.SIDE_FLOOR | PixelWorld.SIDE_RIGHT)


## A rock wall from x 0 to 40; falling left, the 16x8 box comes to rest with its left edge on it.
func test_stands_on_left_wall() -> bool:
	var c := await _setup(func(img: Image) -> void: img.fill_rect(Rect2i(0, 0, 40, 256), Fixture.ROCK),
			Vector2(120, 100), Vector2i(-1, 0))
	await Fixture.frames(tree, 60)
	return c.is_on_floor() and c.body_size == Vector2i(16, 8) and absf(c.position.x - 48.0) <= 0.5


func test_stands_on_ceiling() -> bool:
	var c := await _setup(func(img: Image) -> void: img.fill_rect(Rect2i(0, 0, 256, 30), Fixture.ROCK),
			Vector2(120, 120), Vector2i(0, -1))
	await Fixture.frames(tree, 60)
	return c.is_on_floor() and c.body_size == Vector2i(8, 16) and absf(c.position.y - 38.0) <= 0.5


## Standing on the left wall and walking down it (+y) into a 3-cell bump: the box steps over it.
func test_step_up_on_wall() -> bool:
	var c := await _setup(func(img: Image) -> void:
		img.fill_rect(Rect2i(0, 0, 40, 256), Fixture.ROCK)
		img.fill_rect(Rect2i(40, 100, 3, 20), Fixture.ROCK),
			Vector2(60, 40), Vector2i(-1, 0))
	await Fixture.frames(tree, 30)
	if not c.is_on_floor():
		return false
	for i in 40:
		c.velocity = Vector2(c.velocity.x, 240.0)
		await Fixture.frames(tree, 1)
	await Fixture.frames(tree, 10)
	return c.position.y > 140.0 and absf(c.position.x - 48.0) <= 0.5 and c.is_on_floor()


## Review Focus 4: an 8-wide, 16-deep shaft under an open room. Turning to stand on the left wall
## makes the box 16x8, which can't fit in the shaft: it moves up into the room at once.
func test_turn_in_narrow_shaft_moves_to_fit() -> bool:
	var img := Fixture.image(256, 256)
	img.fill_rect(Rect2i(0, 72, 256, 184), Fixture.ROCK)
	img.fill_rect(Rect2i(0, 56, 100, 16), Fixture.ROCK)
	img.fill_rect(Rect2i(108, 56, 148, 16), Fixture.ROCK)
	var c := PixelCharacter.new()
	c.position = Vector2(104, 64)
	var world := Fixture.make(tree, img, c)
	await Fixture.frames(tree, 20)
	var was_in_shaft := absf(c.position.y - 64.0) <= 0.5
	c.floor_dir = Vector2i(-1, 0)
	c.gravity_direction = Vector2(-1, 0)
	var now: Dictionary = world.scan_boxes([c.global_position], [Vector2(c.body_size)])
	await Fixture.frames(tree, 30)
	var later: Dictionary = world.scan_boxes([c.global_position], [Vector2(c.body_size)])
	return (was_in_shaft and c.body_size == Vector2i(16, 8) and now.solid[0] == 0 and now.powder[0] == 0
		and later.solid[0] == 0 and c.is_on_floor())


## Review Focus 4: the same turn in a deep 8-wide shaft whose right wall is 2 cells thick, with open
## space behind it. The turned box would fit 14 cells right, but only through the wall: the
## character keeps its upright box and stays in the shaft.
func test_turn_never_jumps_through_thin_wall() -> bool:
	var img := Fixture.image(256, 256)
	img.fill_rect(Rect2i(0, 0, 256, 256), Fixture.ROCK)
	img.fill_rect(Rect2i(100, 40, 8, 80), Color(0, 0, 0, 0))
	img.fill_rect(Rect2i(110, 40, 90, 80), Color(0, 0, 0, 0))
	var c := PixelCharacter.new()
	c.position = Vector2(104, 100)
	var world := Fixture.make(tree, img, c)
	await Fixture.frames(tree, 20)
	var settled := absf(c.position.y - 112.0) <= 0.5
	c.floor_dir = Vector2i(-1, 0)
	c.gravity_direction = Vector2(-1, 0)
	await Fixture.frames(tree, 30)
	var scan: Dictionary = world.scan_boxes([c.global_position], [Vector2(c.body_size)])
	return settled and c.body_size == Vector2i(8, 16) and c.position.x < 108.0 and scan.solid[0] == 0


## Rock painted over a character with 100 rows of rock above it, a dead end on its left and a 2-cell
## pillar on its right with open tunnel behind: rising fails, and the sideways unstick won't pass the
## pillar, so it stays where it is.
func test_unstick_never_passes_a_wall() -> bool:
	var img := Fixture.image(256, 256)
	img.fill_rect(Rect2i(0, 0, 256, 256), Fixture.ROCK)
	img.fill_rect(Rect2i(112, 100, 8, 40), Color(0, 0, 0, 0))
	img.fill_rect(Rect2i(122, 100, 120, 40), Color(0, 0, 0, 0))
	var c := PixelCharacter.new()
	c.position = Vector2(116, 132)
	var world := Fixture.make(tree, img, c)
	await Fixture.frames(tree, 20)
	var standing := absf(c.position.y - 132.0) <= 0.5 and c.is_on_floor()
	world.fill_rect(Rect2i(112, 100, 8, 40), &"rock")
	await Fixture.frames(tree, 10)
	return standing and c.position.x < 120.0


## Falling along a wall while pushing against it, anywhere on the 6720-cell map: never lifted. Far from 0
## a position is rounded, and a box a hair inside the wall was taken for buried and raised to its top.
func test_wall_far_from_origin_does_not_lift() -> bool:
	var ok := true
	for wall_x: int in [200, 2300, 4580, 6600]:
		var img := Fixture.image(wall_x + 100, 300)
		img.fill_rect(Rect2i(wall_x, 60, 100, 240), Fixture.ROCK)
		var c := PixelCharacter.new()
		c.position = Vector2(wall_x - 20.37, 50)
		var world := Fixture.make(tree, img, c)
		var y := 0.0
		for i in 50:
			await Fixture.frames(tree, 1)
			c.velocity.x = 200.0
			if c.position.y < y - 0.5:
				printerr("wall at x %d: lifted from y %.1f to %.1f" % [wall_x, y, c.position.y])
				ok = false
				break
			y = c.position.y
		if c.position.x > wall_x - 3.5:
			printerr("wall at x %d: got past it, x %.2f" % [wall_x, c.position.x])
			ok = false
		world.free()
		c.free()
	return ok
