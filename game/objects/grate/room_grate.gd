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
@export var drop: bool = false
@export_group("Look")
@export var color := Color(0.75, 0.75, 0.8):
	set(value):
		color = value
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), color, false, 1.0)
	draw_multiline(hatch(size), color)


## The hatching of a grate of `size`: diagonals 4 cells apart, as start and end point pairs, clipped to it.
static func hatch(p_size: Vector2i) -> PackedVector2Array:
	var out := PackedVector2Array()
	for x in range(4, p_size.x + p_size.y, 4):  # the diagonal of points whose coordinates sum to x
		var top := mini(x, p_size.x)
		var bottom := maxi(x - p_size.y, 0)
		out.append_array([Vector2(top, x - top), Vector2(bottom, x - bottom)])
	return out
