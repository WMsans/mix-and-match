class_name HomeGlyph
extends Node2D
## A faint copy of a word at its home while the word is elsewhere. Its modulate sets how faint.

var word: Word


func _draw() -> void:
	word.draw_on(self, Vector2.ZERO, false)
