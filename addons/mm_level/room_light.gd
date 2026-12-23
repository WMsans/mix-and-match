@tool
class_name RoomLight
extends RoomObject
## A point light. Its position is the light's centre (room-local cell) and `radius` is in cells.

@export var color: Color = Color.WHITE:
	set(value):
		color = value
		queue_redraw()
@export var radius: float = 96.0:
	set(value):
		radius = value
		queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 4.0, color)
