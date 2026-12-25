@tool
class_name RoomWord
extends Node2D
## A word tile lying in the room. Its position is the top-left of the 16x16 tile:
## room-local cell (origin top-left, y down).

## Every word tile and slot, here and in the game.
const SIZE := Vector2i(16, 16)

@export var text: StringName:
	set(value):
		text = value
		queue_redraw()
## Anchored words cannot be picked up.
@export var anchored: bool = false:
	set(value):
		anchored = value
		queue_redraw()


func _validate_property(property: Dictionary) -> void:
	if property.name == "text":
		property.hint = PROPERTY_HINT_ENUM
		property.hint_string = ",".join(PackedStringArray(LevelLoader.VOCABULARY))


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, SIZE)
	if anchored:
		draw_rect(rect, Color(0.6, 0.6, 0.6))
		WordText.draw(self, rect, String(text), Color.BLACK)
	else:
		RoomObject.draw_word(self, rect, String(text), true)
