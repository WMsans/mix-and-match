class_name Word
extends PixelRigidBody
## One loose word: a 16x16 block of stamped `word` pixels with its text drawn on top.
## The node position is the block's centre.

const SIZE := RoomWord.SIZE
const RIGHT := 0
const DOWN := 1
const LEFT := 2
const UP := 3

static var _white: ImageTexture

var text: StringName
var home_room: StringName
## World top-left where the room placed it (for step 4).
var home_pos: Vector2i
## Neighbour per direction: a Word, a FixedWord or null.
var links: Array = [null, null, null, null]
## Neighbour -> PixelWeldJoint.
var welds := {}
var slot: WordSlot
var glowing := false:
	set(value):
		glowing = value
		queue_redraw()
## In flight from a throw (WordSystem flies it like Celeste's Theo crystal). Landing gives gravity back.
var thrown := false:
	set(value):
		if thrown and not value:
			gravity_scale = 1.0
		thrown = value
## Seconds of a throw's weightless start left.
var float_time := 0.0
var carried := false
## Where a knock left it (null = free to snap). It snaps again once it has moved away.
var knocked_at: Variant = null


func _init() -> void:
	if not _white:
		var img := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(img)
	texture = _white
	pixel_material = &"word"
	lock_rotation = true


func _draw() -> void:
	draw_tile(self, Vector2.ZERO, String(text), glowing, false)


static func draw_tile(item: CanvasItem, centre: Vector2, text: String, glowing: bool, fixed: bool) -> void:
	var rect := Rect2(centre - Vector2(SIZE) / 2, SIZE)
	RoomObject.draw_word(item, rect, text, not fixed)  # fixed: outline over its bedrock
	if glowing:
		item.draw_rect(rect.grow(1), Color(1, 0.95, 0.35), false, 1.0)
