class_name MapNav
extends RefCounted
## Moving the map's selector with the arrow keys.


## The nearest room of `rooms` whose centre lies within 45° of `dir` from `from`'s centre; `from` when none.
static func neighbour(map: RoomMap, rooms: Array[StringName], from: StringName, dir: Vector2i) -> StringName:
	var origin := Vector2(map.rect(from).get_center())
	var d := Vector2(dir)
	var best := from
	var best_dist := INF
	for id in rooms:
		if id == from:
			continue
		var delta := Vector2(map.rect(id).get_center()) - origin
		if delta.dot(d) > absf(delta.cross(d)) and delta.length() < best_dist:
			best = id
			best_dist = delta.length()
	return best
