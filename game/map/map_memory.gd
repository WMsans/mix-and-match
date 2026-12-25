class_name MapMemory
extends RefCounted
## What the player has seen, for the map: screens (by grid coordinate) and each room's sentences as last seen.

## Vector2i screen grid coordinate -> true.
var seen := {}
## Room id -> Array of {text: String, glow: bool}.
var sentences := {}


func to_dict() -> Dictionary:
	return {seen = seen.duplicate(), sentences = sentences.duplicate(true)}


static func from_dict(d: Dictionary) -> MapMemory:
	var m := MapMemory.new()
	m.seen = d.get("seen", {}).duplicate()
	m.sentences = d.get("sentences", {}).duplicate(true)
	return m


## Rooms with at least one seen screen, in map order.
func visited_rooms(map: RoomMap, screen_size: Vector2i) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in map.ids():
		if not room_screens(map, id, screen_size).is_empty():
			out.append(id)
	return out


## The seen screens of room `id`.
func room_screens(map: RoomMap, id: StringName, screen_size: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var r := map.rect(id)
	for gy in range(r.position.y / screen_size.y, r.end.y / screen_size.y):
		for gx in range(r.position.x / screen_size.x, r.end.x / screen_size.x):
			if seen.has(Vector2i(gx, gy)):
				out.append(Vector2i(gx, gy))
	return out


## The bounding rect of room `id`'s seen screens (Rect2i() when none): all the map may show of its extent.
func seen_bounds(map: RoomMap, id: StringName, screen_size: Vector2i) -> Rect2i:
	var out := Rect2i()
	for s in room_screens(map, id, screen_size):
		var r := Rect2i(s * screen_size, screen_size)
		out = r if out.size == Vector2i.ZERO else out.merge(r)
	return out
