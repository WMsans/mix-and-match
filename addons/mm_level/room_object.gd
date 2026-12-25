@tool
class_name RoomObject
extends Node2D
## Base class of the things a room places besides words: doors, lifts, crates, springs, lights.
## Positions and sizes are room-local cells: origin at the room's top-left, y down.

## Track axis of a door or lift: the direction it slides along (H = left/right, V = up/down).
enum Axis { H, V }


static func draw_box(item: CanvasItem, rect: Rect2, text: String) -> void:
	item.draw_rect(rect, Color(0.9, 0.9, 0.9), false, 1.0)
	item.draw_string(ThemeDB.fallback_font, rect.position + Vector2(0, rect.size.y - 1), text,
			HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 6, Color.WHITE)


## A word's tile: filled for a loose word, an outline for an anchored one or a slot.
static func draw_word(item: CanvasItem, rect: Rect2, text: String, filled: bool) -> void:
	if filled:
		item.draw_rect(rect, Color(0.85, 0.8, 0.6))
	else:
		item.draw_rect(rect, Color(0.9, 0.9, 0.9), false, 1.0)
	WordText.draw(item, rect, text, Color.BLACK if filled else Color.WHITE)
