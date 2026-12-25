class_name RoomCamera
extends Node
## Locks the player's camera to the room it is in: the limits are the room's rect, Godot's smoothing glides
## between rooms, and spawning or respawning snaps. Smoothing and drag are set on the Camera in player.tscn.
## Its physics priority is -1 (main.tscn): before the player, so a look press locks its input that same tick.

## Cells per second the view pans while looking, and back.
@export var look_speed := 480.0

var camera: Camera2D
## Set before adding.
var map: RoomMap
@export var tracker: RoomTracker
@export var player: Player

## Holding look: the view pans toward the room edge and the player stands still.
var looking := false

var _room := &""


func _ready() -> void:
	camera = player.camera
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


## Look starts standing on the ground and ends on release or once the player leaves the ground.
func _physics_process(delta: float) -> void:
	var held := Input.is_action_pressed(&"look") and _room != &""
	if held and not looking:
		looking = player.can_look()
	elif looking:
		looking = held and &"GROUND" in player.touching()
	player.input_locked = looking
	var aim := Vector2.ZERO
	if looking:
		var d := Vector2(Input.get_axis(&"move_left", &"move_right"), Input.get_axis(&"move_up", &"move_down"))
		var r := map.rect(_room)
		var half := camera.get_viewport_rect().size / 2.0
		var target := camera.get_target_position()
		for i in 2:
			if d[i] > 0.0:
				aim[i] = maxf(0.0, r.end[i] - half[i] - target[i])
			elif d[i] < 0.0:
				aim[i] = minf(0.0, r.position[i] + half[i] - target[i])
	camera.offset = camera.offset.move_toward(aim, look_speed * delta)
