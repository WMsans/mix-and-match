@tool
class_name RoomWord
extends Node2D
## A word tile lying in the room. Its position is the top-left of the 16x16 tile:
## room-local cell (origin top-left, y down). It holds both forms of a word: Body, the loose block, and
## Fixed, the anchored tile. `anchored` picks one, and `start` frees the other.
## Home is the faint copy shown while the word is elsewhere.

## Every word tile and slot, here and in the game.
const SIZE := Vector2i(16, 16)

@export var text: StringName:
	set(value):
		text = value
		_fit()
## Anchored words cannot be picked up.
@export var anchored: bool = false:
	set(value):
		anchored = value
		_fit()

var body: Word
var fixed: FixedWord
var home: HomeGlyph


func _validate_property(property: Dictionary) -> void:
	if property.name == "text":
		property.hint = PROPERTY_HINT_ENUM
		property.hint_string = ",".join(PackedStringArray(LevelLoader.VOCABULARY))


func _notification(what: int) -> void:
	if what == NOTIFICATION_SCENE_INSTANTIATED:
		body = $Body
		fixed = $Fixed
		home = $Home
		_fit()


func _fit() -> void:
	if body:
		body.text = text
		body.visible = not anchored
	if fixed:
		fixed.text = text
		fixed.visible = anchored


## Makes the word ready to run: returns the form it uses, a Word or a FixedWord, and frees the parts it doesn't.
func start() -> Node2D:
	if anchored:
		body.free()
		home.free()
		return fixed
	fixed.free()
	home.word = body
	body.holder = self
	body.home_glyph = home
	body.home_pos = Vector2i(global_position)
	return body
