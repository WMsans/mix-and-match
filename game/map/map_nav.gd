class_name MapNav
extends RefCounted
## Moving the map's selector with the arrow keys.


## The nearest room of `rects` (id -> rect) whose centre lies within 45° of `dir` from `from`'s centre;
## `from` when none.
static func neighbour(rects: Dictionary, from: StringName, dir: Vector2i) -> StringName:
	var origin := Vector2((rects[from] as Rect2i).get_center())
	var d := Vector2(dir)
	var best := from
	var best_dist := INF
	for id: StringName in rects:
		if id == from:
			continue
		var delta := Vector2((rects[id] as Rect2i).get_center()) - origin
		if delta.dot(d) > absf(delta.cross(d)) and delta.length() < best_dist:
			best = id
			best_dist = delta.length()
	return best
