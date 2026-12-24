class_name Spring
extends RefCounted
## A source cell that ObjectSystem fills with its matter at its rate while the cell is air.

var cell: Vector2i
var emits: StringName
## Cells/s.
var rate: float
var room: StringName
## Cells owed but not yet placed: at most 1 carried while the cell is blocked.
var pending := 0.0
## Counts the cells placed while SPRING IS <matter> stands, picking its targets in turn.
var turn := 0
