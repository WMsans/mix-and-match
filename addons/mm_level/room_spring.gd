class_name RoomSpring
extends RoomObject
## A source that keeps emitting a material. `pos` is a room-local cell (origin top-left, y down).

@export var pos: Vector2i
## Material name from the game's material set.
@export var emits: StringName = &"water"
