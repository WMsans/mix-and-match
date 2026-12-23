@tool
class_name RoomLift
extends RoomObject
## A platform that slides along a track. Its position is the top-left of its home dock and
## `size` its extent, in room-local cells.

@export var size: Vector2i = Vector2i.ZERO:
	set(value):
		size = value
		queue_redraw()
@export var axis: RoomObject.Axis = RoomObject.Axis.V:
	set(value):
		axis = value
		queue_redraw()
@export var bolted: bool = false:
	set(value):
		bolted = value
		queue_redraw()
## (min, max) travel offset in cells along `axis`, from the lift's placed position (its home dock).
@export var track: Vector2i = Vector2i.ZERO:
	set(value):
		track = value
		queue_redraw()


func _draw() -> void:
	RoomObject.draw_box(self, Rect2(Vector2.ZERO, Vector2(size)), "lift", false)
