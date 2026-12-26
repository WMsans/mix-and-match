class_name TexturesUtil

# Dynamic-body textures cut from the project's block textures.

const DIR := "res://textures/db32/blocks/"


static func box(w: int, h: int, texture_name: StringName) -> ImageTexture:
	return ImageTexture.create_from_image(_fill(texture_name, w, h))


static func disc(diameter: int, texture_name: StringName) -> ImageTexture:
	var image := _fill(texture_name, diameter, diameter)
	var r := diameter / 2.0
	for y: int in diameter:
		for x: int in diameter:
			var dx := x + 0.5 - r
			var dy := y + 0.5 - r
			if dx * dx + dy * dy > r * r:
				image.set_pixel(x, y, Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(image)


static func _fill(texture_name: StringName, w: int, h: int) -> Image:
	var source := (load(DIR + String(texture_name) + ".png") as Texture2D).get_image()
	source.convert(Image.FORMAT_RGBA8)
	var image := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y: int in h:
		for x: int in w:
			image.set_pixel(x, y, source.get_pixel(x % source.get_width(), y % source.get_height()))
	return image
