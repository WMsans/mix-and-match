class_name MapRecorder
extends Node
## Records for the map while playing: the screens the camera shows in the player's room, and each room's
## sentences when the player leaves it.

## Set before adding.
var map: RoomMap
@export var tracker: RoomTracker
@export var words: WordSystem
var camera: Camera2D
var screen_size: Vector2i

var memory := MapMemory.new()
## Rooms left since the map last opened: their pictures are out of date.
var dirty := {}

var _room := &""


func _ready() -> void:
	tracker.room_entered.connect(_on_room_entered)


func _on_room_entered(id: StringName, _crossing: Vector2) -> void:
	if _room != &"":
		memory.sentences[_room] = current_list()
		dirty[_room] = true
	_room = id
	_mark()


func _physics_process(_delta: float) -> void:
	if _room != &"":
		_mark()


## Stores the current room's list now (before a save).
func flush() -> void:
	if _room != &"":
		memory.sentences[_room] = current_list()


## The current room's sentences as they are now.
func current_list() -> Array:
	return MapSentences.list(words, map.rect(_room), memory.seen, screen_size) if _room != &"" else []


## Every screen of the room that the camera view touches is seen.
func _mark() -> void:
	var size := camera.get_viewport_rect().size
	var view := Rect2(camera.get_screen_center_position() - size / 2.0, size)
	var r := Rect2(map.rect(_room)).intersection(view)
	if not r.has_area():
		return
	for gy in range(floori(r.position.y / screen_size.y), ceili(r.end.y / screen_size.y)):
		for gx in range(floori(r.position.x / screen_size.x), ceili(r.end.x / screen_size.x)):
			memory.seen[Vector2i(gx, gy)] = true
