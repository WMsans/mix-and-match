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
	for x in range(0, size.x + size.y, 4):
		draw_line(Vector2(x, 0), Vector2(x - size.y, size.y), Color(0.9, 0.9, 0.9, 0.6))
