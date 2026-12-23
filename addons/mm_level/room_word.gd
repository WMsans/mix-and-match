@tool
class_name RoomWord
extends Node2D
## A word tile lying in the room. Its position is the top-left of the 16x8 tile:
## room-local cell (origin top-left, y down).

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
	var rect := Rect2(Vector2.ZERO, Vector2(16, 8))
	if anchored:
		draw_rect(rect, Color(0.6, 0.6, 0.6))
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(0, rect.size.y - 1), String(text),
				HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 6, Color.BLACK)
	else:
		RoomObject.draw_box(self, rect, String(text), true)
