extends RefCounted
# Bare worlds for tests; preload it, no class_name.

const ROCK := Color8(128, 128, 128)
const BEDROCK := Color8(32, 32, 40)
const SAND := Color8(224, 192, 96)
const WATER := Color8(48, 96, 224)
const ICE := Color8(160, 224, 255)


static func image(w: int, h: int) -> Image:
	return Image.create_empty(w, h, false, Image.FORMAT_RGBA8)


static func make(tree: SceneTree, img: Image, follow: Node2D) -> PixelWorld:
	tree.root.add_child(follow)
	var world := PixelWorld.new()
	world.material_set = load("res://game/materials/material_set.tres")
	world.arena_image = img
	world.arena_palette = {ROCK: &"rock", BEDROCK: &"bedrock", SAND: &"sand", WATER: &"water", ICE: &"ice"}
	world.arena_border = &"bedrock"
	world.lighting_enabled = false
	world.body_gravity = 6400.0
	world.follow_target = follow.get_path()
	tree.root.add_child(world)
	return world


static func frames(tree: SceneTree, n: int) -> void:
	for i in n:
		await tree.physics_frame
