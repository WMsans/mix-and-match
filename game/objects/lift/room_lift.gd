@tool
class_name RoomLift
extends RoomObject
## A platform that slides along a track. Its position is the top-left of its home dock and `size`
## its extent, in room-local cells.
## Its child Slider is what ObjectSystem moves; the slab itself is cells of the world.

@export var size: Vector2i = Vector2i.ZERO:
	set(value):
		size = value
		_fit()
@export var axis: RoomObject.Axis = RoomObject.Axis.V
## Bolted ones are never moved by direction sentences; they keep their noun type.
@export var bolted: bool = false
## (min, max) travel offset in cells along `axis` from the placed position (its home dock).
@export var track: Vector2i = Vector2i.ZERO

## What ObjectSystem moves.
var slider: ObjectSlider
var box: Control


func _notification(what: int) -> void:
	if what == NOTIFICATION_SCENE_INSTANTIATED:
		slider = $Slider
		box = $Box
		_fit()


## The outline follows `size`.
func _fit() -> void:
	if box:
		box.size = size
