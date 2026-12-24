class_name Life
extends Node
## Takes an entry snapshot each time the player enters a room; holding `reload` restarts the room.

const RESTART_HOLD := 0.5

## Set before adding.
var world: PixelWorld
var map: RoomMap
var tracker: RoomTracker
var words: WordSystem
var objects: ObjectSystem
var homing: Homing
var player: Player

var snapshot: RoomSnapshot

var _hold := 0.0  # seconds `reload` has been held; -1 once this hold restarted


func _ready() -> void:
	tracker.room_entered.connect(_on_room_entered)


## The respawn point is the room's entrance nearest the crossing.
func _on_room_entered(id: StringName, crossing: Vector2) -> void:
	var feet := crossing + Vector2(0, 8)
	var best := INF
	for e in map.entrances(id):
		if e.distance_to(crossing) < best:
			best = e.distance_to(crossing)
			feet = e
	snapshot = RoomSnapshot.capture(world, map, id, words, objects, player.carried, feet)


func restart() -> void:
	if snapshot:
		snapshot.restore(world, words, objects, player, homing)


func _physics_process(delta: float) -> void:
	if not Input.is_action_pressed("reload"):
		_hold = 0.0
	elif _hold >= 0.0:
		_hold += delta
		if _hold >= RESTART_HOLD:
			_hold = -1.0
			restart()
