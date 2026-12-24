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
