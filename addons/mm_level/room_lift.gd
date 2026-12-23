class_name RoomLift
extends RoomObject
## A platform that slides along a track. `rect` and `track` are room-local cells (origin top-left, y down).

@export var rect: Rect2i
@export var axis: RoomObject.Axis = RoomObject.Axis.V
@export var bolted: bool
## (min, max) travel offset in cells along `axis`, from the lift's placed position (its home dock).
@export var track: Vector2i
