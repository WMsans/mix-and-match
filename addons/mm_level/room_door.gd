class_name RoomDoor
extends RoomObject
## A door slab. `rect` is room-local cells (origin top-left, y down).

@export var rect: Rect2i
@export var axis: RoomObject.Axis = RoomObject.Axis.V
## Bolted doors are held in place until a word frees them.
@export var bolted: bool
