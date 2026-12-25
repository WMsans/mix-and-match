class_name RoomCamera
extends Node
## Locks the player's camera to the room it is in: the limits are the room's rect, Godot's smoothing glides
## between rooms, and spawning or respawning snaps.

## Set before adding.
var camera: Camera2D
var map: RoomMap
var tracker: RoomTracker
var player: Player

var _room := &""


func _ready() -> void:
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 5.0
	camera.limit_smoothed = true
	camera.drag_horizontal_enabled = true
	camera.drag_vertical_enabled = true
	tracker.room_entered.connect(func(id: StringName, _crossing: Vector2) -> void: set_room(id, _room != &""))
	player.respawned.connect(snap)


## Limits to room `id`; without `glide` the view jumps there at once.
func set_room(id: StringName, glide: bool) -> void:
	_room = id
	var r := map.rect(id)
	camera.limit_left = r.position.x
	camera.limit_top = r.position.y
	camera.limit_right = r.end.x
	camera.limit_bottom = r.end.y
	if not glide:
		snap()


func snap() -> void:
	camera.reset_smoothing()
