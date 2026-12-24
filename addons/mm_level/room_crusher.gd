@tool
class_name RoomCrusher
extends RoomObject
## A crusher that kills whatever it presses against. Its position is the top-left and `size` the
## extent in room-local cells.

@export var size: Vector2i = Vector2i.ZERO:
	set(value):
		size = value
		queue_redraw()


func _draw() -> void:
	RoomObject.draw_box(self, Rect2(Vector2.ZERO, Vector2(size)), "crusher", false)
	for x in range(0, size.x, 4):
		draw_colored_polygon(PackedVector2Array([Vector2(x, size.y), Vector2(x + 4, size.y),
				Vector2(x + 2, size.y - 3)]), Color(0.9, 0.9, 0.9))
