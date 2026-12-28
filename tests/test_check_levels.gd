extends RefCounted

const Fixture := preload("res://tests/level_fixture.gd")
const NAMES := ["rock", "wood", "sand", "water", "lava", "fire", "steam", "smoke", "ice", "bedrock", "word", "door", "lift", "bedrock_loam", "bedrock_gravel", "rock_seal", "ice_seal", "wood_seal", "radiant"]

var tree: SceneTree


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func _run_check(dir: String) -> Array:
	var output: Array = []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path",
		ProjectSettings.globalize_path("res://"), "-s", "res://tools/check_levels.gd", "--",
		ProjectSettings.globalize_path(dir)], output, true)
	return [code, "".join(output)]


func test_material_set_validates() -> bool:
	var set: PixelMaterialSet = load("res://game/materials/material_set.tres")
	var names: PackedStringArray = preload("res://tools/check_levels.gd").material_names(set)
	return (_expect(set.validate(), "", "validate")
		and _expect(Array(names), NAMES, "names"))


func test_ice_stays_frozen_in_air() -> bool:
	var rock := Color8(128, 128, 128)
	var ice := Color8(160, 220, 240)
	var image := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(0, 40, 64, 24), rock)
	image.fill_rect(Rect2i(28, 32, 8, 8), ice)
	var world := PixelWorld.new()
	world.material_set = load("res://game/materials/material_set.tres")
	world.arena_image = image
	world.arena_palette = {rock: &"rock", ice: &"ice"}
	world.arena_border = &"rock"
	world.lighting_enabled = false
	world.simulating = false
	world.active_radius = Vector2i(1, 1)
	var target := Node2D.new()
	target.position = Vector2(32, 32)
	tree.root.add_child(target)
	world.follow_target = target.get_path()
	tree.root.add_child(world)
	world.step(600)
	var melted := 0
	for y in range(32, 40):
		for x in range(28, 36):
			if world.get_material_at(Vector2i(x, y)) != &"ice":
				melted += 1
	return _expect(melted, 0, "ice cells changed")


func test_check_command_ok() -> bool:
	Fixture.write_valid("user://lv/cli_ok")
	var r := _run_check("user://lv/cli_ok")
	return _expect(r[0], 0, "exit code") and _expect("OK" in r[1], true, "output has OK: " + r[1])


func test_check_command_fails() -> bool:
	Fixture.write_valid("user://lv/cli_bad")
	DirAccess.remove_absolute(Fixture.room_png("user://lv/cli_bad", "B"))
	var r := _run_check("user://lv/cli_bad")
	return (_expect(r[0], 1, "exit code")
		and _expect("ERROR B: matter PNG missing or unreadable" in r[1], true, "output: " + r[1]))


func test_shipped_levels_are_valid() -> bool:
	var set: PixelMaterialSet = load("res://game/materials/material_set.tres")
	var r := LevelLoader.load_levels("res://levels", preload("res://tools/check_levels.gd").material_names(set))
	return (_expect(r.errors, PackedStringArray(), "errors") and _expect(r.ok(), true, "ok")
		and _expect(r.image.get_size(), Vector2i(7200, 3240), "image size"))
