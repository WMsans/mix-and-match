class_name Crate
extends PixelRigidBody
## A loose block of one material the player pushes. The node position is the block's centre.

static var _white := {}  # size -> filled texture

var matter: StringName
var size: Vector2i
## The room it was built in, where a re-created crate goes; the rules it obeys are those of the room it is in.
var room: StringName
## Build order, kept when a snapshot re-creates the crate: saves name crates by it.
var id := 0


func _init(p_matter := &"wood", p_size := Vector2i(16, 16), p_room := &"") -> void:
	matter = p_matter
	size = p_size
	room = p_room
	if not _white.has(size):
		var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_white[size] = ImageTexture.create_from_image(img)
	texture = _white[size]
	pixel_material = matter
	body_size = size
	lock_rotation = true
	cell_proxies = true
	mass = size.x * size.y / 4.0  # light enough that walking pushes it: a 16x16 crate weighs half the player
	friction = 0.4


## The world cells it covers, snapped like ObjectSystem's boxes.
func rect() -> Rect2i:
	return Rect2i(Vector2i((global_position - Vector2(size) / 2.0).round()), size)
