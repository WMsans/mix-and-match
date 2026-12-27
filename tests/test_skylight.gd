extends RefCounted
## The skylight follows Celeste's LightBeam: a base full-width strip plus overlapping animated 4px
## strips drawn with an 80x1 alpha gradient, pale cyan, with drifting glow particles.

const Fixture := preload("res://tests/level_fixture.gd")
const Level := preload("res://tools/level.gd")
const SKYLIGHT_SCRIPT := "res://game/objects/skylight/room_skylight.gd"
const SKYLIGHT_SCENE := "res://game/objects/skylight/skylight.tscn"


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func _skylight_script() -> Script:
	if not ResourceLoader.exists(SKYLIGHT_SCRIPT):
		return null
	return load(SKYLIGHT_SCRIPT) as Script


func test_strips_match_celeste_light_beam() -> bool:
	var script := _skylight_script()
	if not _expect(script != null, true, "skylight script"):
		return false
	var base: Array = script.call("beam_strips", 0.0, 32, 270.0)
	if not _expect(base.size() > 1, true, "has strips: %d" % base.size()):
		return false
	var first: Dictionary = base[0]
	var ok := _expect(first["offset"], 0.0, "base offset")
	ok = ok and _expect(first["width"], 32.0, "base width")
	ok = ok and _expect(first["alpha"], 0.4, "base alpha")
	ok = ok and _expect(first["length"], 266.0, "base length")
	for i in range(1, base.size()):
		var s: Dictionary = base[i]
		var w: float = s["width"]
		ok = ok and _expect(w >= 1.0 and w <= 8.0, true, "strip %d width %f in 1..8" % [i, w])
		ok = ok and _expect(absf(float(s["offset"])) <= 16.0 - w * 0.5 + 0.0001, true,
				"strip %d offset %f inside beam" % [i, s["offset"]])
		ok = ok and _expect(float(s["alpha"]) >= 0.3 - 0.0001 and float(s["alpha"]) <= 0.9 + 0.0001, true,
				"strip %d alpha %f in 0.3..0.9" % [i, s["alpha"]])
	var later: Array = script.call("beam_strips", 1.3, 32, 270.0)
	ok = ok and _expect(later == base, false, "strips move with time")
	return ok


func test_gradient_matches_celeste() -> bool:
	var script := _skylight_script()
	if not _expect(script != null, true, "skylight script"):
		return false
	var img: Image = script.call("beam_gradient")
	if not _expect(img != null, true, "gradient image"):
		return false
	if not _expect(img.get_size(), Vector2i(80, 1), "80x1 gradient"):
		return false
	var ok := true
	var last := 256
	for x in 80:
		var a := int(round(img.get_pixel(x, 0).a * 255.0))
		ok = ok and _expect(a <= last, true, "alpha falls at %d" % x)
		last = a
	ok = ok and _expect(int(round(img.get_pixel(0, 0).a * 255.0)), 255, "alpha at 0")
	ok = ok and _expect(int(round(img.get_pixel(40, 0).a * 255.0)), 73, "alpha at 40")
	ok = ok and _expect(int(round(img.get_pixel(79, 0).a * 255.0)), 1, "alpha at 79")
	ok = ok and _expect(img.get_pixel(0, 0).r, 1.0, "white texture")
	return ok


func test_scene_is_a_room_light_without_the_old_dot() -> bool:
	if not ResourceLoader.exists(SKYLIGHT_SCENE):
		printerr("skylight scene missing")
		return false
	var scene := load(SKYLIGHT_SCENE) as PackedScene
	if not _expect(scene != null, true, "skylight scene"):
		return false
	var node := scene.instantiate()
	var ok := _expect(node is RoomLight, true, "it is a room light")
	ok = ok and _expect(node.get_node_or_null("Light"), null, "no point-light circle child")
	ok = ok and _expect(String(node.get_script().resource_path), SKYLIGHT_SCRIPT, "its script")
	ok = ok and _expect(node.color, Color(0.8, 1.0, 1.0), "Celeste beam colour")
	ok = ok and _expect(node.beam_width, 0.0, "default beam fills the room")
	ok = ok and _expect(node.beam_rotation, 0.0, "points down by default")
	node.free()
	return ok


func test_beam_covers_the_room_in_its_direction() -> bool:
	var script := _skylight_script()
	if not _expect(script != null, true, "skylight script"):
		return false
	var node := (load(SKYLIGHT_SCENE) as PackedScene).instantiate()
	node.position = Vector2(238, 12)
	var ok := _expect(node.beam_width_for(Vector2i(480, 270)), 240.0, "half-screen a-01x beam")
	ok = ok and _expect(absf(node.beam_length_for(Vector2i(480, 270)) - 270.0 * 1.833) < 0.01, true, "longer than the room, like a-01x")
	ok = ok and _expect(node.beam_start_for(Vector2i(480, 270)) < -100.0, true,
			"starts above the room, like a-01x")
	node.position = Vector2(240, 236)
	node.beam_rotation = 180.0
	ok = ok and _expect(absf(node.beam_length_for(Vector2i(480, 270)) - 270.0 * 1.833) < 0.01, true, "up longer than the room")
	ok = ok and _expect(node.beam_start_for(Vector2i(480, 270)) < -100.0, true,
			"starts beyond the floor, like a-01x")
	ok = ok and _expect(node.beam_width_for(Vector2i(480, 270)), 240.0, "still half-screen")
	node.beam_length = 100.0
	node.beam_width = 120.0
	ok = ok and _expect(node.beam_length_for(Vector2i(480, 270)), 100.0, "explicit length")
	ok = ok and _expect(node.beam_start_for(Vector2i(480, 270)), 0.0, "explicit beams start at the node")
	ok = ok and _expect(node.beam_width_for(Vector2i(480, 270)), 120.0, "explicit width")
	node.free()
	return ok


func test_cli_adds_a_skylight() -> bool:
	var dir := "user://lv/skylight_cli"
	Fixture.write_valid(dir)
	var session := LevelSession.open(dir)
	var out := PackedStringArray()
	var err := Level.run_command(session,
			["add", "B", "skylight", "32", "16", "beam_width=40.0", "--name", "Sky"], out)
	if not _expect(err, "", "add skylight"):
		return false
	var node := session.room(&"B").get_node_or_null("Sky")
	var ok := _expect(node != null, true, "node exists")
	if not ok:
		return false
	ok = _expect(String(node.get_script().resource_path), SKYLIGHT_SCRIPT, "skylight scene")
	ok = ok and _expect(node.position, Vector2(32, 16), "position")
	ok = ok and _expect(node.get("beam_width"), 40.0, "beam_width")
	out.clear()
	ok = ok and _expect(Level.run_command(session, ["room", "B"], out), "", "room listing")
	ok = ok and _expect("\n".join(out).contains("  Sky skylight (32,16)"), true, "listing: " + "\n".join(out))
	return ok


func test_levels_place_the_skylight_object() -> bool:
	var ok := true
	for path: String in ["res://levels/rooms/C-01.tscn", "res://levels/rooms/C-11.tscn",
			"res://levels/rooms/CORE-1.tscn", "res://levels/rooms/APEX-1.tscn"]:
		var room := LevelLoader.load_room_scene(path)
		var node := room.get_node_or_null("Skylight") if room else null
		ok = _expect(node != null, true, "%s has a Skylight" % path) and ok
		if node != null:
			ok = _expect(String(node.get_script().resource_path), SKYLIGHT_SCRIPT,
					"%s Skylight uses the skylight scene" % path) and ok
		if room:
			room.free()
	var apex := LevelLoader.load_room_scene("res://levels/rooms/APEX-1.tscn")
	var apex_sky := apex.get_node_or_null("Skylight") if apex else null
	ok = ok and _expect(apex_sky.beam_rotation if apex_sky else null, 180.0, "Apex beam shines up")
	if apex:
		apex.free()
	return ok
