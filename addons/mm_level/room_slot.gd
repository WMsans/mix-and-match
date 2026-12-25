@tool
class_name RoomSlot
extends Node2D
## An empty socket a word can be placed into. Its position is the top-left of the 16x16 socket:
## room-local cell (origin top-left, y down).


func _draw() -> void:
	RoomObject.draw_word(self, Rect2(Vector2.ZERO, RoomWord.SIZE), "_", false)
