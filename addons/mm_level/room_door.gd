class_name RoomDoor
extends RoomObject
## A door slab. `rect` is room-local cells (origin top-left, y down).

@export var rect: Rect2i
@export var axis: RoomObject.Axis = RoomObject.Axis.V
## Bolted doors are never moved by direction sentences; they keep their noun type.
@export var bolted: bool
