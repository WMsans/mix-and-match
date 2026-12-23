@tool
class_name RoomCrate
extends RoomObject
## A loose block of one material. Its position is the top-left and `size` the extent
## in room-local cells.

@export var size: Vector2i = Vector2i.ZERO:
	set(value):
		size = value
		queue_redraw()
## Material name from the game's material set.
@export var matter: StringName = &"wood":
	set(value):
		matter = value
		queue_redraw()


func _draw() -> void:
	RoomObject.draw_box(self, Rect2(Vector2.ZERO, Vector2(size)), "crate", false)
