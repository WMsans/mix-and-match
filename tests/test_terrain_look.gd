extends RefCounted
## Painted worlds draw the surface texture on the cells near open space, and scattered textures don't
## repeat every 16 cells.

const MATERIAL_SET := preload("res://game/materials/material_set.tres")
const BEDROCK := Color8(32, 32, 32)
const CRUST := 4  # FLAG_CRUST, in byte 5 of a cell

var tree: SceneTree


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


## 256x128 cells of bedrock with a 256x40 tunnel from y 44 (across four chunks).
func _world(mat_set: PixelMaterialSet = MATERIAL_SET) -> PixelWorld:
	var image := Image.create_empty(256, 128, false, Image.FORMAT_RGBA8)
	image.fill(BEDROCK)
	image.fill_rect(Rect2i(0, 44, 256, 40), Color(0, 0, 0, 0))
	var target := Node2D.new()
	tree.root.add_child(target)
	var world := PixelWorld.new()
	world.material_set = mat_set
	world.arena_image = image
	world.arena_palette = {BEDROCK: &"bedrock"}
	world.arena_border = &"bedrock"
	world.lighting_enabled = false
	world.simulating = false
	world.follow_target = target.get_path()
	tree.root.add_child(world)
	return world


## Rows of crust flags of column `x` counted up from the tunnel's ceiling.
func _crust_depth(world: PixelWorld, x: int) -> int:
	var cells := world.get_cells(Rect2i(x, 24, 1, 20))
	var depth := 0
	while depth < 20 and cells[(19 - depth) * 8 + 5] & CRUST:
		depth += 1
	return depth


func test_edges_have_crust_and_the_inside_has_none() -> bool:
	var world := _world()
	var depths := {}
	var ok := true
	for x in 256:  # x 63/64, 127/128 are chunk borders
		var d := _crust_depth(world, x)
		depths[d] = true
		ok = ok and d >= 2 and d <= 6
	var deep := world.get_cells(Rect2i(0, 32 - 8, 256, 8))  # 12 to 20 cells above the tunnel
	for i in 256 * 8:
		ok = ok and not deep[i * 8 + 5] & CRUST
	return _expect(ok, true, "2-6 deep crust on every column, none 12 in: %s" % [depths.keys()]) \
		and _expect(depths.size() >= 3, true, "the depth varies")


func test_crust_survives_a_save() -> bool:
	var world := _world()
	var rect := Rect2i(0, 30, 64, 20)
	var before := world.get_cells(rect)
	world.fill_rect(rect, &"air")
	world.set_cells(rect, before)
	return _expect(world.get_cells(rect) == before and before[13 * 64 * 8 + 5] & CRUST != 0, true, "same cells, crust included")


func test_scattered_texture_does_not_repeat() -> bool:
	var mat_set := PixelMaterialSet.new()
	var mats: Array[PixelMaterial] = []
	for m in MATERIAL_SET.materials:
		var copy: PixelMaterial = m.duplicate()
		if copy.name == &"bedrock":
			copy.scatter_texture = true
		mats.append(copy)
	mat_set.materials = mats
	var world := _world(mat_set)
	var cells := world.get_cells(Rect2i(0, 0, 32, 16))
	var same := 0
	for y in 16:
		for x in 16:
			same += int(cells[(y * 32 + x) * 8 + 6] == cells[(y * 32 + x + 16) * 8 + 6])
	return _expect(same < 32, true, "cells equal to the one 16 to the right: %d of 256" % same)


func test_bedrocks_exist() -> bool:
	var names := {}
	for m in MATERIAL_SET.materials:
		names[m.name] = m
	var ok := true
	for n: StringName in [&"bedrock", &"bedrock_loam", &"bedrock_gravel"]:
		ok = ok and _expect(names.has(n) and names[n].texture != null and names[n].crust_texture != null
				and names[n].collision_solid, true, "%s: textured solid" % n)
	return ok and _expect(MATERIAL_SET.materials.slice(-6).map(func(m: PixelMaterial) -> StringName: return m.name),
			[&"bedrock_loam", &"bedrock_gravel", &"rock_seal", &"ice_seal", &"wood_seal", &"radiant"],
			"newer materials come after older ones: saves hold their numbers")
