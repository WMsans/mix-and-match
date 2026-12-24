@tool
class_name RoomGrate
extends RoomObject
## A grate: liquid and sand pass, solid things do not. Its position is the top-left and `size`
## the extent in room-local cells.

@export var size: Vector2i = Vector2i.ZERO:
	set(value):
		size = value
		queue_redraw()
## A dropping grate lets bodies through downward only.
@export var drop: bool = false:
	set(value):
		drop = value
		queue_redraw()


func _draw() -> void:
	RoomObject.draw_box(self, Rect2(Vector2.ZERO, Vector2(size)), "grate", false)
	draw_multiline(hatch(size), Color(0.9, 0.9, 0.9, 0.6))


## The hatching of a grate of `size`: diagonals 4 cells apart, as start and end point pairs, clipped to it.
static func hatch(p_size: Vector2i) -> PackedVector2Array:
	var out := PackedVector2Array()
	for x in range(4, p_size.x + p_size.y, 4):  # the diagonal of points whose coordinates sum to x
		var top := mini(x, p_size.x)
		var bottom := maxi(x - p_size.y, 0)
		out.append_array([Vector2(top, x - top), Vector2(bottom, x - bottom)])
	return out
