@tool
class_name Word
extends PixelRigidBody
## One loose word: a 16x16 block of stamped `word` pixels with its text drawn on top.
## The node position is the block's centre. Its parent is the RoomWord it was placed with; a carried word is
## out of the tree and goes back to that parent, so joints find it by the same path.

const SIZE := RoomWord.SIZE
const RIGHT := 0
const DOWN := 1
const LEFT := 2
const UP := 3

@export_group("Look")
@export var tile_color := Color(0.85, 0.8, 0.6):
	set(value):
		tile_color = value
		queue_redraw()
@export var text_color := Color.BLACK:
	set(value):
		text_color = value
		queue_redraw()
## The outline of a word in a live sentence.
@export var glow_color := Color(1, 0.95, 0.35):
	set(value):
		glow_color = value
		queue_redraw()

var text: StringName:
	set(value):
		text = value
		queue_redraw()
## The RoomWord it hangs under while it isn't carried.
var holder: Node
## Its faint copy at home; Homing shows it while the word is elsewhere.
var home_glyph: HomeGlyph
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
## Seconds left at most of its flight since the player let go of it: no footing until it rests (Player._has_footing).
var flight := 0.0
## Ticks in a row it has rested during that flight.
var rested := 0
## Thrown straight down: it doesn't hop, but stays where it was put.
var dropped := false
## Who let go of it and the joint that keeps the two from colliding, till WordSystem frees it (see WordSystem.let_through).
var thrower: PixelCharacter
var unhindered: PixelWeldJoint
var carried := false
## Where a knock left it (null = free to snap). It snaps again once it has moved away.
var knocked_at: Variant = null


func rect() -> Rect2:
	return Rect2(global_position - Vector2(SIZE) / 2.0, SIZE)


func _draw() -> void:
	draw_on(self, Vector2.ZERO, glowing)


## Draws the word on `item` with its centre at `centre`: itself, in the player's hands and as its home glyph.
func draw_on(item: CanvasItem, centre: Vector2, glow: bool) -> void:
	var rect := Rect2(centre - Vector2(SIZE) / 2, SIZE)
	item.draw_rect(rect, tile_color)
	WordText.draw(item, rect, String(text), text_color)
	if glow:
		item.draw_rect(rect.grow(1), glow_color, false, 1.0)
