extends RefCounted
# Celeste's dash and its tech (docs/superpowers/specs/2026-12-24-celeste-dash-design.md). The world, setup
# and input helpers are test_player_buttons.gd's: a rock floor (player centre y 192 standing), a ledge at
# x 0..100 (centre y 128) and a wall from x 480.

const Fixture := preload("res://tests/world_fixture.gd")
const Buttons := preload("res://tests/test_player_buttons.gd")

var tree: SceneTree
var _b := Buttons.new()


func _setup(lines: Array[String], px := 240.0, block := Rect2i()) -> Player:
	_b.tree = tree
	return await _b._setup(lines, px, block)


## Celeste's beforeDashSpeed: a faster sideways speed in the dash's direction is kept.
func test_dash_keeps_faster_speed() -> bool:
	var player := await _setup(["DASH IS 1"])
	player.teleport(Vector2(100, 40))
	await Fixture.frames(tree, 1)
	player.velocity = Vector2(700, 0)
	await _b._hold([&"dash"], 1)
	await Fixture.frames(tree, 4)  # past the 3 freeze ticks
	return player._state == Player.State.DASH and player.velocity.x > 600.0


## AutoJump: after a dash, apex half gravity applies with no button held.
func test_dash_auto_jump_apex() -> bool:
	var player := await _setup(["DASH IS 1"])
	Input.action_press(&"move_up")
	await _b._hold([&"dash"], 1)
	var dashed := false
	for i in 60:
		await Fixture.frames(tree, 1)
		if i == 4:
			Input.action_release(&"move_up")
		dashed = dashed or player._state == Player.State.DASH
		# a tick of gravity (30) below APEX_SPEED: gravity_scale was chosen from the speed before Box2D added it
		if dashed and player._state == Player.State.NORMAL and absf(player.velocity.y) < Player.APEX_SPEED - 30.0:
			return player._auto_jump and is_equal_approx(player.gravity_scale, Player.APEX_GRAVITY)
	return false


## Zero G: the dash ends stopped, with no carry and no AutoJump.
func test_zero_g_dash_stops() -> bool:
	var player := await _setup(["DASH IS 1"])
	player.rules = Fixture.table(["DASH IS 1"])
	await Fixture.frames(tree, 2)
	await _b._hold([&"dash"], 1)
	await Fixture.frames(tree, 14)
	return player._state == Player.State.NORMAL and player.velocity.length() < 1.0 and not player._auto_jump


## Celeste's DashCooldown: a press right after a dash waits until 0.2 s after the burst began.
func test_dash_cooldown_delays_press() -> bool:
	var player := await _setup(["DASH IS 2", "DASH NEEDS GROUND"])
	player.teleport(Vector2(60, 40))
	await Fixture.frames(tree, 1)
	await _b._hold([&"dash"], 1)
	var burst := -1
	var second := -1
	var was_normal := false
	for i in 40:
		await Fixture.frames(tree, 1)
		if burst < 0 and player._freeze < 0.008 and player._state == Player.State.DASH:  # half a tick: float residue
			burst = i
		if burst >= 0 and player._state == Player.State.NORMAL and not was_normal:
			was_normal = true
			Input.action_press(&"dash")  # pressed the tick the dash ends
		elif was_normal and Input.is_action_pressed(&"dash"):
			Input.action_release(&"dash")
		if was_normal and second < 0 and player._state == Player.State.DASH:
			second = i
	Input.action_release(&"dash")
	return second - burst >= 12 and second - burst <= 14


## Celeste's DashRefillCooldown: a ground dash doesn't refill for its first 0.1 s.
func test_dash_refill_cooldown() -> bool:
	var player := await _setup(["DASH IS 1", "DASH NEEDS GROUND"])
	await _b._hold([&"dash"], 1)
	var charges := []
	for i in 14:
		await Fixture.frames(tree, 1)
		charges.append(player.dash_state.charges)
	# freeze, then the burst from tick 3: still empty 4 ticks in, refilled by 8
	return charges[6] == 0 and charges[11] == 1


## Dashes holding `dirs`, then 4 frames in (the burst is running) presses and holds jump with `jump_dirs`;
## returns the velocity 2 frames after the press (a press reaches the player a tick late), which is the
## tick it jumps.
func _dash_jump(player: Player, dirs: Array, jump_dirs := []) -> Vector2:
	for d in dirs:
		Input.action_press(d)
	await _b._hold([&"dash"], 1)
	await Fixture.frames(tree, 4)
	for d in dirs:
		Input.action_release(d)
	for d in jump_dirs:
		Input.action_press(d)
	Input.action_press(&"jump")
	await Fixture.frames(tree, 2)
	var v := player.velocity
	Input.action_release(&"jump")
	for d in jump_dirs:
		Input.action_release(d)
	return v


## Celeste's SuperJump: a jump during a sideways ground dash ends it at SUPER_JUMP_H along facing.
func test_super() -> bool:
	var player := await _setup(["DASH IS 1", "JUMP IS 1"])
	var v := await _dash_jump(player, [])
	return v.x > Player.SUPER_JUMP_H - 8.0 and v.y < -Player.JUMP_SPEED + 13.0 and player._state == Player.State.NORMAL


## Facing follows the walk input, so holding back at the jump supers backwards.
func test_reverse_super() -> bool:
	var player := await _setup(["DASH IS 1", "JUMP IS 1"])
	var v := await _dash_jump(player, [], [&"move_left"])
	return v.x < -Player.SUPER_JUMP_H + 8.0


## A super while ducked (the dash slide) is a hyper: 1.25x sideways, half the rise, and the duck ends.
func test_hyper() -> bool:
	var player := await _setup(["DASH IS 1", "JUMP IS 1"])
	var v := await _dash_jump(player, [&"move_down", &"move_right"], [&"move_right"])
	var up := Player.JUMP_SPEED * Player.DUCK_SUPER_Y
	return v.x > Player.SUPER_JUMP_H * Player.DUCK_SUPER_X - 8.0 and absf(v.y + up) < 5.0 and not player._ducking


## A wavedash: a down-right air dash lands mid-burst (an ultra, ducked), and a jump then hypers.
func test_wavedash() -> bool:
	var player := await _setup(["DASH IS 1", "JUMP IS 1"])
	player.teleport(Vector2(200, 170))
	await Fixture.frames(tree, 1)
	Input.action_press(&"move_down")
	Input.action_press(&"move_right")
	await _b._hold([&"dash"], 1)
	for i in 12:
		await Fixture.frames(tree, 1)
		if player._ducking:
			break
	var slid := player._ducking and player._state == Player.State.DASH
	Input.action_release(&"move_down")
	Input.action_press(&"jump")
	await Fixture.frames(tree, 2)
	var v := player.velocity
	Input.action_release(&"jump")
	Input.action_release(&"move_right")
	return slid and v.x > 0.9 * Player.SUPER_JUMP_H * Player.DUCK_SUPER_X


## Celeste's SuperWallJump: a jump during an up dash beside a wall (within 3c) bounces away and up.
func test_wallbounce() -> bool:
	var player := await _setup(["DASH IS 1", "JUMP IS 1"], 474.0)
	var v := await _dash_jump(player, [&"move_up"])
	return v.x < -Player.SUPER_WALL_JUMP_H + 8.0 and v.y < -Player.SUPER_WALL_JUMP_SPEED + 16.0


## A jump whose button has a rule direction never supers: it waits for the dash's end, as before.
func test_directed_jump_no_super() -> bool:
	var player := await _setup(["DASH IS 1", "JUMP IS 1", "JUMP IS UP"])
	var v := await _dash_jump(player, [])
	return player._state == Player.State.DASH and absf(v.x - Player.DASH_SPEED) < 1.0


## No jump charge, no super: the dash runs on.
func test_no_charge_no_super() -> bool:
	var player := await _setup(["DASH IS 1"])
	var v := await _dash_jump(player, [])
	return player._state == Player.State.DASH and absf(v.x - Player.DASH_SPEED) < 1.0


## Super grace (Celeste's JumpGraceTime): dashing off the ledge, a jump 3 ticks after leaving it still supers.
func test_super_off_ledge_grace() -> bool:
	var player := await _setup(["DASH IS 1", "JUMP IS 1"], 80.0)
	await _b._hold([&"dash"], 1)
	for i in 20:
		await Fixture.frames(tree, 1)
		if player.position.x > 104.0:
			break
	var off := not player.is_on_floor() and player._state == Player.State.DASH
	await Fixture.frames(tree, 1)
	Input.action_press(&"jump")
	await Fixture.frames(tree, 2)
	var v := player.velocity
	Input.action_release(&"jump")
	return off and v.x > Player.SUPER_JUMP_H - 8.0


## Presses dash, waits out the press's late tick so the dash is frozen (held still, gravity off), and puts
## the player at `at`; the burst then starts from there.
func _dash_from(player: Player, at: Vector2) -> void:
	await _b._hold([&"dash"], 2)
	player.teleport(at)


## The player's y as it passes x 305 (inside the blocks' span, past their face at 300 less half the box), or
## INF if the dash stopped at the face.
func _y_past_face(player: Player) -> float:
	for i in 16:
		await Fixture.frames(tree, 1)
		if player.position.x > 305.0:
			return player.position.y
	return INF


## Celeste's OnCollideH corner correction: a sideways dash clipping a corner by up to 4c slides past it,
## down first. The block's bottom row 94 overlaps the top three rows of the box at y 100.
func test_dash_nudges_under_corner() -> bool:
	var player := await _setup(["DASH IS 1"], 240.0, Rect2i(300, 0, 40, 95))
	await _dash_from(player, Vector2(258, 100))
	var y := await _y_past_face(player)
	return y >= 102.0 and y <= 104.5


## The same over a block whose top row 105 overlaps the bottom three rows: it slides up.
func test_dash_nudges_over_corner() -> bool:
	var player := await _setup(["DASH IS 1"], 240.0, Rect2i(300, 105, 40, 30))
	await _dash_from(player, Vector2(258, 100))
	var y := await _y_past_face(player)
	return y >= 95.5 and y <= 98.0


## Celeste's OnCollideV corner correction: a down dash landing 2c onto the ledge's corner slips off it.
func test_down_dash_slips_ledge() -> bool:
	var player := await _setup(["DASH IS 1"])
	player.teleport(Vector2(102, 84))  # the dash starts in the air: one started on the floor never slips
	Input.action_press(&"move_down")
	await _b._hold([&"dash"], 2)
	await Fixture.frames(tree, 14)
	Input.action_release(&"move_down")
	return player.position.x >= 104.0 and player.position.y > 140.0


## Celeste's DashVFloorSnapDist: a sideways dash 3c above the floor snaps down onto it.
func test_dash_floor_snap() -> bool:
	var player := await _setup(["DASH IS 1"])
	await _dash_from(player, Vector2(200, 189))
	await Fixture.frames(tree, 4)
	return player.position.y >= 191.5 and player._state == Player.State.DASH


## A sideways ground dash into a gap it fits ducked ducks under it (Celeste's OnCollideH duck).
func test_dash_ducks_under_gap() -> bool:
	var player := await _setup(["DASH IS 1"], 258.0, Rect2i(300, 0, 60, 188))
	await _b._hold([&"dash"], 1)
	await Fixture.frames(tree, 14)
	return player.position.x > 300.0 and player._ducking


## Only the hold-down duck drops a carried word (Celeste's Drop): a dash slide carries it through.
func test_dash_slide_keeps_word() -> bool:
	const Carry := preload("res://tests/test_player_carry.gd")
	var c := Carry.new()
	c.tree = tree
	var s: Array = await c._carrying(200.0)
	var player: Player = s[0]
	player.rules = Fixture.table(["GRAVITY IS DOWN", "DASH IS 1"])
	Input.action_press(&"move_down")
	Input.action_press(&"move_right")
	await _b._hold([&"dash"], 1)
	await Fixture.frames(tree, 5)
	var ok := player._ducking and player.carried == [s[2]]
	Input.action_release(&"move_right")
	Input.action_release(&"move_down")
	return ok


## A gravity change forgets the last dash, so an old up-right dash can't read as down-diagonal under GRAVITY IS UP
## and ultra on the ceiling (that ultra ducks and stands within one tick, so the record is what shows it).
func test_gravity_flip_forgets_dash() -> bool:
	var player := await _setup(["DASH IS 1"], 240.0, Rect2i(0, 0, 512, 100))
	Input.action_press(&"move_up")
	Input.action_press(&"move_right")
	await _b._hold([&"dash"], 1)
	Input.action_release(&"move_right")
	Input.action_release(&"move_up")
	await Fixture.frames(tree, 40)  # landed again
	var dashed := player._last_dash != Vector2.ZERO
	player.rules = Fixture.table(["GRAVITY IS UP", "DASH IS 1"])
	await Fixture.frames(tree, 40)
	return dashed and player.is_on_floor() and player._last_dash == Vector2.ZERO  # an ultra would have made it (1, 0)


## A dig is never redirected by dash tech: a down dig landing with an old down-right dash on record stays down.
func test_dig_ignores_ultra() -> bool:
	var player := await _setup(["JUMP IS 1", "JUMP IS DIG"])
	player.teleport(Vector2(240, 178))  # lands two ticks into the dig, three left to go sideways
	player._last_dash = Vector2(1, 1).normalized()
	Input.action_press(&"move_down")
	await _b._hold([&"jump"], 2)
	await Fixture.frames(tree, 10)
	Input.action_release(&"move_down")
	return absf(player.position.x - 240.0) < 2.0
