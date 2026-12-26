extends RefCounted
# Celeste's duck and fast fall (docs/superpowers/specs/2026-12-24-celeste-dash-design.md). The world, setup
# and input helpers are test_player_buttons.gd's: a rock floor (player centre y 192 standing, floor top row
# 200), a ledge at x 0..100 (centre y 128) and a wall from x 480.

const Fixture := preload("res://tests/world_fixture.gd")
const Buttons := preload("res://tests/test_player_buttons.gd")
const Carry := preload("res://tests/test_player_carry.gd")
const Gravity := preload("res://tests/test_player_gravity.gd")

var tree: SceneTree
var _b := Buttons.new()


func _setup(lines: Array[String], px := 240.0, block := Rect2i()) -> Player:
	_b.tree = tree
	return await _b._setup(lines, px, block)


func test_hold_down_ducks_and_stands() -> bool:
	var player := await _setup([])
	Input.action_press(&"move_down")
	await Fixture.frames(tree, 3)
	var ducked := player._ducking and player.body_size == Vector2i(8, 9) and absf(player.position.y - 195.5) <= 0.5
	Input.action_release(&"move_down")
	await Fixture.frames(tree, 3)
	return (ducked and not player._ducking and player.body_size == Vector2i(8, 16)
			and absf(player.position.y - 192.0) <= 0.5)


## DuckFriction: ducked on the floor, walk input is ignored and the run speed bleeds off.
func test_duck_friction() -> bool:
	var player := await _setup([])
	await _b._hold([&"move_right"], 20)
	Input.action_press(&"move_right")
	Input.action_press(&"move_down")
	await Fixture.frames(tree, 20)
	var still := absf(player.velocity.x) < 1.0
	Input.action_release(&"move_down")
	Input.action_release(&"move_right")
	return still


## Celeste's Drop(): ducking while carrying sets the word down beside the player.
func test_duck_drops_word() -> bool:
	var c := Carry.new()
	c.tree = tree
	var s: Array = await c._carrying(200.0)
	var player: Player = s[0]
	var w: Word = s[2]
	var held := player.carried == [w]
	var x0 := player.position.x
	Input.action_press(&"move_down")
	await Fixture.frames(tree, 3)
	Input.action_release(&"move_down")
	await Fixture.frames(tree, 20)
	return held and player.carried.is_empty() and w.is_inside_tree() and absf(absf(w.global_position.x - x0) - 12.0) <= 3.0


## A low ceiling keeps the duck; next to its edge (3c in) the player slides out and stands.
func test_duck_stuck_then_slides_out() -> bool:
	var player := await _setup([], 300.0, Rect2i(200, 0, 80, 188))  # 12c of room under x 200..279
	Input.action_press(&"move_down")
	await Fixture.frames(tree, 3)
	player.teleport(Vector2(250, 195.5))
	Input.action_release(&"move_down")
	await Fixture.frames(tree, 10)
	var stuck := player._ducking
	player.teleport(Vector2(281, 195.5))
	await Fixture.frames(tree, 20)
	return stuck and not player._ducking and player.position.x >= 284.0


func test_falling_unducks() -> bool:
	var player := await _setup([])
	Input.action_press(&"move_down")
	await Fixture.frames(tree, 3)
	Input.action_release(&"move_down")
	player.teleport(Vector2(240, 100))
	await Fixture.frames(tree, 4)
	return not player._ducking and player.body_size == Vector2i(8, 16)


## Under GRAVITY IS LEFT the left key is towards the floor: it ducks, and the duck box turns.
func test_duck_under_gravity_left() -> bool:
	var g := Gravity.new()
	g.tree = tree
	var player: Player = await g._setup(Gravity.LEFT, g._left_wall, Vector2(100, 40))
	Input.action_press(&"move_left")
	await Fixture.frames(tree, 3)
	var ok := player._ducking and player.body_size == Vector2i(9, 8)
	Input.action_release(&"move_left")
	return ok


## A dig while ducked bores the standing height, so the tunnel can be walked out of. On the ledge (rows
## 120-135 standing) facing a sand column at x 60..90; down + right ties horizontal, so the dig goes right.
func test_ducked_dig_bores_standing_height() -> bool:
	var player := await _setup(["JUMP IS 1", "JUMP IS DIG"], 40.0)
	var world := player.get_world_node()
	world.fill_rect(Rect2i(60, 72, 31, 64), &"sand")
	Input.action_press(&"move_down")
	await Fixture.frames(tree, 3)
	var ducked := player._ducking
	var x0 := player.position.x
	var bored := []
	var check := func() -> void:  # bodies_stepped: after the player's tick, before the cell sim's
		if bored.is_empty() and player.get_body_position().x > x0 + 1.0:
			bored.append(_all(world, Rect2i(60, 120, 16, 16), &"air"))
	world.bodies_stepped.connect(check)
	Input.action_press(&"move_right")
	await _b._hold([&"jump"], 2)
	await Fixture.frames(tree, 6)
	world.bodies_stepped.disconnect(check)
	Input.action_release(&"move_right")
	Input.action_release(&"move_down")
	return ducked and bored == [true]


## Dash slide: a ground dash aimed down-diagonal goes sideways, 1.2x faster, ducked.
func test_dash_slide() -> bool:
	var player := await _setup(["DASH IS 1"])
	Input.action_press(&"move_down")
	Input.action_press(&"move_right")
	await _b._hold([&"dash"], 1)
	await Fixture.frames(tree, 4)
	var ok := (player._ducking and absf(player.velocity.y) < 1.0 and player.velocity.x > 290.0
			and player.velocity.x < 300.0)
	Input.action_release(&"move_right")
	Input.action_release(&"move_down")
	return ok


## Delayed ultra: a down-diagonal air dash that lands after it ends gains 1.2x sideways on landing. The test
## sees the landing a tick before the player's tick does, which also takes off that tick's run reduce (15).
func test_ultra_after_dash() -> bool:
	var player := await _setup(["DASH IS 1"])
	player.teleport(Vector2(160, 145))
	await Fixture.frames(tree, 1)
	Input.action_press(&"move_down")
	Input.action_press(&"move_right")
	await _b._hold([&"dash"], 1)
	var before := 0.0
	var after := 0.0
	var dashed := false
	for i in 40:
		await Fixture.frames(tree, 1)
		dashed = dashed or player._state == Player.State.DASH
		if dashed and player._state == Player.State.NORMAL and player.is_on_floor():
			before = player.velocity.x
			await Fixture.frames(tree, 1)
			after = player.velocity.x
			break
	Input.action_release(&"move_right")
	Input.action_release(&"move_down")
	return before > 214.0 and absf(after - (before - 15.0) * 1.2) <= 2.0 and player._ducking


func _all(world: PixelWorld, rect: Rect2i, material: StringName) -> bool:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if world.get_material_at(Vector2i(x, y)) != material:
				return false
	return true


## 512x1024: a rock floor rows 1000-1023, the player falling from (px, 40) under GRAVITY IS DOWN.
func _tall(px := 256.0) -> Player:
	var img := Fixture.image(512, 1024)
	img.fill_rect(Rect2i(0, 1000, 512, 24), Fixture.ROCK)
	var player: Player = Fixture.player()
	player.position = Vector2(px, 40)
	Fixture.make(tree, img, player)
	player.rules = Fixture.table(["GRAVITY IS DOWN"])
	await Fixture.frames(tree, 1)
	return player


func _fastest(player: Player, n: int) -> float:
	var fastest := 0.0
	for i in n:
		await Fixture.frames(tree, 1)
		fastest = maxf(fastest, player.velocity.y)
	return fastest


## Celeste's FastMaxFall: holding down at max fall raises the cap to 810; without it the cap stays 540.
func test_fast_fall_reaches_810() -> bool:
	var player := await _tall()
	Input.action_press(&"move_down")
	var fast := await _fastest(player, 50)
	Input.action_release(&"move_down")
	player = await _tall()
	var normal := await _fastest(player, 50)
	return fast >= 805.0 and fast <= 811.0 and normal <= 541.0


## Letting go eases the cap back to 540 at FAST_MAX_ACCEL (270/1013 s, under 20 frames).
func test_fast_fall_eases_back() -> bool:
	var player := await _tall()
	Input.action_press(&"move_down")
	for i in 60:
		await Fixture.frames(tree, 1)
		if player.velocity.y >= 805.0:
			break
	var reached := player.velocity.y >= 805.0
	Input.action_release(&"move_down")
	await Fixture.frames(tree, 20)
	return reached and player.velocity.y <= 541.0


## Box2D caps total speed at 960: fast fall gives way, so the sideways speed is never trimmed.
func test_fast_fall_keeps_sideways_speed() -> bool:
	var player := await _tall()
	player._max_fall = player.fast_max_fall
	player.velocity = Vector2(700, 700)
	await _b._hold([&"move_down", &"move_right"], 1)
	var reduced := 700.0 - player.run_reduce * player.air_mult / 60.0
	return player.velocity.x >= reduced - 1.0 and player.velocity.length() <= 960.5
