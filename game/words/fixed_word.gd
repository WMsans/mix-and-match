class_name FixedWord
extends Node2D
## An anchored word: no body, bedrock cells under it. Position = centre.

var text: StringName
var links: Array = [null, null, null, null]
var glowing := false:
	set(value):
		glowing = value
		queue_redraw()


func _draw() -> void:
	Word.draw_tile(self, Vector2.ZERO, String(text), glowing, true)
