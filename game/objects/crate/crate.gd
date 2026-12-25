@tool
class_name Crate
extends PixelRigidBody
## A loose block of one material the player pushes: the Body of a RoomCrate. The node position is the
## block's centre.

const MATERIAL_SET := preload("res://game/materials/material_set.tres")

static var _textures := {}  # [matter, size, border shade] -> tiled texture

## Light enough that walking pushes it: a 16x16 crate weighs half the player.
@export var mass_per_cell := 0.25:
	set(value):
		mass_per_cell = value
		fit(matter, size)
## How much darker than its matter the border is.
@export_range(0.0, 1.0) var border_shade := 0.35:
	set(value):
		border_shade = value
		fit(matter, size)

var matter: StringName
var size: Vector2i
## The room it was placed in; the rules it obeys are those of the room it is in.
var room: StringName
## Its place among the world's crates: saves name crates by it.
var id := 0
## The RoomCrate it hangs under while it is in the world.
var holder: Node


## Takes the look, matter, box and mass of a crate of `p_size` cells of `p_matter`.
func fit(p_matter: StringName, p_size: Vector2i) -> void:
	matter = p_matter
	size = p_size
	pixel_material = matter
	texture = _texture_for(matter, size, border_shade) if size.x > 0 and size.y > 0 else null
	body_size = size
	mass = size.x * size.y * mass_per_cell


## What `fit` sets is worked out from the RoomCrate, so crate.tscn doesn't store it.
func _validate_property(property: Dictionary) -> void:
	if property.name in ["texture", "pixel_material", "body_size", "mass"]:
		property.usage = (property.usage & ~PROPERTY_USAGE_STORAGE) | PROPERTY_USAGE_READ_ONLY


static func _texture_for(p_matter: StringName, p_size: Vector2i, p_shade: float) -> ImageTexture:
	var key := [p_matter, p_size, p_shade]
	if _textures.has(key):
		return _textures[key]
	var img := Image.create_empty(p_size.x, p_size.y, false, Image.FORMAT_RGBA8)
	var mat := _find_material(p_matter)
	var src: Image = mat.texture.get_image() if mat and mat.texture else null
	if src:
		src = src.duplicate()
		if src.is_compressed():
			src.decompress()
		src.convert(Image.FORMAT_RGBA8)
		var sw := src.get_width()
		var sh := src.get_height()
		for y in p_size.y:
			for x in p_size.x:
				var c := src.get_pixel(x % sw, y % sh)
				if x == 0 or y == 0 or x == p_size.x - 1 or y == p_size.y - 1:
					c = c.darkened(p_shade)
				c.a = 1.0
				img.set_pixel(x, y, c)
	else:
		var fill := mat.color if mat else Color.WHITE
		fill.a = 1.0
		img.fill(fill)
		var border := fill.darkened(p_shade)
		border.a = 1.0
		for x in p_size.x:
			img.set_pixel(x, 0, border)
			img.set_pixel(x, p_size.y - 1, border)
		for y in p_size.y:
			img.set_pixel(0, y, border)
			img.set_pixel(p_size.x - 1, y, border)
	var tex := ImageTexture.create_from_image(img)
	_textures[key] = tex
	return tex


static func _find_material(p_matter: StringName) -> PixelMaterial:
	for m: PixelMaterial in MATERIAL_SET.materials:
		if m.name == p_matter:
			return m
	return null


## The world cells it covers, snapped like ObjectSystem's boxes.
func rect() -> Rect2i:
	return Rect2i(Vector2i((global_position - Vector2(size) / 2.0).round()), size)
