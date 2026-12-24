class_name RoomMap
extends RefCounted
## Where every room is in world cells: rects, which room a point is in, who borders whom, entrances. Pure.

var _rects := {}  # id -> Rect2i
var _entrances := {}  # id -> Array[Vector2]
var _ids: Array[StringName] = []
var _world := Rect2i()


static func build(data: WorldData, rooms: Array[Room]) -> RoomMap:
	var map := RoomMap.new()
	map._world = Rect2i(Vector2i.ZERO, data.world_size())
	for room in rooms:
		var id := room.room_id()
		var origin := data.room_origin(room)
		map._ids.append(id)
		map._rects[id] = Rect2i(origin, room.screens.size * data.screen_size)
		var feet: Array[Vector2] = []
		for child in room.get_children():
			if child is RoomEntrance:
				feet.append(Vector2(origin) + child.position)
		map._entrances[id] = feet
	return map


func ids() -> Array[StringName]:
	return _ids


func rect(id: StringName) -> Rect2i:
	return _rects[id]


func world_rect() -> Rect2i:
	return _world


func room_at(p: Vector2) -> StringName:
	var cell := Vector2i(p.floor())
	for id in _ids:
		if _rects[id].has_point(cell):
			return id
	return &""


## Rooms whose rects share an edge segment with `id`'s (corners don't count).
func neighbours(id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	var a: Rect2i = _rects[id]
	for other in _ids:
		var b: Rect2i = _rects[other]
		if other == id:
			continue
		var side := (a.end.x == b.position.x or b.end.x == a.position.x) and mini(a.end.y, b.end.y) > maxi(a.position.y, b.position.y)
		var above := (a.end.y == b.position.y or b.end.y == a.position.y) and mini(a.end.x, b.end.x) > maxi(a.position.x, b.position.x)
		if side or above:
			out.append(other)
	return out


## World positions of the room's entrances (where the player's feet land).
func entrances(id: StringName) -> Array[Vector2]:
	return _entrances[id]
