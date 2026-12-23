extends Node2D
## Builds the pixel world from a levels folder and drops the player at the start entrance.
## `godot --path . -- --levels <dir>` plays any levels folder.

const MATERIAL_SET := preload("res://game/materials/material_set.tres")
const CheckLevels := preload("res://tools/check_levels.gd")

var levels_dir := "res://levels"
var world: PixelWorld
var player: Player

@onready var _errors: Label = $UI/Errors


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--levels")
	if i >= 0 and i + 1 < args.size():
		levels_dir = args[i + 1]
	build(levels_dir)


## Loads `dir` and builds the world; on errors prints and shows them instead and returns false.
func build(dir: String) -> bool:
	var result := LevelLoader.load_levels(dir, CheckLevels.material_names(MATERIAL_SET))
	if not result.ok():
		for text in result.errors:
			printerr(text)
		_errors.text = "\n".join(result.errors)
		return false
	var data := result.world
	var start := result.find_room(data.start_room)
	var entrance: RoomEntrance = start.entrances.filter(
			func(e: RoomEntrance) -> bool: return e.id == data.start_entrance)[0]

	player = Player.new()
	player.position = Vector2(data.room_origin(start) + entrance.pos) - Vector2(0, 8)  # feet -> box centre
	player.camera.limit_left = 0
	player.camera.limit_top = 0
	player.camera.limit_right = data.world_size().x
	player.camera.limit_bottom = data.world_size().y
	add_child(player)

	world = PixelWorld.new()
	world.material_set = MATERIAL_SET
	world.arena_image = result.image
	world.arena_palette = data.palette
	world.arena_border = &"bedrock"
	world.body_gravity = 6400.0
	world.follow_target = player.get_path()
	add_child(world)
	world.arena_image = null  # the engine has copied it; drop the world-sized duplicate

	for room in result.rooms:
		_spawn_contents(room, Vector2(data.room_origin(room)))
	return true


func _spawn_contents(room: RoomData, origin: Vector2) -> void:
	for word in room.words:
		var p := _placeholder(Rect2(origin + Vector2(word.pos), Vector2(16, 8)), word.text, true)
		if word.anchored:
			p.modulate = Color(0.6, 0.6, 0.6)
	for slot in room.slots:
		_placeholder(Rect2(origin + Vector2(slot.pos), Vector2(16, 8)), "_", false)
	for obj in room.objects:
		if obj is RoomLight:
			var light := PixelLight.new()
			light.position = origin + Vector2(obj.pos)
			light.color = obj.color
			light.radius = obj.radius
			add_child(light)
		elif obj is RoomSpring:
			_placeholder(Rect2(origin + Vector2(obj.pos) - Vector2(4, 4), Vector2(8, 8)), "spring", false)
		else:
			var kind := "door" if obj is RoomDoor else "lift" if obj is RoomLift else "crate"
			var rect: Rect2i = obj.rect
			_placeholder(Rect2(origin + Vector2(rect.position), Vector2(rect.size)), kind, false)


func _placeholder(rect: Rect2, text: String, filled: bool) -> Placeholder:
	var p := Placeholder.new()
	p.rect = rect
	p.text = text
	p.filled = filled
	add_child(p)
	return p
