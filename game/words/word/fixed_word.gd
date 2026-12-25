@tool
class_name FixedWord
extends Node2D
## An anchored word: no body, bedrock cells under it. Position = centre.

@export_group("Look")
@export var outline_color := Color(0.9, 0.9, 0.9):
	set(value):
		outline_color = value
		queue_redraw()
@export var text_color := Color.WHITE:
	set(value):
		text_color = value
		queue_redraw()
## The outline of a word in a live sentence.
@export var glow_color := Color(1, 0.95, 0.35):
	set(value):
		glow_color = value
		queue_redraw()
## Stands in for the bedrock under the word; drawn in the editor only.
@export var editor_fill := Color(0.35, 0.35, 0.35):
	set(value):
		editor_fill = value
		queue_redraw()

var text: StringName:
	set(value):
		text = value
		queue_redraw()
var links: Array = [null, null, null, null]
var glowing := false:
	set(value):
		glowing = value
		queue_redraw()


func _draw() -> void:
	var rect := Rect2(-Vector2(Word.SIZE) / 2, Word.SIZE)
	if Engine.is_editor_hint():
		draw_rect(rect, editor_fill)
	draw_rect(rect, outline_color, false, 1.0)
	WordText.draw(self, rect, String(text), text_color)
	if glowing:
		draw_rect(rect.grow(1), glow_color, false, 1.0)
