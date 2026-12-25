extends Node2D
## Builds the pixel world from a levels folder and drops the player at the start entrance.
## `godot --path . -- --levels <dir>` plays any levels folder; `-- --new-game` starts over instead of resuming.

const MATERIAL_SET := preload("res://game/materials/material_set.tres")
const CheckLevels := preload("res://tools/check_levels.gd")

var levels_dir := "res://playtest/step2"
var world: PixelWorld
var player: Player
var tracker: RoomTracker
var life: Life
var room_camera: RoomCamera
var recorder: MapRecorder
var map_screen: MapScreen
## Where the game saves; "" = no saves (tests). The running game saves to user://save.
var save_dir := ""
var new_game := false
var _save: SaveGame
var _left := &""  # the room before the current one

@onready var _errors: Label = $UI/Errors


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--levels")
	if i >= 0 and i + 1 < args.size():
		levels_dir = args[i + 1]
	new_game = new_game or "--new-game" in args
	if save_dir == "" and get_tree().current_scene == self:
		save_dir = "user://save"
	if build(levels_dir) and save_dir != "":
		_resume()


## Quitting saves the current room as it was entered, so the game resumes at the entrance.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _save and life and life.snapshot:
		_save.save_rooms(world, tracker.map, [life.snapshot.room], {life.snapshot.room: life.snapshot.cells})
		_save.save_state(_state())


func _resume() -> void:
	_save = SaveGame.new()
	_save.dir = save_dir
	tracker.room_entered.connect(_on_room_entered)  # after life's: the snapshot is the new room's
	if new_game:
		_save.clear()
	else:
		var state := _save.load_into(world, tracker.map, levels_dir, life.shape())
		if state.is_empty():
			_save.clear()  # a save that does not fit must not come back with the next state file
		else:
			life.apply_state(state)
			recorder.memory = MapMemory.from_dict(state.get("map", {}))


## What a save keeps besides the cells: Life's state and the map's memory.
func _state() -> Dictionary:
	recorder.flush()
	var out := life.state()
	out.map = recorder.memory.to_dict()
	return out


## Saves the room left and its neighbours as they are, the new room as it was entered, and the state.
func _on_room_entered(id: StringName, _crossing: Vector2) -> void:
	var ids: Array[StringName] = []
	if _left != &"":
		ids.append_array([_left] + tracker.map.neighbours(_left))
		ids.erase(id)
	ids.append(id)
	_save.save_rooms(world, tracker.map, ids, {id: life.snapshot.cells})
	_save.save_state(_state())
	_left = id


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
	var entrance: RoomEntrance = start.entrance(data.start_entrance)

	player = Player.new()
	player.position = Vector2(data.room_origin(start) + Vector2i(entrance.position) - Vector2i(0, 8))  # feet -> box centre
	add_child(player)

	world = PixelWorld.new()
	world.material_set = MATERIAL_SET
	world.arena_image = result.image
	world.arena_palette = data.palette
	world.arena_border = &"bedrock"
	world.body_gravity = Player.GRAVITY
	world.follow_target = player.get_path()
	world.ambient = 0.95  # everything can be read without lights; RoomLights only add mood
	world.ambient_tint = Color(0.95, 0.97, 1.0)
	add_child(world)
	world.arena_image = null  # the engine has copied it; drop the world-sized duplicate

	for room in result.rooms:
		room.position = Vector2(data.room_origin(room))
		add_child(room)
		var back := dir.path_join("rooms/%s.back.png" % room.room_id())
		if FileAccess.file_exists(back):
			var wall := Sprite2D.new()
			wall.texture = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(back)))
			wall.centered = false
			wall.z_index = -1
			room.add_child(wall)
		for child in room.get_children():
			if child is RoomLight:
				var light := PixelLight.new()
				light.color = child.color
				light.radius = child.radius
				child.add_child(light)

	var words := WordSystem.new()
	words.name = "WordSystem"
	words.world = world
	add_child(words)
	for room in result.rooms:
		var origin := Vector2(data.room_origin(room))
		for child in room.get_children():
			if child is RoomWord:
				child.visible = false
				if child.anchored:
					words.add_fixed(child.text, origin + child.position)
				else:
					words.add_word(child.text, origin + child.position, room.room_id())
			elif child is RoomSlot:
				words.add_slot(origin + child.position)
	var matter := MatterSystem.new()
	matter.name = "MatterSystem"
	matter.world = world
	matter.words = words
	add_child(matter)
	var objects := ObjectSystem.new()
	objects.name = "ObjectSystem"
	objects.world = world
	objects.words = words
	objects.player = player
	add_child(objects)
	for room in result.rooms:
		var origin := data.room_origin(room)
		for child in room.get_children():
			if child is RoomDoor or child is RoomLift:
				objects.add_slider(&"DOOR" if child is RoomDoor else &"LIFT", Rect2i(origin + Vector2i(child.position), child.size),
						child.axis, child.bolted, child.track, room.room_id())
			elif child is RoomCrate:
				child.visible = false
				objects.add_crate(Rect2i(origin + Vector2i(child.position), child.size), child.matter, room.room_id())
			elif child is RoomSpring:
				objects.add_spring(origin + Vector2i(child.position), child.emits, child.rate, room.room_id())
			elif child is RoomCrusher or child is RoomGrate:
				child.visible = false  # ObjectSystem draws them
				var rect := Rect2i(origin + Vector2i(child.position), child.size)
				if child is RoomCrusher:
					objects.add_crusher(rect, room.room_id())
				else:
					objects.add_grate(rect, child.drop, room.room_id())
	var homing := Homing.new()
	homing.name = "Homing"
	homing.world = world
	homing.words = words
	homing.world_rect = Rect2i(Vector2i.ZERO, data.world_size())
	add_child(homing)
	tracker = RoomTracker.new()
	tracker.name = "RoomTracker"
	tracker.world = world
	tracker.map = RoomMap.build(data, result.rooms)
	tracker.player = player
	tracker.words = words
	tracker.objects = objects
	tracker.homing = homing
	add_child(tracker)
	room_camera = RoomCamera.new()
	room_camera.name = "RoomCamera"
	room_camera.camera = player.camera
	room_camera.map = tracker.map
	room_camera.tracker = tracker
	room_camera.player = player
	add_child(room_camera)
	recorder = MapRecorder.new()
	recorder.name = "MapRecorder"
	recorder.map = tracker.map
	recorder.tracker = tracker
	recorder.words = words
	recorder.camera = player.camera
	recorder.screen_size = data.screen_size
	add_child(recorder)
	life = Life.new()
	life.name = "Life"
	life.levels_dir = dir
	life.world = world
	life.map = tracker.map
	life.tracker = tracker
	life.words = words
	life.objects = objects
	life.homing = homing
	life.player = player
	add_child(life)  # connects room_entered before the tracker's first tick
	player.words = words
	player.objects = objects
	map_screen = MapScreen.new()
	map_screen.name = "MapScreen"
	map_screen.map = tracker.map
	map_screen.tracker = tracker
	map_screen.recorder = recorder
	map_screen.words = words
	map_screen.world = world
	map_screen.objects = objects
	map_screen.material_set = MATERIAL_SET
	map_screen.screen_size = data.screen_size
	add_child(map_screen)
	words.rules_changed.connect(matter.apply)  # before the player's handler
	words.rules_changed.connect(objects.apply)
	words.rules_changed.connect(player.set_rules)
	matter.apply(words.rules)
	objects.apply(words.rules)
	player.set_rules(words.rules)  # the player and the matter agree from the first frame
	return true
