@tool
class_name RoomSpring
extends RoomObject
## A source that keeps emitting a material. Its position is the source cell
## (room-local, origin top-left, y down).

## Material name from the game's material set.
@export var emits: StringName = &"water":
	set(value):
		emits = value
		queue_redraw()
## Cells emitted per second.
@export var rate: float = 60.0:
	set(value):
		rate = value
		queue_redraw()


func _draw() -> void:
	RoomObject.draw_box(self, Rect2(-4, -4, 8, 8), "spring", false)
