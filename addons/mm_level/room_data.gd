class_name RoomData
extends Resource
## One room: its place on the world grid and what it contains. The room's terrain is
## the PNG next to this file; every position here is a room-local cell (origin top-left, y down).

@export var id: StringName
## Screens covered, in world-grid units (position and size).
@export var screens: Rect2i
@export var entrances: Array[RoomEntrance]
@export var words: Array[RoomWord]
@export var slots: Array[RoomSlot]
@export var objects: Array[RoomObject]
