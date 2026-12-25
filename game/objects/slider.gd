class_name ObjectSlider
extends Node
## The moving part of one door or lift: a block of cells of its material that ObjectSystem slides along its axis.

const TOP_SPEED := 135.0  # cells/s
const ACCEL := 270.0  # cells/s², speeding up and slowing down

## The noun that moves it: DOOR or LIFT.
@export var kind: StringName
## The matter it is made of.
@export var material: StringName
@export var top_speed := TOP_SPEED
## Speeding up and slowing down, cells/s².
@export var accel := ACCEL

## Current extent, world cells.
var rect: Rect2i
## Placed top-left.
var home: Vector2i
var axis: RoomObject.Axis
var bolted: bool
## (min, max) offset from `home` along the axis; (0, 0) = no track, slide until blocked.
var track: Vector2i
var room: StringName
## Cells/s along the axis, signed.
var speed := 0.0
## True once its cells are all gone (turned into matter or crumbled).
var gone := false

## Offset along the axis this move heads for, and the part of a cell moved but not yet stepped.
var target := 0
var fraction := 0.0


func offset() -> int:
	var d := rect.position - home
	return d.x if axis == RoomObject.Axis.H else d.y


## Unit cell step along the axis, toward `sign`.
func step(sign: int) -> Vector2i:
	return Vector2i(sign, 0) if axis == RoomObject.Axis.H else Vector2i(0, sign)


## Whether it runs while the player is in `id`, whose cells are `area`: its own room, or one its track
## reaches into (a lift must not stop under a player it carries across the edge).
func runs_in(id: StringName, area: Rect2i) -> bool:
	if room == id:
		return true
	var along := step(1)
	return Rect2i(home + along * track.x, rect.size).merge(Rect2i(home + along * track.y, rect.size)).intersects(area)


## Ease-in-out: speeds up at `p_accel` to `p_top`, capped so it can slow as fast to rest in `remaining` cells.
static func next_speed(speed: float, remaining: float, delta: float, p_top := TOP_SPEED, p_accel := ACCEL) -> float:
	if remaining <= 0.0:
		return 0.0
	return minf(minf(speed + p_accel * delta, p_top), sqrt(2.0 * p_accel * remaining))
