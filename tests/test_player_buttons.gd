extends RefCounted

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/world_fixture.gd")

const FLOOR_Y := 192.0  # player centre standing on the floor (rows 200-255)
const LEDGE_Y := 128.0  # player centre standing on the ledge (rows 136-199, x 0..100)

var tree: SceneTree


## 512x256 world: rock floor rows 200-255, a 64-high ledge at x 0..100, a wall from x=480 (plus an
## optional rock `block`); the player standing at `px` (on the ledge when px < 100) with `lines` and
## GRAVITY IS DOWN as rules.
func _setup(lines: Array[String], px := 240.0, block := Rect2i()) -> Player:
	var img := Fixture.image(512, 256)
	img.fill_rect(Rect2i(0, 200, 512, 56), Fixture.ROCK)
	img.fill_rect(Rect2i(0, 136, 100, 64), Fixture.ROCK)
	img.fill_rect(Rect2i(480, 0, 32, 200), Fixture.ROCK)
	img.fill_rect(block, Fixture.ROCK)
	var player: Player = Fixture.player()
	player.position = Vector2(px, LEDGE_Y if px < 100.0 else FLOOR_Y)
	Fixture.make(tree, img, player)
	var rules: Array[String] = ["GRAVITY IS DOWN"]
	rules.append_array(lines)
	player.rules = Fixture.table(rules)
	await Fixture.frames(tree, 10)
	return player


## Presses `actions`, waits `n` physics frames, releases them; always releases.
func _hold(actions: Array, n: int) -> void:
	for a in actions:
		Input.action_press(a)
	await Fixture.frames(tree, n)
	for a in actions:
		Input.action_release(a)


func _tap(action: StringName) -> void:
	await _hold([action], 2)


## Holds jump for `n` frames from where the player is; returns [highest rise, x drift].
func _peak(player: Player, n := 50) -> Array:
	var start := player.position
	var top := start.y
	var drift := 0.0
	Input.action_press(&"jump")
	for i in n:
		await Fixture.frames(tree, 1)
		top = minf(top, player.position.y)
		drift = maxf(drift, absf(player.position.x - start.x))
	Input.action_release(&"jump")
	return [start.y - top, drift]


func test_no_count_no_jump() -> bool:
	var player := await _setup([])
	await _tap(&"jump")
	await Fixture.frames(tree, 18)
	return absf(player.position.y - FLOOR_Y) <= 0.5


func test_jump_height() -> bool:
	var player := await _setup(["JUMP IS 1", "JUMP NEED GROUND"])
	var rise: float = (await _peak(player))[0]
	return rise >= 52.0 and rise <= 56.0


## Holding a direction while jumping keeps the 53-cell rise: Box2D's 960 speed cap must
## not trim the vertical component against the horizontal run speed.
func test_running_jump_height() -> bool:
	var player := await _setup(["JUMP IS 1", "JUMP NEED GROUND"])
	Input.action_press(&"move_right")
	await Fixture.frames(tree, 2)
	var rise: float = (await _peak(player))[0]
	Input.action_release(&"move_right")
	return rise >= 52.0 and rise <= 56.0


## A jump pressed mid-dash while running right supers, and a held super still rises the full 53 cells:
## the horizontal speed must not take from the rise.
func test_running_dash_jump_height() -> bool:
	var player := await _setup(["DASH IS 1", "JUMP IS 1"])
	Input.action_press(&"move_right")
	Input.action_press(&"dash")
	await Fixture.frames(tree, 1)
	Input.action_release(&"dash")
	var start := player.position
	Input.action_press(&"jump")
	var top := start.y
	for i in 50:
		await Fixture.frames(tree, 1)
		top = minf(top, player.position.y)
		if i == 20:
			Input.action_release(&"jump")
	Input.action_release(&"jump")
	Input.action_release(&"move_right")
	var rise := start.y - top
	return rise >= 52.0 and rise <= 56.0


func test_one_charge_no_air_jump() -> bool:
	var player := await _setup(["JUMP IS 1", "JUMP NEED GROUND"])
	await _tap(&"jump")
	for i in 20:
		if player.velocity.y >= 0.0:
			break
		await Fixture.frames(tree, 1)
	var air := not player.is_on_floor()
	await _tap(&"jump")
	var up := false
	for i in 6:
		up = up or player.velocity.y < 0.0
		await Fixture.frames(tree, 1)
	return air and not up


## Two charges and NEED GROUND: the second press mid-air restores jump speed, a third does nothing.
## The first press is a tap, so gravity has slowed it by the second.
func test_two_charges_double_jump() -> bool:
	var player := await _setup(["JUMP IS 2", "JUMP NEED GROUND"])
	await _tap(&"jump")
	await Fixture.frames(tree, 3)
	var before := player.velocity.y
	var fastest := before
	Input.action_press(&"jump")
	for i in 3:
		await Fixture.frames(tree, 1)
		fastest = minf(fastest, player.velocity.y)
	Input.action_release(&"jump")
	for i in 20:
		if player.velocity.y >= 0.0:
			break
		await Fixture.frames(tree, 1)
	await _tap(&"jump")
	var third := false
	for i in 6:
		third = third or player.velocity.y < 0.0
		await Fixture.frames(tree, 1)
	return before > -200.0 and fastest <= -player.jump_speed + 1.0 and not third


func test_no_needs_flight() -> bool:
	var player := await _setup(["JUMP IS 1"])
	var y0 := player.position.y
	for i in 5:
		await _hold([&"jump"], 12)
	return y0 - player.position.y > 150.0


func test_needs_wall() -> bool:
	var player := await _setup(["JUMP IS 1", "JUMP NEED WALL"], 440.0)
	await _tap(&"jump")
	await Fixture.frames(tree, 18)
	var open_floor := absf(player.position.y - FLOOR_Y) <= 0.5
	await _hold([&"move_right"], 15)
	var at_wall := player.position.x > 470.0
	Input.action_press(&"move_right")
	await Fixture.frames(tree, 2)
	var r: Array = await _peak(player, 20)
	Input.action_release(&"move_right")
	return open_floor and at_wall and r[0] > 40.0


func test_rebind_without_count_does_nothing() -> bool:
	var player := await _setup(["DASH IS CLIMB"], 470.0)
	await _hold([&"move_right"], 5)
	await _hold([&"dash", &"move_up"], 30)
	return absf(player.position.y - FLOOR_Y) <= 0.5


## Runs right off the ledge; returns the player's y `a` and `b` frames after it left the floor.
func _walk_off(player: Player, a: int, b: int) -> Array:
	var ys := []
	Input.action_press(&"move_right")
	var left := -1
	for i in 60:
		await Fixture.frames(tree, 1)
		if left < 0 and not player.is_on_floor():
			left = i
		if left >= 0 and i - left in [a, b]:
			ys.append(player.position.y)
		if ys.size() == 2:
			break
	Input.action_release(&"move_right")
	return ys


func test_coyote_air_walk() -> bool:
	var player := await _setup(["COYOTE IS 1"], 80.0)
	var ys := await _walk_off(player, 5, 24)  # 0.08 s and 0.4 s; it air-walks 0.24 s
	return ys.size() == 2 and absf(ys[0] - LEDGE_Y) <= 1.0 and ys[1] - LEDGE_Y > 10.0


## Checked at 0.3 s, not 0.4: by 0.4 s the jump has already landed on the floor 64 cells below,
## where velocity.y is 0. At 0.3 s a jump that started an air-walk would still hang level.
func test_jump_does_not_start_air_walk() -> bool:
	var player := await _setup(["JUMP IS 1", "COYOTE IS 5"], 80.0)
	Input.action_press(&"move_right")
	await Fixture.frames(tree, 2)
	await _tap(&"jump")
	await Fixture.frames(tree, 16)  # 0.3 s after the press
	Input.action_release(&"move_right")
	return not player.is_on_floor() and player.velocity.y > 0.0


func test_jump_up_reaches_100() -> bool:
	var player := await _setup(["JUMP IS 1", "JUMP IS UP"])
	var r: Array = await _peak(player)
	return r[0] >= 96.0 and r[0] <= 106.0 and r[1] <= 24.0


## Ruling 7: holding a direction doesn't push a JUMP IS UP sideways before the apex. Drift counts
## from the tick the jump fired (the press shows one tick late, so the player walks that tick first).
func test_jump_up_holding_right_stays_straight() -> bool:
	var player := await _setup(["JUMP IS 1", "JUMP IS UP"])
	Input.action_press(&"move_right")
	Input.action_press(&"jump")
	var x0 := NAN
	var y0 := player.position.y
	var top := y0
	for i in 40:
		await Fixture.frames(tree, 1)
		if is_nan(x0) and player.velocity.y < 0.0:
			x0 = player.position.x
		top = minf(top, player.position.y)
		if not is_nan(x0) and player.velocity.y >= 0.0:
			break
	var drift := absf(player.position.x - x0)
	Input.action_release(&"jump")
	Input.action_release(&"move_right")
	return not is_nan(x0) and y0 - top >= 96.0 and drift <= 24.0


## Jump (spending the one charge), then press about 3 frames before landing: the press waits at 0
## charges and fires when landing refills it.
func test_jump_buffer() -> bool:
	var player := await _setup(["JUMP IS 1", "JUMP NEED GROUND"])
	await _tap(&"jump")
	var waiting := false
	for i in 60:
		await Fixture.frames(tree, 1)
		if player.velocity.y > 0.0 and FLOOR_Y - player.position.y <= 3.0 * player.velocity.y / 60.0:
			waiting = not player.is_on_floor() and player.jump_state.charges == 0
			break
	await _tap(&"jump")
	var up := false
	for i in 8:
		up = up or player.velocity.y < -0.7 * player.jump_speed
		await Fixture.frames(tree, 1)
	return waiting and up


## Ruling 8: resting against a wall with no input still touches WALL. It starts flush with the wall
## and never pushes, so no charge was stored by pushing.
func test_needs_wall_resting() -> bool:
	var player := await _setup(["JUMP IS 1", "JUMP NEED WALL"], 476.0)
	var resting := absf(player.position.x - 476.0) < 0.5 and not player.is_on_wall()
	var r: Array = await _peak(player, 20)
	return resting and r[0] > 40.0


## The head overlaps a block's corner by 2 cells: the jump slides past it instead of stopping.
func test_ceiling_corner_correction() -> bool:
	var player := await _setup(["JUMP IS 1"], 240.0, Rect2i(242, 140, 60, 20))
	var r: Array = await _peak(player)
	return r[0] > 52.0 and r[1] <= 4.0


## Standing on rock with an ice cell just above the head (on the ring) and sand two cells to the left
## (off it). The floor under the ring's corners is not a wall (Ruling 8 reads the side columns only).
func test_touching_ring() -> bool:
	var player := await _setup([])
	var world := player.get_world_node()
	world.fill_rect(Rect2i(240, 183, 1, 1), &"ice")
	world.fill_rect(Rect2i(226, 196, 8, 4), &"sand")  # ends at x 233; the ring is x 235..244
	await Fixture.frames(tree, 2)
	var t := player.touching()
	return t.has(&"GROUND") and t.has(&"ROCK") and t.has(&"ICE") and not t.has(&"SAND") and not t.has(&"WALL")


## Review Focus 5: pulling the 1 out of a loose JUMP IS 1 takes jump away until it is snapped back.
## The player grabs walking left into the 1, so the walk can't carry it out of reach.
func test_carrying_the_one_disables_jump() -> bool:
	var player := await _setup([], 256.0)
	var ws := WordSystem.new()
	ws.world = player.get_world_node()
	tree.root.add_child(ws)
	player.words = ws
	ws.rules_changed.connect(player.set_rules)
	for spec: Array in [[&"GRAVITY", 300], [&"IS", 316], [&"DOWN", 332]]:
		Objects.add_fixed(ws, spec[0], Vector2(spec[1], 20))
	Objects.add_word(ws, &"JUMP", Vector2(200, 192), &"r")
	var is_ := Objects.add_word(ws, &"IS", Vector2(217, 192), &"r")
	var one := Objects.add_word(ws, &"1", Vector2(234, 192), &"r")
	await Fixture.frames(tree, 30)
	var live := player.rules.describe() == PackedStringArray(["GRAVITY IS DOWN", "JUMP IS 1"])
	await _hold([&"move_down", &"grab"], 2)  # down pulls just the one
	await _hold([&"move_right"], 10)
	await Fixture.frames(tree, 10)
	var held := player.carried == [one] and player.rules.describe() == PackedStringArray(["GRAVITY IS DOWN"]) and player.jump_state.charges == 0
	var y0 := player.position.y
	await _tap(&"jump")
	await Fixture.frames(tree, 18)
	var grounded := absf(player.position.y - y0) <= 0.5
	if not held:
		return false
	ws.release(player.carried, is_.global_position + Vector2(16, 0), Vector2.ZERO)
	player.carried = []
	await Fixture.frames(tree, 30)
	var back := player.rules.describe() == PackedStringArray(["GRAVITY IS DOWN", "JUMP IS 1"])
	var rise: float = (await _peak(player, 20))[0]
	return live and held and grounded and back and rise > 40.0


## Letting go early cuts the var-jump hold: a tap is a short hop, well under the held 53.
func test_tap_is_short_hop() -> bool:
	var player := await _setup(["JUMP IS 1", "JUMP NEED GROUND"])
	var y0 := player.position.y
	var top := y0
	Input.action_press(&"jump")
	for i in 40:
		await Fixture.frames(tree, 1)
		if i == 1:
			Input.action_release(&"jump")
		top = minf(top, player.position.y)
	return y0 - top >= 12.0 and y0 - top <= 30.0


## Walking speeds up over a few ticks instead of jumping to RUN_SPEED, then holds it.
func test_run_ramps_up() -> bool:
	var player := await _setup([])
	Input.action_press(&"move_right")
	await Fixture.frames(tree, 2)
	var early := player.velocity.x
	await Fixture.frames(tree, 10)
	var later := player.velocity.x
	Input.action_release(&"move_right")
	return early > 0.0 and early < player.run_speed * 0.75 and absf(later - player.run_speed) < 1.0


## A long fall levels off at MAX_FALL.
func test_fall_capped() -> bool:
	var img := Fixture.image(64, 1400)
	img.fill_rect(Rect2i(0, 1380, 64, 20), Fixture.ROCK)
	var player: Player = Fixture.player()
	player.position = Vector2(32, 20)
	Fixture.make(tree, img, player)
	player.rules = Fixture.table(["GRAVITY IS DOWN"])
	var fastest := 0.0
	for i in 90:
		await Fixture.frames(tree, 1)
		fastest = maxf(fastest, player.velocity.y)
	return fastest > player.max_fall - 1.0 and fastest < player.max_fall + 1.0


## A held jump at run speed lands back on its own level about 127 cells on.
func test_running_jump_reach() -> bool:
	var player := await _setup(["JUMP IS 1", "JUMP NEED GROUND"], 120.0)
	Input.action_press(&"move_right")
	await Fixture.frames(tree, 12)
	var x0 := player.position.x
	Input.action_press(&"jump")
	await Fixture.frames(tree, 3)
	for i in 80:
		await Fixture.frames(tree, 1)
		if player.is_on_floor():
			break
	Input.action_release(&"jump")
	Input.action_release(&"move_right")
	var reach := player.position.x - x0
	return reach >= 120.0 and reach <= 135.0


## Holding jump into a low ceiling: the hold ends on the bump and the player falls back at once.
func test_held_jump_leaves_ceiling() -> bool:
	var player := await _setup(["JUMP IS 1", "JUMP NEED GROUND"], 240.0, Rect2i(200, 150, 80, 10))
	Input.action_press(&"jump")
	var landed := -1
	for i in 40:
		await Fixture.frames(tree, 1)
		if i > 3 and player.is_on_floor():
			landed = i
			break
	Input.action_release(&"jump")
	return landed > 0 and landed < 22


## A gap no wider than the air-walk is crossed level, also far from the origin where positions are rounded:
## the player must not catch on the far edge,
## not even in a tunnel as high as itself, with no room to step up.
func test_air_walk_lands_on_the_far_ledge() -> bool:
	var ok := true
	for at: Array in [[100, false], [4500, false], [100, true], [4500, true]]:
		var x: int = at[0]
		var img := Fixture.image(x + 300, 256)
		if at[1]:
			img.fill_rect(Rect2i(0, 0, x + 300, 84), Fixture.ROCK)
		img.fill_rect(Rect2i(0, 100, x, 156), Fixture.ROCK)
		img.fill_rect(Rect2i(x + 40, 100, 260, 156), Fixture.ROCK)
		var player: Player = Fixture.player()
		player.position = Vector2(x - 60, 92)
		var world := Fixture.make(tree, img, player)
		player.rules = Fixture.table(["GRAVITY IS DOWN", "COYOTE IS 3"])
		await Fixture.frames(tree, 10)
		await _hold([&"move_right"], 60)
		if player.position.x < x + 60 or absf(player.position.y - 92) > 1.0:
			printerr("gap at x %d, tunnel %s: ended at %s" % [x, at[1], player.position])
			ok = false
		world.free()
		player.free()
	return ok


## A world whose floor height at each column is `heights.call(x)`, the player standing at column `px`.
func _setup_terrain(heights: Callable, px: float, lines: Array[String]) -> Player:
	var img := Fixture.image(512, 512)
	for x in 512:
		var top: int = heights.call(x)
		img.fill_rect(Rect2i(x, top, 1, 512 - top), Fixture.ROCK)
	var player: Player = Fixture.player()
	var top := 512
	for x in range(floori(px - 4.0), ceili(px + 4.0)):
		top = mini(top, heights.call(x))
	player.position = Vector2(px, top - 8)
	Fixture.make(tree, img, player)
	var rules: Array[String] = ["GRAVITY IS DOWN"]
	rules.append_array(lines)
	player.rules = Fixture.table(rules)
	await Fixture.frames(tree, 10)
	return player


## Walking down any slope the player could walk back up (step_height per column at most) keeps it on the
## floor every tick, wherever its steps fall on the columns, in both directions: COYOTE never starts.
func test_walking_down_a_slope_never_air_walks() -> bool:
	var ok := true
	for drop: int in [1, 2, 3]:
		for side: int in [1, -1]:
			for shift: float in [0.0, 0.3, 0.6, 0.9]:
				var heights := func(x: int) -> int:
					return 100 + drop * clampi((x - 256) * side, 0, 80)
				var player := await _setup_terrain(heights, 256.0 - side * (40.0 + shift), ["COYOTE IS 3"])
				Input.action_press(&"move_right" if side > 0 else &"move_left")
				var off := 0
				for i in 55:
					await Fixture.frames(tree, 1)
					off += int(not player.is_on_floor())
				Input.action_release(&"move_right" if side > 0 else &"move_left")
				if off > 0 or (player.position.x - 256.0) * side < 40.0:
					printerr("drop %d side %d shift %.1f: %d ticks off the floor, ended at %s" % [drop, side, shift, off, player.position])
					ok = false
				for child in tree.root.get_children():
					child.free()
	return ok


## A slope that ends in a sheer drop: the player follows it to the lip, then air-walks level from there.
func test_a_slope_ending_in_a_ledge_still_air_walks() -> bool:
	var heights := func(x: int) -> int:
		return 100 + 2 * clampi(x - 200, 0, 40) if x < 240 else 400
	var player := await _setup_terrain(heights, 170.0, ["COYOTE IS 3"])
	Input.action_press(&"move_right")
	var walked := 0
	var level := NAN
	var ok := true
	for i in 70:
		await Fixture.frames(tree, 1)
		if player.air_walking:
			walked += 1
			if is_nan(level):
				level = player.position.y
			ok = ok and absf(player.position.y - level) <= 1.0
	Input.action_release(&"move_right")
	if not ok or walked < 25 or absf(level + 8.0 - 178.0) > 4.0:
		printerr("air-walked %d ticks at feet %s" % [walked, level + 8.0])
		return false
	return true


## A dash flies straight off a slope, as over an edge: only walking follows the ground.
func test_a_dash_does_not_follow_a_slope() -> bool:
	var heights := func(x: int) -> int:
		return 100 + 2 * clampi(x - 200, 0, 80)
	var player := await _setup_terrain(heights, 190.0, ["DASH IS 1", "COYOTE IS 1"])
	Input.action_press(&"move_right")
	await _tap(&"dash")
	await Fixture.frames(tree, 8)
	Input.action_release(&"move_right")
	return not player.is_on_floor() and player.position.x > 215.0 and absf(player.position.y - 92.0) <= 3.0
