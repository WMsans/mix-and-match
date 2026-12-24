@tool
class_name RoomDoor
extends RoomObject
## A door slab. Its position is the top-left and `size` the extent in room-local cells.

@export var size: Vector2i = Vector2i.ZERO:
	set(value):
		size = value
		queue_redraw()
@export var axis: RoomObject.Axis = RoomObject.Axis.V:
	set(value):
		axis = value
		queue_redraw()
## Bolted doors are never moved by direction sentences; they keep their noun type.
@export var bolted: bool = false:
	set(value):
		bolted = value
		queue_redraw()
## (min, max) travel offset in cells along `axis` from the placed position; (0, 0) = no track.
@export var track: Vector2i = Vector2i.ZERO:
	set(value):
		track = value
		queue_redraw()


func _draw() -> void:
	RoomObject.draw_box(self, Rect2(Vector2.ZERO, Vector2(size)), "door", false)
