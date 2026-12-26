extends RefCounted
# The room-locked camera: limits follow the room, gliding between rooms, snapping on spawn and respawn.

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/level_fixture.gd")
const MAIN := preload("res://game/main.tscn")

var tree: SceneTree


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func _near(actual: float, expected: float, what: String, tolerance := 1.0) -> bool:
	if absf(actual - expected) <= tolerance:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func _frames(n: int) -> void:
	for i in n:
		await tree.physics_frame


## Fixture world (A: screens x 0..1, B: x 2) of `screen_h` tall screens, GRAVITY IS DOWN anchored in A.
func _start(dir: String, screen_h := 32) -> Node:
	Fixture.write_valid(dir, 3, screen_h)
	Fixture.edit_room(dir, "A", func(room: Room) -> void:
		var x := 80.0
		for text: StringName in [&"GRAVITY", &"IS", &"DOWN"]:
			var word: RoomWord = Objects.make("word")
			word.name = String(text)
			word.text = text
			word.anchored = true
			word.position = Vector2(x, 4)
			room.add_child(word)
			x += 16.0)
	var main := MAIN.instantiate()
	main.levels_dir = dir
	tree.root.add_child(main)
	return main


func _limits(camera: Camera2D) -> Rect2i:
	return Rect2i(camera.limit_left, camera.limit_top, camera.limit_right - camera.limit_left,
			camera.limit_bottom - camera.limit_top)


func _keys(action: StringName) -> Array:
	var out := []
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			out.append(e.physical_keycode)
	out.sort()
	return out


func test_actions_exist() -> bool:
	var map_keys := [KEY_TAB, KEY_M]
	map_keys.sort()
	var look_keys := [KEY_L, KEY_SHIFT]
	look_keys.sort()
	return _expect(_keys(&"map"), map_keys, "map keys") and _expect(_keys(&"look"), look_keys, "look keys")


func test_limits_follow_room() -> bool:
	var main := _start("user://lv/camera_limits")
	await _frames(3)
	var camera: Camera2D = main.player.camera
	var ok := _expect(_limits(camera), main.tracker.map.rect(&"A"), "limits in A")
	main.player.teleport(Vector2(160, 20))
	await _frames(3)
	ok = (ok and _expect(_limits(camera), main.tracker.map.rect(&"B"), "limits in B")
		and _expect(camera.position_smoothing_enabled, true, "smoothing")
		and _expect(camera.limit_smoothed, true, "limit smoothing"))
	main.free()
	return ok


## The view centre after one camera update. Headless runs never update the view on their own; after a
## snap one update lands on the target, without one it only moves a smoothing step.
func _centre_y(main: Node) -> float:
	main.player.camera.force_update_scroll()
	return main.player.camera.get_screen_center_position().y


## In a 1000-cell tall room: after a jump to the top, set_room without glide puts the view there at once.
func test_set_room_without_glide_snaps() -> bool:
	var main := _start("user://lv/camera_set_room", 1000)
	await _frames(3)
	var half := main.get_viewport().get_visible_rect().size.y / 2.0
	main.player.teleport(Vector2(40, 60))
	main.room_camera.set_room(&"A", false)
	var ok := _near(_centre_y(main), half, "view snapped to the top")
	main.free()
	return ok


func test_respawn_snaps() -> bool:
	var main := _start("user://lv/camera_respawn", 1000)
	await _frames(3)
	var fired := [0]
	main.player.respawned.connect(func() -> void: fired[0] += 1)
	var half := main.get_viewport().get_visible_rect().size.y / 2.0
	main.player.teleport(Vector2(40, 60))
	main.room_camera.snap()
	var ok := _near(_centre_y(main), half, "view at the top")
	main.life.restart()  # back to the entrance at the bottom
	ok = (ok and _expect(fired[0], 1, "respawned fired")
		and _near(_centre_y(main), 1000.0 - half, "view snapped to the bottom"))
	main.free()
	return ok


func _release() -> void:
	for a: StringName in [&"look", &"move_up", &"move_down", &"move_left", &"move_right"]:
		Input.action_release(a)


## Standing at the bottom of a 1000-cell tall room, looking up-right pans to the top edge; the player stays.
func test_look_pans_to_room_edge() -> bool:
	var main := _start("user://lv/camera_look", 1000)
	await _frames(5)
	var x: float = main.player.position.x
	var half := main.get_viewport().get_visible_rect().size / 2.0
	var target: Vector2 = main.player.camera.get_target_position()
	Input.action_press(&"look")
	Input.action_press(&"move_up")
	Input.action_press(&"move_right")
	await _frames(120)
	var ok := (_expect(main.room_camera.looking, true, "looking")
		and _expect(main.player.input_locked, true, "input locked")
		and _near(main.player.position.x, x, "player stayed", 0.5)
		and _near(main.player.camera.offset.y, half.y - target.y, "offset up to the top edge")
		and _near(main.player.camera.offset.x, 0.0, "no room to the right"))
	_release()
	main.free()
	return ok


func test_look_release_returns() -> bool:
	var main := _start("user://lv/camera_look_back", 1000)
	await _frames(5)
	Input.action_press(&"look")
	Input.action_press(&"move_up")
	await _frames(30)
	var ok := _expect(main.player.camera.offset.y < -100.0, true, "panned up: %s" % main.player.camera.offset)
	_release()
	await _frames(120)
	ok = (ok and _expect(main.room_camera.looking, false, "not looking")
		and _expect(main.player.input_locked, false, "input unlocked")
		and _expect(main.player.camera.offset, Vector2.ZERO, "offset back"))
	main.free()
	return ok


func test_look_refused_midair() -> bool:
	var main := _start("user://lv/camera_look_air", 1000)
	await _frames(5)
	main.player.teleport(Vector2(40, 400))
	var x: float = main.player.position.x
	Input.action_press(&"look")
	Input.action_press(&"move_right")
	await _frames(10)
	var ok := (_expect(main.room_camera.looking, false, "not looking in the air")
		and _expect(main.player.position.x > x + 1.0, true, "still walks: %s -> %s" % [x, main.player.position.x]))
	_release()
	main.free()
	return ok


func test_look_ends_off_ground() -> bool:
	var main := _start("user://lv/camera_look_off", 1000)
	await _frames(5)
	Input.action_press(&"look")
	await _frames(5)
	var ok := _expect(main.room_camera.looking, true, "looking on the ground")
	main.player.teleport(Vector2(40, 400))  # carried off the ground, as by a lift
	await _frames(2)
	ok = (ok and _expect(main.room_camera.looking, false, "look ended")
		and _expect(main.player.input_locked, false, "input unlocked"))
	_release()
	main.free()
	return ok
