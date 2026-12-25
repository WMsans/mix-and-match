@tool
class_name RoomSpring
extends RoomObject
## A source that ObjectSystem fills with its matter at its rate while its cell is air. Its position is the
## source cell (room-local, origin top-left, y down).

## Material name from the game's material set.
@export var emits: StringName = &"water"
## Cells emitted per second.
@export var rate: float = 60.0

## Set by ObjectSystem: the source cell in the world, and the room it is in.
var cell: Vector2i
var room: StringName
## Cells owed but not yet placed: at most 1 carried from one tick to the next.
var pending := 0.0
## Counts the cells placed while SPRING IS <matter> stands, picking its targets in turn.
var turn := 0
