class_name RoomLift
extends RoomObject
## A platform that slides along a track. `rect` and `track` are room-local cells (origin top-left, y down).

@export var rect: Rect2i
@export var axis: RoomObject.Axis = RoomObject.Axis.V
@export var bolted: bool
## Far end of the track, as a room-local position.
@export var track: Vector2i
