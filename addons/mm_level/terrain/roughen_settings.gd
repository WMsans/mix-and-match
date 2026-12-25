class_name RoughenSettings
extends RefCounted
## `rooms/<id>.roughen`: the areas that were redone with their own settings, and the room as `roughen`
## last left it, to notice what was painted by hand since.

## Each {rect: Rect2i, amount: float, seed: int}, in the order they were made.
var areas: Array[Dictionary] = []
var size := Vector2i.ZERO
## The last output's RGBA bytes; empty = never roughened.
var cells := PackedByteArray()


static func read(path: String) -> RoughenSettings:
	var s := RoughenSettings.new()
	var file := ConfigFile.new()
	if not FileAccess.file_exists(path) or file.load(path) != OK:
		return s
	for section in file.get_sections():
		if section.begins_with("area"):
			s.areas.append({rect = file.get_value(section, "rect"), amount = file.get_value(section, "amount"),
				seed = file.get_value(section, "seed")})
	var png := Marshalls.base64_to_raw(file.get_value("last", "png", ""))
	var img := Image.new()
	if not png.is_empty() and img.load_png_from_buffer(png) == OK:
		img.convert(Image.FORMAT_RGBA8)
		s.remember(img)
	return s


func write(path: String) -> Error:
	var file := ConfigFile.new()
	for i in areas.size():
		for key: String in ["rect", "amount", "seed"]:
			file.set_value("area%d" % (i + 1), key, areas[i][key])
	if not cells.is_empty():
		var img := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, cells)
		file.set_value("last", "png", Marshalls.raw_to_base64(img.save_png_to_buffer()))
	return file.save(path)


func remember(img: Image) -> void:
	size = img.get_size()
	cells = img.get_data()


## Remembers only `area` of `img`, so edits elsewhere are still noticed.
func remember_area(img: Image, area: Rect2i) -> void:
	var last := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, cells)
	last.blit_rect(img, area, area.position)
	cells = last.get_data()


## Adds an area on top of the others; ones it covers are forgotten. seed < 0 = the next unused one.
func add_area(rect: Rect2i, amount: float, seed: int) -> void:
	if seed < 0:
		seed = 1
		for a in areas:
			seed = maxi(seed, a.seed + 1)
	areas = areas.filter(func(a: Dictionary) -> bool: return not rect.encloses(a.rect))
	areas.append({rect = rect, amount = amount, seed = seed})


## Where `img` differs from the last output, within `area`; no area when it doesn't.
func hand_edits(img: Image, area: Rect2i) -> Rect2i:
	var found := Rect2i()
	var data := img.get_data()
	if cells.is_empty() or size != img.get_size() or data == cells:
		return found
	var a := data.to_int32_array()
	var b := cells.to_int32_array()
	area = area.intersection(Rect2i(Vector2i.ZERO, size))
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if a[y * size.x + x] != b[y * size.x + x]:
				var cell := Rect2i(x, y, 1, 1)
				found = found.merge(cell) if found.has_area() else cell
	return found
