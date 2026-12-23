extends SceneTree
## Headless levels check:
##   godot --headless --path . -s res://tools/check_levels.gd -- [<dir>]
## Prints `ERROR <text>` / `WARN <text>` lines, then `OK` if no errors. Exit code 0 ok, 1 errors.

const MATERIAL_SET := "res://game/materials/material_set.tres"


static func material_names(set: PixelMaterialSet) -> PackedStringArray:
	var names := PackedStringArray()
	for material: PixelMaterial in set.materials:
		names.append(material.name)
	return names


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var dir := args[0] if args.size() > 0 else "res://levels"
	var set: PixelMaterialSet = load(MATERIAL_SET)
	var result := LevelLoader.load_levels(dir, material_names(set))
	for text in result.errors:
		print("ERROR " + text)
	for text in result.warnings:
		print("WARN " + text)
	if result.ok():
		print("OK")
	quit(0 if result.ok() else 1)
