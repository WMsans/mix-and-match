class_name Placeholder
extends Node2D
## A static labelled box standing in for a word, slot or object until its behaviour exists.

var rect: Rect2
var text: String
var filled: bool


func _draw() -> void:
	if filled:
		draw_rect(rect, Color(0.85, 0.8, 0.6))
	else:
		draw_rect(rect, Color(0.9, 0.9, 0.9), false, 1.0)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(0, rect.size.y - 1), text,
			HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 6, Color.BLACK if filled else Color.WHITE)
