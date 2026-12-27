extends RefCounted
# Task 8's actions. The world, setup and input helpers are test_player_buttons.gd's: a rock floor
# (player centre y 192 standing, rows 184-199), a ledge at x 0..100 (centre y 128, rows 120-135) and
# a wall from x 480. Walls and sand are added per test.

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/world_fixture.gd")
const Buttons := preload("res://tests/test_player_buttons.gd")

var tree: SceneTree
var _b := Buttons.new()


func _setup(lines: Array[String], px := 240.0, block := Rect2i()) -> Player:
	_b.tree = tree
	return await _b._setup(lines, px, block)


func _tap(action: StringName) -> void:
	await _b._hold([action], 2)


## Taps `action` and watches `n` frames from the press; returns [x travel, highest rise].
func _watch(player: Player, action: StringName, n := 10) -> Array:
	var start := player.position
	var top := start.y
	Input.action_press(action)
	for i in n:
		await Fixture.frames(tree, 1)
		top = minf(top, player.position.y)
		if i == 1:
			Input.action_release(action)
	Input.action_release(action)
	return [player.position.x - start.x, start.y - top]


## Taps jump and returns the fewest jump charges seen at the end of a frame. Charges that refill
## every tick still read 0 right after the tick that spent one.
func _fewest_jump_charges(player: Player, n := 6) -> int:
	var fewest := player.jump_state.charges
	Input.action_press(&"jump")
	for i in n:
		await Fixture.frames(tree, 1)
		fewest = mini(fewest, player.jump_state.charges)
		if i == 1:
			Input.action_release(&"jump")
	Input.action_release(&"jump")
	return fewest


func _all(world: PixelWorld, rect: Rect2i, material: StringName) -> bool:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if world.get_material_at(Vector2i(x, y)) != material:
				return false
	return true


## 52 cells of burst, then about 10 of ground carry from END_DASH_SPEED.
func test_dash_distance() -> bool:
	var player := await _setup(["DASH IS 1", "DASH NEED GROUND"])
	var r := await _watch(player, &"dash", 30)
	return r[0] >= 58.0 and r[0] <= 68.0 and r[1] < 1.0


## Charges refill on the ground only, so in the air three presses dash and the fourth can't.
func test_one_charge_per_press() -> bool:
	var player := await _setup(["DASH IS 3", "DASH NEED GROUND"], 160.0)
	player.teleport(Vector2(30, 40))
	var moved := []
	for i in 4:
		var x0 := player.position.x
		await _tap(&"dash")
		await Fixture.frames(tree, 24)
		moved.append(player.position.x - x0)
	# the fourth only carries on at the last dash's end speed
	return moved[0] >= player.dash_len and moved[1] >= player.dash_len and moved[2] >= player.dash_len and absf(moved[3]) < 16.0


func test_dash_aims_up() -> bool:
	var player := await _setup(["DASH IS 1"])
	var y0 := player.position.y
	var top := y0
	Input.action_press(&"move_up")
	Input.action_press(&"dash")
	for i in 10:
		await Fixture.frames(tree, 1)
		top = minf(top, player.position.y)
	Input.action_release(&"dash")
	Input.action_release(&"move_up")
	return y0 - top >= 24.0


## Eight directions: up-right dashes up and right, 52/sqrt(2) along each.
func test_dash_diagonal_goes_diagonal() -> bool:
	var player := await _setup(["DASH IS 1"])
	var start := player.position
	var top := start.y
	Input.action_press(&"move_up")
	Input.action_press(&"move_right")
	Input.action_press(&"dash")
	for i in 14:
		await Fixture.frames(tree, 1)
		top = minf(top, player.position.y)
	Input.action_release(&"dash")
	Input.action_release(&"move_right")
	Input.action_release(&"move_up")
	return player.position.x - start.x >= 36.0 and start.y - top >= 36.0


## The default direction belongs to the action: JUMP IS DASH dashes the facing way, it doesn't jump.
func test_jump_is_dash_dashes_facing() -> bool:
	var player := await _setup(["JUMP IS 1", "JUMP IS DASH"])
	var r := await _watch(player, &"jump", 30)
	return r[0] >= 58.0 and r[0] <= 68.0 and r[1] < 1.0


## Two charges that refill on the ground: one press runs both actions (the dash, then the jump's
## rise) and spends exactly one. The dash keeps the player on the ground, so read the firing tick.
func test_both_actions_one_charge() -> bool:
	var player := await _setup(["JUMP IS 2", "JUMP NEED GROUND", "JUMP IS JUMP", "JUMP IS DASH"])
	var start := player.position
	var fewest := await _fewest_jump_charges(player, 3)
	var top := player.position.y
	var end_speed := -1.0  # the same press never supers: the dash ends at its own end speed
	for i in 30:
		await Fixture.frames(tree, 1)
		top = minf(top, player.position.y)
		if end_speed < 0.0 and player._state == Player.State.NORMAL:
			end_speed = absf(player.velocity.x)
	return (fewest == 1 and player.position.x - start.x >= 28.0 and start.y - top > 40.0
			and end_speed <= player.end_dash_speed + 1.0)


## A jump pressed during an air dash waits and happens when the dash ends (on the ground it supers).
func test_jump_during_dash_rises() -> bool:
	var player := await _setup(["DASH IS 1", "JUMP IS 1"])
	player.teleport(Vector2(160, 100))
	await Fixture.frames(tree, 10)  # past super grace (0.1 s) since leaving the floor
	var start := player.position
	Input.action_press(&"dash")
	await Fixture.frames(tree, 1)
	Input.action_release(&"dash")
	Input.action_press(&"jump")
	var top := start.y
	var dx := -1.0
	var dashed := false
	for i in 40:
		await Fixture.frames(tree, 1)
		top = minf(top, player.position.y)
		if i == 1:
			Input.action_release(&"jump")
		if player._state == Player.State.DASH:
			dashed = true
		elif dashed and dx < 0.0:  # the dash (freeze and burst) is over
			dx = player.position.x - start.x
	Input.action_release(&"jump")
	return dx >= 46.0 and dx <= 60.0 and start.y - top > 46.0


## On the ledge facing a tall sand column at x 60..90. On the dig's tick, before the cells move, the
## hitbox rows are air out to 32 cells past the front edge (x 44 + 32) and the sand beyond is left.
## The sand then falls into the bore at once, and the dig still carries the player its 32 cells.
func test_dig_bores_sand() -> bool:
	var player := await _setup(["JUMP IS 1", "JUMP IS DIG"], 40.0)
	var world := player.get_world_node()
	world.fill_rect(Rect2i(60, 72, 31, 64), &"sand")
	await Fixture.frames(tree, 2)
	var x0 := player.position.x
	var bored := []
	var check := func() -> void:  # bodies_stepped: after the player's tick, before the cell sim's
		if bored.is_empty() and player.get_body_position().x > x0 + 1.0:
			bored.append(_all(world, Rect2i(60, 120, 16, 16), &"air")
					and _all(world, Rect2i(78, 120, 10, 16), &"sand"))
	world.bodies_stepped.connect(check)
	var r := await _watch(player, &"jump", 9)
	world.bodies_stepped.disconnect(check)
	return bored == [true] and r[0] >= 28.0 and r[0] <= 40.0


func test_dig_leaves_rock() -> bool:
	var wall := Rect2i(256, 100, 8, 100)
	var player := await _setup(["JUMP IS 1", "JUMP IS DIG"], 240.0, wall)
	await _tap(&"jump")
	await Fixture.frames(tree, 8)
	return _all(player.get_world_node(), wall, &"rock") and player.position.x < 252.5


## Flush with the wall at x 480: holding the button and up climbs, and after a second it lets go.
func test_climb_wall() -> bool:
	var player := await _setup(["DASH IS 1", "DASH IS CLIMB", "DASH NEED GROUND"], 476.0)
	var y0 := player.position.y
	var top := y0
	Input.action_press(&"dash")
	Input.action_press(&"move_up")
	for i in 60:
		await Fixture.frames(tree, 1)
		top = minf(top, player.position.y)
	var fell := false
	for i in 18:  # to 1.3 s; it climbs to the world's top (184 cells), so it may land again by then
		await Fixture.frames(tree, 1)
		fell = fell or player.position.y > top + 10.0
	Input.action_release(&"move_up")
	Input.action_release(&"dash")
	return y0 - top >= 95.0 and fell


## Tapping climb repeatedly on the floor next to a wall cannot stack stamina past climb_time (1.0 s).
func test_climb_floor_tapping_does_not_stack() -> bool:
	var player := await _setup(["DASH IS 1", "DASH IS CLIMB", "DASH NEED GROUND"], 476.0)
	for i in 5:
		await _tap(&"dash")
		await Fixture.frames(tree, 1)
	var y0 := player.position.y
	var top := y0
	Input.action_press(&"dash")
	Input.action_press(&"move_up")
	await Fixture.frames(tree, 2)
	var capped := player._climb > 0.0 and player._climb <= player.climb_time + 0.001
	for i in 58:
		await Fixture.frames(tree, 1)
		top = minf(top, player.position.y)
	var fell := false
	for i in 24:
		await Fixture.frames(tree, 1)
		top = minf(top, player.position.y)
		fell = fell or player.position.y > top + 10.0
	Input.action_release(&"move_up")
	Input.action_release(&"dash")
	return capped and y0 - top >= 95.0 and y0 - top <= 110.0 and fell


## Legitimate multi-charge climb (DASH IS 2 + DASH IS CLIMB + DASH NEED GROUND) chains mid-wall to 2.0 s.
func test_climb_two_charges_chains() -> bool:
	var player := await _setup(["DASH IS 2", "DASH IS CLIMB", "DASH NEED GROUND"], 476.0)
	var y0 := player.position.y
	var top := y0
	Input.action_press(&"dash")
	Input.action_press(&"move_up")
	for i in 30:  # 0.5 s on the first charge: off the floor, ~0.5 s left
		await Fixture.frames(tree, 1)
		top = minf(top, player.position.y)
	Input.action_release(&"dash")
	await Fixture.frames(tree, 2)
	Input.action_press(&"dash")  # spends the second charge mid-wall: ~1.5 s remaining (2.0 s total)
	await Fixture.frames(tree, 2)
	var stacked := player._climb > player.climb_time + 0.3 and player.dash_state.charges == 0
	for i in 84:  # total ~1.93 s climbing; reaches the ceiling (184 cells) and holds past 1.0 s
		await Fixture.frames(tree, 1)
		top = minf(top, player.position.y)
	var still_climbing := player._state == Player.State.CLIMB
	var fell := false
	for i in 24:  # past 2.0 s total, stamina runs out and it falls
		await Fixture.frames(tree, 1)
		fell = fell or (player._state == Player.State.NORMAL and player.position.y > top + 10.0)
	Input.action_release(&"move_up")
	Input.action_release(&"dash")
	return stacked and still_climbing and y0 - top >= 170.0 and fell


## Holding climb on the floor before going up gets no refill: one charge is one climb.
func test_climb_floor_hold_does_not_refill() -> bool:
	var player := await _setup(["DASH IS 1", "DASH IS CLIMB", "DASH NEED GROUND"], 476.0)
	Input.action_press(&"dash")
	await Fixture.frames(tree, 6)
	Input.action_press(&"move_up")
	await Fixture.frames(tree, 30)
	var up := player._state == Player.State.CLIMB and not player.is_on_floor()
	var spent := player.dash_state.charges == 0
	Input.action_release(&"dash")
	await Fixture.frames(tree, 2)
	Input.action_press(&"dash")
	await Fixture.frames(tree, 2)
	var again := player._state == Player.State.CLIMB
	Input.action_release(&"move_up")
	Input.action_release(&"dash")
	return up and spent and not again


## CLIMB on both buttons: a press of one adds to the climb the other has left, never cuts it.
func test_climb_two_buttons_add_up() -> bool:
	var player := await _setup(["DASH IS 1", "DASH IS 3", "DASH IS CLIMB", "DASH NEED GROUND",
			"JUMP IS 1", "JUMP IS CLIMB", "JUMP NEED GROUND"], 476.0)
	Input.action_press(&"move_up")
	for i in 4:
		Input.action_press(&"dash")
		await Fixture.frames(tree, 2)
		if i < 3:
			Input.action_release(&"dash")
			await Fixture.frames(tree, 1)
	var before := player._climb
	Input.action_press(&"jump")
	await Fixture.frames(tree, 2)
	var after := player._climb
	Input.action_release(&"move_up")
	Input.action_release(&"dash")
	Input.action_release(&"jump")
	return before > 3.5 and after > before + 0.9 and after <= 5.0


## JUMP + CLIMB on flat floor: the floor underfoot is not a climb surface, so the jump runs.
func test_jump_climb_jumps() -> bool:
	var player := await _setup(["JUMP IS 1", "JUMP IS JUMP", "JUMP IS CLIMB"])
	var y0 := player.position.y
	var top := y0
	Input.action_press(&"jump")
	for i in 25:
		await Fixture.frames(tree, 1)
		top = minf(top, player.position.y)
	Input.action_release(&"jump")
	return y0 - top >= 50.0


## JUMP + GLIDE on one button: the floor jump also starts the glide, so the fall stays capped.
func test_jump_glide_glides() -> bool:
	var player := await _setup(["JUMP IS 1", "JUMP IS JUMP", "JUMP IS GLIDE"])
	var y0 := player.position.y
	var top := y0
	Input.action_press(&"jump")
	for i in 35:
		await Fixture.frames(tree, 1)
		top = minf(top, player.position.y)
	var v := player.velocity.y
	var airborne := not player.is_on_floor()
	Input.action_release(&"jump")
	return y0 - top >= 50.0 and airborne and v >= player.glide_fall - 1.0 and v <= player.glide_fall + 1.0


func test_glide_slow_fall() -> bool:
	var player := await _setup(["JUMP IS 1", "JUMP IS GLIDE"])
	player.teleport(Vector2(240, 40))
	Input.action_press(&"jump")
	await Fixture.frames(tree, 30)
	var v := player.velocity.y
	var airborne := not player.is_on_floor()
	Input.action_release(&"jump")
	return airborne and v >= player.glide_fall - 1.0 and v <= player.glide_fall + 1.0


## An 8-cell rock wall 20 cells right of the centre: the blink lands 48 cells on and spends a charge.
func test_blink_through_thin_wall() -> bool:
	var player := await _setup(["JUMP IS 1", "JUMP IS BLINK"], 240.0, Rect2i(260, 100, 8, 100))
	var x0 := player.position.x
	var fewest := await _fewest_jump_charges(player)
	return absf(player.position.x - x0 - 48.0) <= 1.0 and fewest == 0


func test_blink_refuses_bedrock() -> bool:
	for kind: StringName in [&"bedrock", &"bedrock_loam", &"bedrock_gravel"]:
		var player := await _setup(["JUMP IS 1", "JUMP IS BLINK"])
		player.get_world_node().fill_rect(Rect2i(260, 100, 8, 100), kind)
		await Fixture.frames(tree, 2)
		var walled := player.get_world_node().get_material_at(Vector2i(262, 150)) == kind
		var x0 := player.position.x
		var fewest := await _fewest_jump_charges(player)
		if not walled or absf(player.position.x - x0) > 0.5 or fewest != 1:
			printerr("blinked through %s (wall there: %s)" % [kind, walled])
			return false
		for child in tree.root.get_children():
			child.free()
	return true


## A player as `_setup` makes it, with grates: [rect, drop] each.
func _setup_grates(grates: Array, px := 240.0, py := 0.0) -> Player:
	var player := await _setup(["JUMP IS 1", "JUMP IS BLINK"], px)
	var words := WordSystem.new()
	words.world = player.get_world_node()
	tree.root.add_child(words)
	var objects := ObjectSystem.new()
	objects.world = words.world
	objects.words = words
	objects.player = player
	tree.root.add_child(objects)
	for g: Array in grates:
		Objects.add_grate(objects, g[0], g[1], &"r")
	player.objects = objects
	if py != 0.0:
		player.teleport(Vector2(px, py))
	await Fixture.frames(tree, 20)
	return player


## The box of a player standing at y 192 covers rows 184-199: a grate anywhere across its path refuses the
## blink, even one the centre line misses, and a one-way grate too.
func test_blink_refuses_grates() -> bool:
	for g: Array in [[Rect2i(260, 100, 4, 100), false], [Rect2i(260, 100, 4, 100), true], [Rect2i(260, 180, 4, 8), false],
			[Rect2i(270, 198, 2, 2), true]]:
		var player := await _setup_grates([g])
		var x0 := player.position.x
		var fewest := await _fewest_jump_charges(player)
		if absf(player.position.x - x0) > 0.5 or fewest != 1:
			printerr("blinked through the grate %s (x %.1f -> %.1f)" % [g, x0, player.position.x])
			return false
		for child in tree.root.get_children():
			child.free()
	return true


## A crate's cells on the centre line count towards blink_through like rock, once each: 20 of them, or 12
## behind 8 of rock, refuse the blink; 16, or 12 around 4 of rock, let it through. Landing inside one is refused.
func test_blink_counts_crates() -> bool:
	for c: Array in [[Rect2i(256, 180, 20, 20), Rect2i(), false], [Rect2i(268, 180, 12, 20), Rect2i(260, 100, 8, 100), false],
			[Rect2i(282, 180, 20, 20), Rect2i(), false], [Rect2i(256, 180, 16, 20), Rect2i(), true],
			[Rect2i(256, 180, 12, 20), Rect2i(268, 100, 4, 100), true]]:
		var player := await _setup_grates([])
		if c[1].has_area():
			player.get_world_node().fill_rect(c[1], &"rock")
		Objects.add_crate(player.objects, c[0], &"wood", &"r")
		await Fixture.frames(tree, 5)
		var x0 := player.position.x
		var fewest := await _fewest_jump_charges(player)
		if absf(player.position.x - x0 - (48.0 if c[2] else 0.0)) > 1.0 or fewest != (0 if c[2] else 1):
			printerr("crate %s, rock %s: x %.1f -> %.1f, fewest charges %d" % [c[0], c[1], x0, player.position.x, fewest])
			return false
		for child in tree.root.get_children():
			child.free()
	return true


## Grates the box only runs along, under the feet or over the head, don't stop it; nor does one past the landing.
func test_blink_runs_along_grates() -> bool:
	var player := await _setup_grates([[Rect2i(200, 170, 120, 4), false], [Rect2i(200, 150, 120, 4), true],
			[Rect2i(330, 100, 4, 100), false]], 240.0, 162.0)
	var x0 := player.position.x
	var fewest := await _fewest_jump_charges(player)
	if absf(player.position.x - x0 - 48.0) > 1.0 or fewest != 0:
		printerr("no blink along the grates: x %.1f -> %.1f, at y %.1f" % [x0, player.position.x, player.position.y])
		return false
	return true


## A loose JUMP IS 2 on the floor ahead (not wired to the player's rules): dashing into JUMP knocks
## it loose.
func test_dash_knocks_word() -> bool:
	var player := await _setup(["DASH IS 1"])
	var ws := WordSystem.new()
	ws.world = player.get_world_node()
	tree.root.add_child(ws)
	player.words = ws
	var jump := Objects.add_word(ws, &"JUMP", Vector2(256, 192), &"r")
	var is_ := Objects.add_word(ws, &"IS", Vector2(273, 192), &"r")
	Objects.add_word(ws, &"2", Vector2(290, 192), &"r")
	await Fixture.frames(tree, 30)
	var linked: bool = jump.links[Word.RIGHT] == is_
	await _tap(&"dash")
	await Fixture.frames(tree, 10)
	return linked and jump.links.all(func(l: Variant) -> bool: return l == null)


## A sideways dash ends at END_DASH_SPEED (less this tick's friction), then slows to a stop with nothing held.
func test_dash_ends_at_end_speed() -> bool:
	var player := await _setup(["DASH IS 1"])
	Input.action_press(&"dash")
	var after := 0.0
	for i in 20:
		await Fixture.frames(tree, 1)
		if i == 1:
			Input.action_release(&"dash")
		if player._state == Player.State.NORMAL and after == 0.0 and i > 2:
			after = player.velocity.x
	Input.action_release(&"dash")
	await Fixture.frames(tree, 30)
	return (after >= player.end_dash_speed - player.run_accel / 60.0 - 1.0 and after <= player.end_dash_speed
			and absf(player.velocity.x) < 1.0)


## An up dash rises its 52 cells, then carries on at 0.75 of END_DASH_SPEED under AutoJump: about 62.
func test_up_dash_carries() -> bool:
	var player := await _setup(["DASH IS 1"])
	var y0 := player.position.y
	var top := y0
	Input.action_press(&"move_up")
	Input.action_press(&"dash")
	for i in 50:
		await Fixture.frames(tree, 1)
		top = minf(top, player.position.y)
	Input.action_release(&"dash")
	Input.action_release(&"move_up")
	return y0 - top >= 59.0 and y0 - top <= 66.0


## DASH IS 1 + DASH IS 3 (4 charges) mashed in the air, a press every 4 frames (a dash takes 12): presses
## during a dash wait for it to end, so the four chain past four bursts (208).
func test_dash_chain() -> bool:
	var player := await _setup(["DASH IS 1", "DASH IS 3", "DASH NEED GROUND"], 160.0)
	player.teleport(Vector2(100, 40))
	await Fixture.frames(tree, 1)
	var x0 := player.position.x
	for i in 4:
		await _tap(&"dash")
		await Fixture.frames(tree, 2)
	await Fixture.frames(tree, 60)
	return player.position.x - x0 >= 4.0 * player.dash_len and player.dash_state.charges == 0
