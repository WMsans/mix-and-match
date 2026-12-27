class_name RoomTracker
extends Node
## Knows which room the player is in and lets only that room simulate: the world's active rect follows
## the player, and bodies outside the room freeze a second after they leave it, a word the player let go of
## not before it has come to rest.

signal room_entered(id: StringName, crossing: Vector2)

## Seconds a body keeps simulating after it leaves the room.
@export var grace_time := 1.0

## Set before adding.
@export var world: PixelWorld
var map: RoomMap
@export var player: Player
@export var words: WordSystem
@export var objects: ObjectSystem
@export var homing: Homing

var current := &""

var _outside := {}  # body -> seconds since its centre was last in the room


func _physics_process(delta: float) -> void:
	var id := map.room_at(player.position)
	if id != &"" and id != current:
		current = id
		world.active_cells = map.rect(id)
		objects.enter_room(id, map.rect(id))
		homing.room_rect = map.rect(id)
		room_entered.emit(id, player.position)
	if current == &"":
		return
	var room := map.rect(current)
	var live := {}
	for body in objects.bodies():
		if body == player or (body is Word and homing.is_homing(body)):
			continue  # homing owns a fading word's pause
		live[body] = true
		if room.has_point(Vector2i(body.global_position.floor())):
			_outside[body] = 0.0  # a body released inside is inside, too
			body.paused = false
			continue
		_outside[body] = _outside.get(body, grace_time) + delta
		# a word in flight goes on until it has landed: stopped in the air it would count as at rest there, and as ground
		body.paused = _outside[body] >= grace_time and not (body is Word and body.flight > 0.0)
	for body in _outside.keys():  # untyped: a freed key would error on a typed loop variable
		if not live.has(body):
			_outside.erase(body)
