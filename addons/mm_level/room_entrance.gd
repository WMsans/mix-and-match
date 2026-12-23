@tool
class_name RoomEntrance
extends Node2D
## A named spot where the player enters the room; the node's name is the entrance id.
## Its position is where the player's feet land: room-local cell (origin top-left, y down).


func _draw() -> void:
	draw_rect(Rect2(-4, -16, 8, 16), Color(0.9, 0.9, 0.9), false, 1.0)
