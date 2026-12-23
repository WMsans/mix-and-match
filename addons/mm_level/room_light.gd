class_name RoomLight
extends RoomObject
## A point light. `pos` is a room-local cell (origin top-left, y down); `radius` is in cells.

@export var pos: Vector2i
@export var color: Color = Color.WHITE
@export var radius: float = 96.0
