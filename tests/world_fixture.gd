extends RefCounted
# Bare worlds for tests; preload it, no class_name.

const ROCK := Color8(128, 128, 128)
const BEDROCK := Color8(32, 32, 40)
const SAND := Color8(224, 192, 96)
const WATER := Color8(48, 96, 224)
const ICE := Color8(160, 224, 255)
const LAVA := Color8(224, 64, 16)
const WOOD := Color8(140, 88, 40)


## As the World node in main.tscn and the player have them.
const GRAVITY := 1800.0
const THROW_SPEED := 460.0


static func player() -> Player:
	return load("res://game/player/player.tscn").instantiate()


static func image(w: int, h: int) -> Image:
	return Image.create_empty(w, h, false, Image.FORMAT_RGBA8)


## threads: worker_threads (-1 = default); it only takes effect before the world enters the tree.
static func make(tree: SceneTree, img: Image, follow: Node2D, threads: int = -1) -> PixelWorld:
	tree.root.add_child(follow)
	var world := PixelWorld.new()
	world.worker_threads = threads
	world.material_set = load("res://game/materials/material_set.tres")
	world.arena_image = img
	world.arena_palette = {ROCK: &"rock", BEDROCK: &"bedrock", SAND: &"sand", WATER: &"water", ICE: &"ice", LAVA: &"lava", WOOD: &"wood"}
	world.arena_border = &"bedrock"
	world.lighting_enabled = false
	world.body_gravity = GRAVITY
	world.follow_target = follow.get_path()
	tree.root.add_child(world)
	return world


static func frames(tree: SceneTree, n: int) -> void:
	for i in n:
		await tree.physics_frame


## Rule table from sentence lines; each line is its own horizontal chain of words.
static func table(lines: Array[String]) -> RuleTable:
	var texts: Array[StringName] = []
	var right := PackedInt32Array()
	var down := PackedInt32Array()
	for line in lines:
		var words := line.split(" ")
		for i in words.size():
			texts.append(StringName(words[i]))
			right.append(texts.size() if i < words.size() - 1 else -1)
			down.append(-1)
	return RuleTable.build(RuleParser.parse(texts, right, down))
