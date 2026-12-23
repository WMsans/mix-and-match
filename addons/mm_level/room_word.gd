class_name RoomWord
extends Resource
## A word tile lying in the room.

@export var text: StringName
## Top-left of the 16x8 tile: room-local cell (origin top-left, y down).
@export var pos: Vector2i
## Anchored words cannot be picked up.
@export var anchored: bool
