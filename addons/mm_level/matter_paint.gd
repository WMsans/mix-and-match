class_name MatterPaint
extends RefCounted
## Paints shapes on an RGBA8 matter image. Every call clips to the image and returns the painted
## area, or Rect2i() when nothing lies inside.


static func _paint(img: Image, x: int, y: int, c: Color) -> void:
	img.set_pixel(x, y, Color(0, 0, 0, 0) if c.a == 0.0 else c)


static func rect(img: Image, r: Rect2i, c: Color) -> Rect2i:
	var x0 := maxi(r.position.x, 0)
	var y0 := maxi(r.position.y, 0)
	var x1 := mini(r.end.x, img.get_width())
	var y1 := mini(r.end.y, img.get_height())
	if x1 <= x0 or y1 <= y0:
		return Rect2i()
	for y in range(y0, y1):
		for x in range(x0, x1):
			_paint(img, x, y, c)
	return Rect2i(x0, y0, x1 - x0, y1 - y0)


static func brush(img: Image, center: Vector2i, size: int, c: Color) -> Rect2i:
	if size <= 0:
		return Rect2i()
	var half := size >> 1
	return rect(img, Rect2i(center - Vector2i(half, half), Vector2i(size, size)), c)


static func line(img: Image, a: Vector2i, b: Vector2i, width: int, c: Color) -> Rect2i:
	if width <= 0:
		return Rect2i()
	var result := Rect2i()
	var x0 := a.x
	var y0 := a.y
	var dx := absi(b.x - x0)
	var dy := -absi(b.y - y0)
	var sx := 1 if x0 < b.x else -1
	var sy := 1 if y0 < b.y else -1
	var err := dx + dy
	while true:
		var r := brush(img, Vector2i(x0, y0), width, c)
		if r.size != Vector2i.ZERO:
			result = r if result.size == Vector2i.ZERO else result.merge(r)
		if x0 == b.x and y0 == b.y:
			break
		var e2 := 2 * err
		if e2 >= dy:
			err += dy
			x0 += sx
		if e2 <= dx:
			err += dx
			y0 += sy
	return result


static func circle(img: Image, center: Vector2i, radius: int, c: Color) -> Rect2i:
	if radius < 0:
		return Rect2i()
	var r2 := radius * radius
	var min_x := 0
	var min_y := 0
	var max_x := -1
	var max_y := -1
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			if dx * dx + dy * dy > r2:
				continue
			var x := center.x + dx
			var y := center.y + dy
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			_paint(img, x, y, c)
			if max_x < min_x:
				min_x = x
				max_x = x
				min_y = y
				max_y = y
			else:
				min_x = mini(min_x, x)
				max_x = maxi(max_x, x)
				min_y = mini(min_y, y)
				max_y = maxi(max_y, y)
	if max_x < min_x:
		return Rect2i()
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


## Fills the closed smooth curve (Catmull-Rom) through `points`.
static func blob(img: Image, points: PackedVector2Array, c: Color) -> Rect2i:
	var n := points.size()
	if n < 3:
		return Rect2i()
	var curve := PackedVector2Array()
	for i in n:
		for step in 12:
			curve.append(points[i].cubic_interpolate(points[(i + 1) % n], points[posmod(i - 1, n)],
					points[(i + 2) % n], step / 12.0))
	return poly(img, curve, c)


static func poly(img: Image, points: PackedVector2Array, c: Color) -> Rect2i:
	if points.size() < 3:
		return Rect2i()
	var lo := points[0]
	var hi := points[0]
	for p in points:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var x0 := maxi(floori(lo.x), 0)
	var y0 := maxi(floori(lo.y), 0)
	var x1 := mini(ceili(hi.x), img.get_width())
	var y1 := mini(ceili(hi.y), img.get_height())
	var min_x := 0
	var min_y := 0
	var max_x := -1
	var max_y := -1
	for y in range(y0, y1):
		for x in range(x0, x1):
			if not Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), points):
				continue
			_paint(img, x, y, c)
			if max_x < min_x:
				min_x = x
				max_x = x
				min_y = y
				max_y = y
			else:
				min_x = mini(min_x, x)
				max_x = maxi(max_x, x)
				min_y = mini(min_y, y)
				max_y = maxi(max_y, y)
	if max_x < min_x:
		return Rect2i()
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


static func fill(img: Image, p: Vector2i, c: Color) -> Rect2i:
	var w := img.get_width()
	var h := img.get_height()
	if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h:
		return Rect2i()
	var target := img.get_pixel(p.x, p.y)
	var target_air := target.a == 0.0
	var target_rgba := target.to_rgba32()
	var seen := {p.y * w + p.x: true}
	var stack: Array[Vector2i] = [p]
	var min_x := p.x
	var max_x := p.x
	var min_y := p.y
	var max_y := p.y
	while not stack.is_empty():
		var q: Vector2i = stack.pop_back()
		_paint(img, q.x, q.y, c)
		min_x = mini(min_x, q.x)
		max_x = maxi(max_x, q.x)
		min_y = mini(min_y, q.y)
		max_y = maxi(max_y, q.y)
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := q + d
			if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h:
				continue
			var key := n.y * w + n.x
			if seen.has(key):
				continue
			var col := img.get_pixel(n.x, n.y)
			var same := col.a == 0.0 if target_air else col.to_rgba32() == target_rgba
			if not same:
				continue
			seen[key] = true
			stack.append(n)
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)
