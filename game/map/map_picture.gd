class_name MapPicture
extends RefCounted
## A room's picture for the map: one pixel per CELLS_PER_PIXEL² block, sampled from the world's cells.

const CELLS_PER_PIXEL := 3
const CRUSHER := Color(0.35, 0.35, 0.4)
const GRATE := Color(0.75, 0.75, 0.8)


## Each pixel is the colour of its block's centre cell (the backdrop for air) on a seen screen, else clear.
## ponytail: GDScript sampling, about 14,400 get_color_at calls per screen; add a native
## PixelWorld.get_image(rect, step) if opening the map hitches past ~50 ms.
static func render(world: PixelWorld, rect: Rect2i, screens: Array[Vector2i], screen_size: Vector2i) -> Image:
	var size := (rect.size + Vector2i.ONE * (CELLS_PER_PIXEL - 1)) / CELLS_PER_PIXEL
	var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)  # starts clear
	var backdrop := world.backdrop_color
	for screen in screens:
		var area := Rect2i(screen * screen_size, screen_size).intersection(rect)
		var lo := (area.position - rect.position) / CELLS_PER_PIXEL
		var hi := (area.end - rect.position + Vector2i.ONE * (CELLS_PER_PIXEL - 1)) / CELLS_PER_PIXEL
		for y in range(lo.y, hi.y):
			for x in range(lo.x, hi.x):
				var cell := (rect.position + Vector2i(x, y) * CELLS_PER_PIXEL + Vector2i.ONE).min(rect.end - Vector2i.ONE)
				var c := world.get_color_at(cell)
				img.set_pixel(x, y, backdrop if c.a == 0.0 else c)
	return img


## The objects on the seen `screens` that are not cells, as {rect (world cells), color}: crates, crushers
## and grates. Anything on unseen screens only is left out.
static func overlays(objects: ObjectSystem, screens: Array[Vector2i], screen_size: Vector2i,
		material_set: PixelMaterialSet) -> Array:
	var colours := {}
	for m in material_set.materials:
		colours[m.name] = m.color
	var on_seen := func(r: Rect2i) -> bool:
		return screens.any(func(s: Vector2i) -> bool: return Rect2i(s * screen_size, screen_size).intersects(r))
	var out := []
	for c in objects.crates():
		if on_seen.call(c.rect()):
			out.append({rect = c.rect(), color = colours.get(c.matter, Color.WHITE)})
	for r in objects.crushers():
		if on_seen.call(r):
			out.append({rect = r, color = CRUSHER})
	for r in objects.grates():
		if on_seen.call(r):
			out.append({rect = r, color = GRATE})
	return out
