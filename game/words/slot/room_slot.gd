@tool
class_name RoomSlot
extends Node2D
## An empty socket a word can be placed into. Its position is the top-left of the 16x16 socket:
## room-local cell (origin top-left, y down). Its child Socket, at the centre, holds the word.

@export_group("Look")
@export var outline_color := Color(0.9, 0.9, 0.9):
	set(value):
		outline_color = value
		queue_redraw()
@export var mark := "_":
	set(value):
		mark = value
		queue_redraw()
@export var mark_color := Color.WHITE:
	set(value):
		mark_color = value
		queue_redraw()

## Holds the word.
@onready var socket: WordSlot = $Socket


## In the game the outline stays under the word in the slot, whichever comes first in the room.
func _ready() -> void:
	show_behind_parent = not Engine.is_editor_hint()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, RoomWord.SIZE)
	draw_rect(rect, outline_color, false, 1.0)
	WordText.draw(self, rect, mark, mark_color)
