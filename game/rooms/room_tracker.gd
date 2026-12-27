class_name RoomTracker
extends Node
## Knows which room the player is in and lets only that room simulate: the world's active rect follows
## the player, and bodies outside the room freeze a second after they leave it, a word in the air not before it
## has come to rest. What still moves meets the frozen ones as if they were rock.

signal room_entered(id: StringName, crossing: Vector2)

## Around a body that moves, in cells: farther than one gets in a tick.
const NEAR := 32.0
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
## A paused body has no contacts in Box2D: with something moving near it a static box stands in for it.
var _stand_ins := {}  # paused body -> [cells, static box id]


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
	var touching := ObjectSystem._box(player).grow(2.0)
	var reach := Rect2(room).grow_individual(player.body_size.x / 2.0, player.body_size.y / 2.0, player.body_size.x / 2.0,
			player.body_size.y / 2.0)  # of the player, their centre in the room
	var live := {}
	var moving: Array[Rect2] = []  # around each body that isn't paused and may meet one that is
	for body in objects.bodies():
		if body == player or (body is Word and homing.is_homing(body)):
			continue  # homing owns a fading word's pause
		live[body] = true
		var box := ObjectSystem._box(body)
		if room.has_point(Vector2i(body.global_position.floor())):
			_outside[body] = 0.0  # a body released inside is inside, too
			body.paused = false
		elif reach.intersects(box) and touching.intersects(box):
			# in the player's way out of the room, or under them: they can push it on. Frozen again at once
			_outside[body] = minf(_outside.get(body, grace_time) + delta, grace_time)
			body.paused = false
		else:
			var known := _outside.has(body)  # not just loaded, which leaves a tick of gravity in a word
			_outside[body] = _outside.get(body, grace_time) + delta
			# stopped in the air a word would count as at rest there, and as ground
			if (known and body is Word and body.flight == 0.0 and _outside[body] <= grace_time + delta
					and not words.rests(body)):
				words.start_flight(body)
			body.paused = _outside[body] >= grace_time and not (body is Word and body.flight > 0.0)
		if not body.paused and not Rect2(room).encloses(box.grow(NEAR)):
			moving.append(box.grow(NEAR))
	for body in _outside.keys():  # untyped: a freed key would error on a typed loop variable
		if not live.has(body):
			_outside.erase(body)
	_stand_in(moving, touching)


## Gives each paused body with one of `moving` over it a static box, and takes away those of the others.
func _stand_in(moving: Array[Rect2], touching: Rect2) -> void:
	var cells := {}
	if not moving.is_empty():
		# a door or lift moves the paused bodies in its way itself, and a box there would stop it
		var sliders: Array[Rect2] = []
		for s in objects.sliders():
			if s.speed != 0.0 and s.runs_in(current, map.rect(current)):
				sliders.append(Rect2(s.rect).grow(NEAR))
		for body in _outside:
			if not body.paused:
				continue
			var box := ObjectSystem._box(body)
			if moving.any(box.intersects) and not sliders.any(box.intersects):
				# all the cells it reaches into, or what came to rest against the box would be inside it when it wakes
				var from: Vector2 = body.global_position - box.size / 2.0
				var at := Vector2i((from + Vector2(0.1, 0.1)).floor())
				cells[body] = Rect2i(at, Vector2i((from + box.size - Vector2(0.1, 0.1)).ceil()) - at)
				if touching.intersects(box):  # or it could keep the player, flush with it, from crossing the edge
					cells[body] = cells[body].grow(-1)
	for body in _stand_ins.keys():
		if cells.get(body) != _stand_ins[body][0]:
			world.remove_static_box(_stand_ins[body][1])
			_stand_ins.erase(body)
	for body in cells:
		if not _stand_ins.has(body):
			_stand_ins[body] = [cells[body], world.add_static_box(cells[body], Vector2i.ZERO)]
