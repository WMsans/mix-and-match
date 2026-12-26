@tool
class_name RoomCrusher
extends RoomObject
## A crusher that kills whatever it presses against. Its position is the top-left and `size` the
## extent in room-local cells. Drawn as a block with a row of teeth along its bottom.

@export var size: Vector2i = Vector2i.ZERO:
	set(value):
		size = value
		queue_redraw()
@export_group("Look")
@export var color := Color(0.35, 0.35, 0.4):
	set(value):
		color = value
		queue_redraw()
@export var tooth_color := Color(0.85, 0.85, 0.9):
	set(value):
		tooth_color = value
		queue_redraw()
@export var tooth_size := Vector2i(4, 3):
	set(value):
		tooth_size = value.max(Vector2i.ONE)
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), color)
	for x in range(0, size.x, tooth_size.x):
		draw_colored_polygon(PackedVector2Array([Vector2(x, size.y - tooth_size.y),
				Vector2(x + tooth_size.x, size.y - tooth_size.y), Vector2(x + tooth_size.x / 2.0, size.y)]), tooth_color)
