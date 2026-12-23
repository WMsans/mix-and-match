class_name RoomCrate
extends RoomObject
## A loose block of one material. `rect` is room-local cells (origin top-left, y down).

@export var rect: Rect2i
## Material name from the game's material set.
@export var material: StringName = &"wood"
