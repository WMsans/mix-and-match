extends RefCounted
# The player under the GRAVITY sentences: standing on walls, screen-relative controls, zero G and
# buoyancy.

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/world_fixture.gd")

const WALL_X := 48.0  # player centre standing on the left wall (rock x 0..39), 16x8 turned
const LEFT := ["GRAVITY IS LEFT", "JUMP IS 1", "JUMP NEED GROUND"] as Array[String]

var tree: SceneTree


## A `size` arena with `paint` drawn on it and the player at `at` under `lines`, after 30 frames.
func _setup(lines: Array[String], paint: Callable, at: Vector2, size := Vector2i(512, 256)) -> Player:
	var img := Fixture.image(size.x, size.y)
	paint.call(img)
	var player: Player = Fixture.player()
	player.position = at
	Fixture.make(tree, img, player)
	player.rules = Fixture.table(lines)
	await Fixture.frames(tree, 30)
	return player


func _left_wall(img: Image) -> void:
	img.fill_rect(Rect2i(0, 0, 40, img.get_height()), Fixture.ROCK)


## A rock floor rows 200-255 and a wall from x 480, as the step 2 player tests have.
func _floor(img: Image) -> void:
	img.fill_rect(Rect2i(0, 200, 512, 56), Fixture.ROCK)
	img.fill_rect(Rect2i(480, 0, 32, 200), Fixture.ROCK)


## A rock box 200 wide holding water from y 100 down to its floor at 240.
func _pool(img: Image) -> void:
	img.fill_rect(Rect2i(0, 240, 512, 16), Fixture.ROCK)
	img.fill_rect(Rect2i(92, 60, 8, 180), Fixture.ROCK)
	img.fill_rect(Rect2i(300, 60, 8, 180), Fixture.ROCK)
	img.fill_rect(Rect2i(100, 100, 200, 140), Fixture.WATER)


func _hold(actions: Array, n: int) -> void:
	for a in actions:
		Input.action_press(a)
	await Fixture.frames(tree, n)
	for a in actions:
		Input.action_release(a)


func test_gravity_left_walk_with_down_key() -> bool:
	var player := await _setup(LEFT, _left_wall, Vector2(100, 40))
	var on_wall := player.is_on_floor() and absf(player.position.x - WALL_X) <= 0.5
	var y0 := player.position.y
	await _hold([&"move_down"], 30)
	return on_wall and player.position.y - y0 > 50.0 and absf(player.position.x - WALL_X) <= 0.5


## Left/right walk nothing under GRAVITY IS LEFT: they're along gravity.
func test_gravity_left_ignores_side_keys() -> bool:
	var player := await _setup(LEFT, _left_wall, Vector2(100, 100))
	var p0 := player.position
	await _hold([&"move_right"], 30)
	return player.position.distance_to(p0) < 1.0


func test_jump_away_from_wall() -> bool:
	var player := await _setup(LEFT, _left_wall, Vector2(100, 100))
	var x0 := player.position.x
	var far := x0
	Input.action_press(&"jump")
	for i in 60:
		await Fixture.frames(tree, 1)
		far = maxf(far, player.position.x)
	Input.action_release(&"jump")
	return far - x0 >= 50.0 and far - x0 <= 58.0 and absf(player.position.x - x0) <= 0.5


func test_throw_up_is_screen_up() -> bool:
	var img := Fixture.image(512, 256)
	_left_wall(img)
	var player: Player = Fixture.player()
	player.position = Vector2(100, 60)
	var world := Fixture.make(tree, img, player)
	var ws := WordSystem.new()
	ws.world = world
	tree.root.add_child(ws)
	var matter := MatterSystem.new()
	matter.world = world
	matter.words = ws
	tree.root.add_child(matter)
	player.words = ws
	var table := Fixture.table(LEFT)
	matter.apply(table)
	player.rules = table
	await Fixture.frames(tree, 30)
	var w := Objects.add_word(ws, &"2", Vector2(42, 70), &"r")  # resting on the wall just below the player
	matter.apply(table)  # the new word falls left too
	await Fixture.frames(tree, 30)
	await _hold([&"grab"], 2)
	if player.carried != [w]:
		return false
	await Fixture.frames(tree, 2)
	var p0 := player.position
	await _hold([&"move_up", &"grab"], 2)
	# released on the first of those frames: the word starts clear of the turned hitbox, so it never shoves the player
	var clear := not Rect2(w.global_position - Vector2(Word.SIZE) / 2.0, Word.SIZE).intersects(
			Rect2(player.position - Vector2(player.body_size) / 2.0, player.body_size))
	var y0 := w.global_position.y
	await Fixture.frames(tree, 4)
	return (clear and w.is_inside_tree() and w.global_position.y < y0 - 8.0 and w.linear_velocity.y < 0.0
		and absf(player.position.x - p0.x) < 0.5)


## No GRAVITY sentence: the player hangs where it is and the walking keys do nothing.
func test_no_gravity_floats() -> bool:
	var player := await _setup(["JUMP IS 1"], _floor, Vector2(240, 100))
	var p0 := player.position
	await Fixture.frames(tree, 30)
	await _hold([&"move_right"], 15)
	await _hold([&"move_up"], 15)
	return player.position.distance_to(p0) < 1.0 and not player.is_on_floor()


## Zero G: jumping off the floor drifts up in a straight line, still moving a second later.
func test_zero_g_push_off_drifts() -> bool:
	var paint := func(img: Image) -> void: img.fill_rect(Rect2i(0, 1200, 256, 56), Fixture.ROCK)
	var player := await _setup(["JUMP IS 1"], paint, Vector2(128, 1192), Vector2i(256, 1256))
	var start := player.position
	await _hold([&"jump"], 2)
	await Fixture.frames(tree, 50)
	var y50 := player.position.y
	await Fixture.frames(tree, 10)
	return (absf(start.y - 1192.0) <= 0.5 and player.position.y < y50 - 30.0 and player.velocity.y < -100.0
		and absf(player.position.x - start.x) < 1.0)


## Ruling 17: in zero G a surface touched counts as GROUND, so JUMP NEED GROUND refills on reaching a wall.
func test_zero_g_wall_refills_ground_jump() -> bool:
	var paint := func(img: Image) -> void:
		img.fill_rect(Rect2i(0, 200, 512, 56), Fixture.ROCK)
		img.fill_rect(Rect2i(0, 0, 512, 40), Fixture.ROCK)
	var player := await _setup(["JUMP IS 1", "JUMP NEED GROUND"], paint, Vector2(240, 192))
	await _hold([&"jump"], 2)
	var spent := player.jump_state.charges == 0
	await Fixture.frames(tree, 120)  # drifts up to the ceiling at row 40
	return spent and player.position.y < 60.0 and player.jump_state.charges == 1


func test_floats_in_water() -> bool:
	var player := await _setup(["GRAVITY IS DOWN"], _pool, Vector2(200, 80))
	player.get_world_node().set_matter_rules(player.matter.materials)
	await Fixture.frames(tree, 240)
	var head := player.position.y - player.body_size.y / 2.0
	return player.is_in_liquid() and head < 100.0


## 45-degree diagonal water (WATER IS RIGHT + GRAVITY IS DOWN) still keeps the player afloat.
func test_floats_in_diagonal_water() -> bool:
	var player := await _setup(["GRAVITY IS DOWN", "WATER IS RIGHT"], _pool, Vector2(200, 80))
	player.get_world_node().set_matter_rules(player.matter.materials)
	await Fixture.frames(tree, 240)
	var head := player.position.y - player.body_size.y / 2.0
	return player.is_in_liquid() and head < 140.0 and not player.is_on_floor()


## WATER IS UP cancels its gravity: still water gives no buoyancy, only drag, and the player sinks.
func test_sinks_in_still_water() -> bool:
	var player := await _setup(["GRAVITY IS DOWN", "WATER IS UP"], _pool, Vector2(200, 80))
	player.get_world_node().set_matter_rules(player.matter.materials)
	await Fixture.frames(tree, 240)
	return player.is_on_floor() and absf(player.position.y - 232.0) <= 0.5


func _pool_with_bank(img: Image) -> void:
	img.fill_rect(Rect2i(0, 240, 512, 16), Fixture.ROCK)
	img.fill_rect(Rect2i(0, 100, 100, 140), Fixture.ROCK)
	img.fill_rect(Rect2i(300, 60, 8, 180), Fixture.ROCK)
	img.fill_rect(Rect2i(100, 100, 200, 140), Fixture.WATER)


## Swimming bypass prevention: entering deep water clears GROUND-only jump charges so JUMP cannot
## fire while submerged (or on buoyancy rebound) unless the button NEED that liquid (or has no NEED).
func test_no_jump_while_floating_in_water() -> bool:
	var player := await _setup(
		["GRAVITY IS DOWN", "JUMP IS 2", "JUMP NEED GROUND"], _pool_with_bank, Vector2(60, 88))
	player.get_world_node().set_matter_rules(player.matter.materials)
	var refilled := player.is_on_floor() and player.jump_state.charges == 2
	await _hold([&"move_right"], 45)
	await Fixture.frames(tree, 45)
	var floating := player.is_in_liquid() and not player.is_on_floor()
	var y0 := player.position.y
	await _hold([&"jump"], 10)
	return refilled and floating and player.jump_state.charges == 0 and player.position.y >= y0 - 4.0


## Plunging from a 60c ledge into water rebounds briefly above SWIM_DEPTH, but cleared charges still
## block jumping on the rebound.
func test_no_plunge_rebound_jump_in_water() -> bool:
	var paint := func(img: Image) -> void:
		img.fill_rect(Rect2i(0, 240, 512, 16), Fixture.ROCK)
		img.fill_rect(Rect2i(0, 40, 100, 200), Fixture.ROCK)
		img.fill_rect(Rect2i(300, 40, 8, 200), Fixture.ROCK)
		img.fill_rect(Rect2i(100, 100, 200, 140), Fixture.WATER)
	var player := await _setup(
		["GRAVITY IS DOWN", "JUMP IS 2", "JUMP NEED GROUND"], paint, Vector2(70, 32))
	player.get_world_node().set_matter_rules(player.matter.materials)
	var refilled := player.is_on_floor() and player.jump_state.charges == 2
	await _hold([&"move_right"], 20)
	var entered_water := false
	var min_y := 999.0
	for i in 90:
		if player.get_submerged_fraction() >= player.swim_depth:
			entered_water = true
		if entered_water:
			Input.action_press(&"jump")
			await Fixture.frames(tree, 1)
			Input.action_release(&"jump")
			min_y = minf(min_y, player.position.y)
		else:
			await Fixture.frames(tree, 1)
	return refilled and entered_water and player.jump_state.charges == 0 and min_y > 75.0


## 45-degree diagonal water (WATER IS RIGHT + GRAVITY IS DOWN) still lets the player swim upstream
## (east) to reach an exit ramp instead of pinning them against the west wall.
func test_swim_upstream_in_diagonal_water() -> bool:
	var player := await _setup(["GRAVITY IS DOWN", "WATER IS RIGHT"], _pool, Vector2(180, 80))
	player.get_world_node().set_matter_rules(player.matter.materials)
	await Fixture.frames(tree, 180)
	var x0 := player.position.x
	await _hold([&"move_right"], 90)
	return player.is_in_liquid() and player.position.x > x0 + 20.0


## Walking up a 45-degree ramp out of water exits liquid cleanly without jumping and refills GROUND.
func test_walk_up_ramp_out_of_water_refills_jump() -> bool:
	var paint := func(img: Image) -> void:
		img.fill_rect(Rect2i(0, 240, 512, 16), Fixture.ROCK)
		img.fill_rect(Rect2i(0, 100, 100, 140), Fixture.ROCK)
		img.fill_rect(Rect2i(300, 60, 8, 180), Fixture.ROCK)
		img.fill_rect(Rect2i(100, 100, 200, 140), Fixture.WATER)
		for dy in 40:
			img.fill_rect(Rect2i(100, 100 + dy, dy + 1, 1), Fixture.ROCK)
	var player := await _setup(
		["GRAVITY IS DOWN", "JUMP IS 2", "JUMP NEED GROUND"], paint, Vector2(200, 80))
	player.get_world_node().set_matter_rules(player.matter.materials)
	await Fixture.frames(tree, 120)
	var empty_in_water := player.is_in_liquid() and player.jump_state.charges == 0
	await _hold([&"move_left"], 90)
	return empty_in_water and not player.is_in_liquid() and player.is_on_floor() and player.jump_state.charges == 2


## JUMP NEED WATER both refills charges in water and permits jumping while submerged.
func test_jump_in_water_with_needs_water() -> bool:
	var player := await _setup(
		["GRAVITY IS DOWN", "JUMP IS 1", "JUMP NEED WATER"], _pool, Vector2(200, 80))
	player.get_world_node().set_matter_rules(player.matter.materials)
	await Fixture.frames(tree, 120)
	var floating := player.is_in_liquid() and player.jump_state.charges == 1
	var y0 := player.position.y
	await _hold([&"jump"], 10)
	return floating and player.position.y < y0 - 20.0


## Without any NEED sentence (second-layer flight), jumping in water still fires.
func test_jump_in_water_without_needs() -> bool:
	var player := await _setup(["GRAVITY IS DOWN", "JUMP IS 1"], _pool, Vector2(200, 80))
	player.get_world_node().set_matter_rules(player.matter.materials)
	await Fixture.frames(tree, 120)
	var floating := player.is_in_liquid() and player.jump_state.charges == 1
	var y0 := player.position.y
	await _hold([&"jump"], 10)
	return floating and player.position.y < y0 - 20.0


## Review Focus 5: the pool freezes around the floating player; it ends outside the ice.
func test_freeze_around_player_pushes_out() -> bool:
	var img := Fixture.image(512, 256)
	_pool(img)
	var player: Player = Fixture.player()
	player.position = Vector2(200, 80)
	var world := Fixture.make(tree, img, player)
	var ws := WordSystem.new()
	ws.world = world
	tree.root.add_child(ws)
	var matter := MatterSystem.new()
	matter.world = world
	matter.words = ws
	tree.root.add_child(matter)
	var floating := Fixture.table(["GRAVITY IS DOWN"])
	matter.apply(floating)
	player.rules = floating
	await Fixture.frames(tree, 240)
	var was_in := player.is_in_liquid()
	var cold := Fixture.table(["GRAVITY IS DOWN", "WATER IS COLD"])
	matter.apply(cold)
	player.rules = cold
	await Fixture.frames(tree, 300)
	var scan: Dictionary = world.scan_boxes([player.global_position], [Vector2(player.body_size)])
	return was_in and world.get_material_at(Vector2i(200, 150)) == &"ice" and scan.solid[0] == 0
