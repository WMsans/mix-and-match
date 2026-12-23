extends RefCounted

const ROCK := Color8(128, 128, 128)
const SAND := Color8(224, 192, 96)


func blank(w: int, h: int) -> Image:
	return Image.create_empty(w, h, false, Image.FORMAT_RGBA8)


func expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func test_rect_clips_and_reports() -> bool:
	var img := blank(8, 8)
	var r := MatterPaint.rect(img, Rect2i(6, 6, 5, 5), ROCK)
	if not expect(r, Rect2i(6, 6, 2, 2), "clipped rect"):
		return false
	if not expect(img.get_pixel(7, 7).to_rgba32(), ROCK.to_rgba32(), "inside pixel"):
		return false
	if not expect(img.get_pixel(5, 5).a, 0.0, "outside pixel"):
		return false
	return expect(MatterPaint.rect(img, Rect2i(10, 10, 2, 2), ROCK), Rect2i(), "fully outside")


func test_brush_square() -> bool:
	var img := blank(10, 10)
	var r := MatterPaint.brush(img, Vector2i(4, 4), 3, ROCK)
	if not expect(r, Rect2i(3, 3, 3, 3), "brush rect"):
		return false
	var ok := true
	for y in range(3, 6):
		for x in range(3, 6):
			ok = ok and expect(img.get_pixel(x, y).to_rgba32(), ROCK.to_rgba32(), "brush cell %d,%d" % [x, y])
	ok = ok and expect(img.get_pixel(2, 4).a, 0.0, "left of brush")
	ok = ok and expect(img.get_pixel(6, 4).a, 0.0, "right of brush")
	return ok


func test_line_width() -> bool:
	var img := blank(12, 9)
	var r := MatterPaint.line(img, Vector2i(1, 4), Vector2i(10, 4), 3, ROCK)
	if not expect(r, Rect2i(0, 3, 12, 3), "line rect"):
		return false
	var ok := true
	for y in range(3, 6):
		ok = ok and expect(img.get_pixel(5, y).to_rgba32(), ROCK.to_rgba32(), "line row %d" % y)
	ok = ok and expect(img.get_pixel(5, 2).a, 0.0, "above line")
	ok = ok and expect(img.get_pixel(5, 6).a, 0.0, "below line")
	return ok


func test_circle_cells() -> bool:
	var img := blank(9, 9)
	var r := MatterPaint.circle(img, Vector2i(4, 4), 2, ROCK)
	if not expect(r, Rect2i(2, 2, 5, 5), "circle rect"):
		return false
	var count := 0
	for y in 9:
		for x in 9:
			if img.get_pixel(x, y).a != 0.0:
				count += 1
	if not expect(count, 13, "circle cell count"):
		return false
	if not expect(img.get_pixel(4, 2).to_rgba32(), ROCK.to_rgba32(), "top of circle"):
		return false
	return expect(img.get_pixel(2, 2).a, 0.0, "corner outside circle")


func test_poly_ramp() -> bool:
	var img := blank(8, 8)
	var points := PackedVector2Array([Vector2(0, 8), Vector2(8, 8), Vector2(8, 0)])
	MatterPaint.poly(img, points, ROCK)
	var ok := true
	ok = ok and expect(img.get_pixel(7, 7).to_rgba32(), ROCK.to_rgba32(), "lower right filled")
	ok = ok and expect(img.get_pixel(5, 5).to_rgba32(), ROCK.to_rgba32(), "middle filled")
	ok = ok and expect(img.get_pixel(0, 0).a, 0.0, "upper left air")
	ok = ok and expect(img.get_pixel(2, 2).a, 0.0, "upper left half air")
	return ok


func test_fill_air_any_rgb() -> bool:
	var img := blank(6, 6)
	img.set_pixel(0, 0, Color(1, 1, 1, 0))
	img.set_pixel(5, 5, Color(0.2, 0.3, 0.4, 0))
	var r := MatterPaint.fill(img, Vector2i(3, 3), SAND)
	if not expect(r, Rect2i(0, 0, 6, 6), "fill rect"):
		return false
	for y in 6:
		for x in 6:
			if not expect(img.get_pixel(x, y).to_rgba32(), SAND.to_rgba32(), "filled %d,%d" % [x, y]):
				return false
	return true


func test_fill_stops_at_other_colour() -> bool:
	var img := blank(7, 7)
	img.fill_rect(Rect2i(3, 0, 1, 7), ROCK)
	var r := MatterPaint.fill(img, Vector2i(0, 0), SAND)
	if not expect(r, Rect2i(0, 0, 3, 7), "fill rect"):
		return false
	var ok := true
	ok = ok and expect(img.get_pixel(2, 6).to_rgba32(), SAND.to_rgba32(), "left side filled")
	ok = ok and expect(img.get_pixel(3, 0).to_rgba32(), ROCK.to_rgba32(), "barrier kept")
	ok = ok and expect(img.get_pixel(4, 0).a, 0.0, "right side untouched")
	return ok
