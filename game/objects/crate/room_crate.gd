@tool
class_name RoomCrate
extends RoomObject
## A loose block of one material, as placed in a room. Its position is the top-left and `size` the extent
## in room-local cells. Its child Body is the block that moves; this node stays where it was placed.

@export var size: Vector2i = Vector2i.ZERO:
	set(value):
		size = value
		_fit()
## Material name from the game's material set.
@export var matter: StringName = &"wood":
	set(value):
		matter = value
		_fit()

## The block that moves.
var body: Crate


func _notification(what: int) -> void:
	if what == NOTIFICATION_SCENE_INSTANTIATED:
		body = $Body
		_fit()


func _fit() -> void:
	if body:
		body.position = Vector2(size) / 2.0
		body.fit(matter, size)
