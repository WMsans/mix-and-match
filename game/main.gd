extends Node2D
## Runs a levels folder: loads its rooms into Rooms, gives World their matter and hands the objects placed in
## them to the systems. Everything else is a node of main.tscn. World is saved disabled, so it doesn't
## simulate while the scene is open in the editor.
## `godot --path . -- --levels <dir>` plays any levels folder; `-- --new-game` starts over instead of resuming.

const ROOM_BACK := preload("res://game/rooms/room_back.tscn")
const CheckLevels := preload("res://tools/check_levels.gd")

var levels_dir := "res://levels"
## Where the game saves; "" = no saves (tests). The running game saves to user://save.
var save_dir := ""
var new_game := false
var _save: SaveGame
var _left := &""  # the room before the current one

var _levels: LevelLoader.Result

## All null when the levels have errors.
@onready var world: PixelWorld = get_node_or_null("World")
@onready var player: Player = get_node_or_null("Player")
@onready var words: WordSystem = get_node_or_null("WordSystem")
@onready var matter: MatterSystem = get_node_or_null("MatterSystem")
@onready var objects: ObjectSystem = get_node_or_null("ObjectSystem")
@onready var homing: Homing = get_node_or_null("Homing")
@onready var tracker: RoomTracker = get_node_or_null("RoomTracker")
@onready var room_camera: RoomCamera = get_node_or_null("RoomCamera")
@onready var recorder: MapRecorder = get_node_or_null("MapRecorder")
@onready var life: Life = get_node_or_null("Life")
@onready var map_screen: MapScreen = get_node_or_null("MapScreen")


## The rooms go in before the children enter the tree: World reads its matter when it becomes ready.
func _enter_tree() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--levels")
	if i >= 0 and i + 1 < args.size():
		levels_dir = args[i + 1]
	new_game = new_game or "--new-game" in args
	if build(levels_dir):
		$World.process_mode = Node.PROCESS_MODE_INHERIT
	else:
		for child in get_children():
			if child != $UI:
				child.free()


func _ready() -> void:
	if world == null:
		return
	_start()
	if save_dir == "" and get_tree().current_scene == self:
		save_dir = "user://save"
	if save_dir != "":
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
	if true: # TODO: change to `new_game`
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


## Loads `dir` and fills Rooms, World and the player's place from it; on errors prints and shows them instead
## and returns false.
func build(dir: String) -> bool:
	_levels = LevelLoader.load_levels(dir, CheckLevels.material_names(load(CheckLevels.MATERIAL_SET)))
	if not _levels.ok():
		for text in _levels.errors:
			printerr(text)
		($UI/Errors as Label).text = "\n".join(_levels.errors)
		return false
	var data := _levels.world
	var start := _levels.find_room(data.start_room)
	var entrance: RoomEntrance = start.entrance(data.start_entrance)
	$Player.position = Vector2(data.room_origin(start) + Vector2i(entrance.position) - Vector2i(0, 8))  # feet -> box centre
	$World.arena_image = _levels.image
	$World.arena_palette = data.palette
	for room in _levels.rooms:
		room.position = Vector2(data.room_origin(room))
		$Rooms.add_child(room)
		var back := dir.path_join("rooms/%s.back.png" % room.room_id())
		if FileAccess.file_exists(back):
			var wall: Sprite2D = ROOM_BACK.instantiate()
			wall.texture = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(back)))
			room.add_child(wall)
	return true


## Hands the rooms' objects to the systems and joins the systems up.
func _start() -> void:
	world.arena_image = null  # the engine has copied it; drop the world-sized duplicate
	var data := _levels.world
	for room in _levels.rooms:
		for child in room.get_children():
			if child is RoomWord:
				words.adopt_word(child, room.room_id())
			elif child is RoomSlot:
				words.adopt_slot(child)
	for room in _levels.rooms:
		for child in room.get_children():
			if child is RoomObject:
				objects.adopt(child, room.room_id())
	var map := RoomMap.build(data, _levels.rooms)
	homing.world_rect = map.world_rect()
	tracker.map = map
	room_camera.map = map
	recorder.map = map
	recorder.camera = player.camera
	recorder.screen_size = data.screen_size
	life.map = map
	life.levels_dir = levels_dir
	map_screen.map = map
	map_screen.material_set = world.material_set
	map_screen.screen_size = data.screen_size
	player.words = words
	player.objects = objects
	words.rules_changed.connect(matter.apply)  # before the player's handler
	words.rules_changed.connect(objects.apply)
	words.rules_changed.connect(player.set_rules)
	matter.apply(words.rules)
	objects.apply(words.rules)
	player.set_rules(words.rules)  # the player and the matter agree from the first frame
	_levels = null
