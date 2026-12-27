class_name Mockup
extends RefCounted
## Character maps, stamping and preview images for rooms. Depends on nothing outside this folder.

const AIR := "."
const MIXED_AIR := ","

const KIND_COLORS := {
	"entrance": Color(1.0, 0.85, 0.2),
	"word": Color(0.3, 0.9, 1.0),
	"slot": Color(0.4, 0.7, 1.0),
	"door": Color(0.9, 0.5, 0.2),
	"lift": Color(0.8, 0.4, 0.9),
	"crate": Color(0.6, 0.8, 0.3),
	"spring": Color(0.2, 0.9, 0.5),
	"crusher": Color(1.0, 0.25, 0.25),
	"grate": Color(0.6, 0.6, 0.7),
	"beacon": Color(1.0, 0.8, 0.3),
	"light": Color(1.0, 0.95, 0.6),
	"skylight": Color(0.55, 0.8, 1.0),
}


static func letters(palette: Dictionary) -> Dictionary:
	var names: Array[String] = []
	for material: Variant in palette.values():
		var material_name := String(material)
		if not names.has(material_name):
			names.append(material_name)
	names.sort()
	var used := {}
	var result := {}
	for material_name in names:
		var chosen := ""
		for i in material_name.length():
			var ch := material_name[i].to_lower()
			if ch >= "a" and ch <= "z" and not used.has(ch):
				chosen = ch
				break
		if chosen == "":
			for code in range(97, 123):
				var ch := char(code)
				if not used.has(ch):
					chosen = ch
					break
		if chosen == "":
			chosen = "?"
		used[chosen] = true
		result[StringName(material_name)] = chosen
	return result


static func legend(palette: Dictionary) -> PackedStringArray:
	var by_letter := letters(palette)
	var names: Array[String] = []
	for material: Variant in by_letter:
		names.append(String(material))
	names.sort()
	var lines := PackedStringArray()
	for material_name in names:
		lines.append("%s %s" % [by_letter[StringName(material_name)], material_name])
	return lines


static func _color_index(palette: Dictionary) -> Dictionary:
	var out := {}
	for color: Variant in palette:
		out[(color as Color).to_rgba32()] = String(palette[color])
	return out


static func _material_colors(palette: Dictionary) -> Dictionary:
	var out := {}
	for color: Variant in palette:
		var material := String(palette[color])
		if not out.has(material):
			out[material] = color as Color
	return out


static func room_map(room: Room, matter: Image, palette: Dictionary, area: Rect2i, scale: int) -> PackedStringArray:
	if scale <= 0:
		return PackedStringArray()
	var x0 := maxi(area.position.x, 0)
	var y0 := maxi(area.position.y, 0)
	var x1 := mini(area.end.x, matter.get_width())
	var y1 := mini(area.end.y, matter.get_height())
	if x1 <= x0 or y1 <= y0:
		return PackedStringArray()
	var cols := ceili(float(x1 - x0) / float(scale))
	var rows := ceili(float(y1 - y0) / float(scale))
	var color_index := _color_index(palette)
	var by_letter := letters(palette)
	var grid: Array = []
	for by in rows:
		var row: Array = []
		for bx in cols:
			var counts := {}
			var cell_x0 := x0 + bx * scale
			var cell_y0 := y0 + by * scale
			var cell_x1 := mini(x1, cell_x0 + scale)
			var cell_y1 := mini(y1, cell_y0 + scale)
			for y in range(cell_y0, cell_y1):
				for x in range(cell_x0, cell_x1):
					var col := matter.get_pixel(x, y)
					var key := "" if col.a == 0.0 else String(color_index.get(col.to_rgba32(), ""))
					counts[key] = int(counts.get(key, 0)) + 1
			row.append(_block_char(counts, by_letter))
		grid.append(row)
	_apply_markers(room, grid, x0, y0, x1, y1, scale)
	var lines := PackedStringArray()
	for row: Array in grid:
		var text := ""
		for ch: String in row:
			text += ch
		lines.append(text)
	return lines


static func _block_char(counts: Dictionary, by_letter: Dictionary) -> String:
	if counts.size() == 1:
		var only: String = counts.keys()[0]
		return AIR if only == "" else String(by_letter.get(StringName(only), "?"))
	var max_count := -1
	var best := ""
	for key: String in counts:
		var count: int = counts[key]
		if count > max_count:
			max_count = count
			best = key
		elif count == max_count:
			if best == "" and key != "":
				best = key
			elif best != "" and key != "" and key < best:
				best = key
	if best == "":
		return MIXED_AIR
	return String(by_letter.get(StringName(best), "?")).to_upper()


static func _apply_markers(room: Room, grid: Array, x0: int, y0: int, x1: int, y1: int, scale: int) -> void:
	if room == null or grid.is_empty():
		return
	var rows := grid.size()
	var cols: int = grid[0].size()
	for node in room.get_children():
		if node is RoomEntrance:
			_mark_block(grid, cols, rows, x0, y0, x1, y1, scale, Vector2i(node.position), "@")
		elif node is RoomWord:
			_mark_rect(grid, cols, rows, x0, y0, x1, y1, scale, Rect2i(Vector2i(node.position), RoomWord.SIZE), "=")
		elif node is RoomSlot:
			_mark_rect(grid, cols, rows, x0, y0, x1, y1, scale, Rect2i(Vector2i(node.position), RoomWord.SIZE), "_")
		elif node is RoomDoor:
			_mark_rect(grid, cols, rows, x0, y0, x1, y1, scale, Rect2i(Vector2i(node.position), node.size), "|")
		elif node is RoomLift:
			_mark_rect(grid, cols, rows, x0, y0, x1, y1, scale, Rect2i(Vector2i(node.position), node.size), "~")
		elif node is RoomCrate:
			_mark_rect(grid, cols, rows, x0, y0, x1, y1, scale, Rect2i(Vector2i(node.position), node.size), "%")
		elif node is RoomCrusher:
			_mark_rect(grid, cols, rows, x0, y0, x1, y1, scale, Rect2i(Vector2i(node.position), node.size), "v")
		elif node is RoomGrate:
			_mark_rect(grid, cols, rows, x0, y0, x1, y1, scale, Rect2i(Vector2i(node.position), node.size), "#")
		elif node is RoomSpring:
			_mark_block(grid, cols, rows, x0, y0, x1, y1, scale, Vector2i(node.position), "^")
		elif node is RoomLight:
			_mark_block(grid, cols, rows, x0, y0, x1, y1, scale, Vector2i(node.position), "*")


static func _mark_block(grid: Array, cols: int, rows: int, x0: int, y0: int, x1: int, y1: int,
		scale: int, cell: Vector2i, ch: String) -> void:
	if cell.x < x0 or cell.x >= x1 or cell.y < y0 or cell.y >= y1:
		return
	var bx := floori(float(cell.x - x0) / float(scale))
	var by := floori(float(cell.y - y0) / float(scale))
	if bx >= 0 and bx < cols and by >= 0 and by < rows:
		grid[by][bx] = ch


static func _mark_rect(grid: Array, cols: int, rows: int, x0: int, y0: int, x1: int, y1: int,
		scale: int, r: Rect2i, ch: String) -> void:
	if r.size.x <= 0 or r.size.y <= 0:
		return
	var left := maxi(r.position.x, x0)
	var top := maxi(r.position.y, y0)
	var right := mini(r.end.x, x1)
	var bottom := mini(r.end.y, y1)
	if right <= left or bottom <= top:
		return
	var bx0 := floori(float(left - x0) / float(scale))
	var bx1 := floori(float(right - 1 - x0) / float(scale))
	var by0 := floori(float(top - y0) / float(scale))
	var by1 := floori(float(bottom - 1 - y0) / float(scale))
	for by in range(maxi(by0, 0), mini(by1, rows - 1) + 1):
		for bx in range(maxi(bx0, 0), mini(bx1, cols - 1) + 1):
			grid[by][bx] = ch


static func world_map(world: WorldData, screens_by_id: Dictionary) -> PackedStringArray:
	var assigned := {}
	for room_id: Variant in screens_by_id:
		var rect: Rect2i = screens_by_id[room_id]
		var text := String(room_id).substr(0, 4)
		while text.length() < 5:
			text += " "
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				if x >= 0 and y >= 0 and x < world.grid_size.x and y < world.grid_size.y:
					assigned[Vector2i(x, y)] = text
	var lines := PackedStringArray()
	for y in world.grid_size.y:
		var row := ""
		for x in world.grid_size.x:
			row += String(assigned.get(Vector2i(x, y), "  .  "))
		lines.append(row)
	return lines


static func stamp(matter: Image, palette: Dictionary, lines: PackedStringArray, at: Vector2i, scale: int) -> String:
	var by_letter := letters(palette)
	var letter_to_material := {}
	for material: Variant in by_letter:
		letter_to_material[String(by_letter[material])] = String(material)
	var colors := _material_colors(palette)
	var cols := 0
	for row_index in lines.size():
		var text := lines[row_index]
		cols = maxi(cols, text.length())
		for col_index in text.length():
			var ch := text[col_index]
			if ch == " " or ch == "," or ch == ".":
				continue
			if not letter_to_material.has(ch.to_lower()):
				return "line %d col %d: unknown character '%s'" % [row_index + 1, col_index + 1, ch]
	if at.x < 0 or at.y < 0 or at.x + cols * scale > matter.get_width() \
			or at.y + lines.size() * scale > matter.get_height():
		return "stamp leaves the room"
	for row_index in lines.size():
		var text := lines[row_index]
		for col_index in text.length():
			var ch := text[col_index]
			if ch == " " or ch == ",":
				continue
			var pos := at + Vector2i(col_index * scale, row_index * scale)
			var color := Color(0, 0, 0, 0)
			if ch != ".":
				color = colors[letter_to_material[ch.to_lower()]]
			MatterPaint.rect(matter, Rect2i(pos, Vector2i(scale, scale)), color)
	return ""


static func preview(room: Room, matter: Image, scale: int) -> Image:
	var w := matter.get_width()
	var h := matter.get_height()
	var out := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var air := Color(0.08, 0.08, 0.1)
	for y in h:
		for x in w:
			var col := matter.get_pixel(x, y)
			out.set_pixel(x, y, air if col.a == 0.0 else Color(col.r, col.g, col.b, 1.0))
	if scale != 1:
		out.resize(maxi(w * scale, 1), maxi(h * scale, 1), Image.INTERPOLATE_NEAREST)
	var step := 16 * scale
	if step > 0:
		for x in range(0, out.get_width(), step):
			for y in out.get_height():
				out.set_pixel(x, y, out.get_pixel(x, y).lerp(Color.WHITE, 0.25))
		for y in range(0, out.get_height(), step):
			for x in out.get_width():
				out.set_pixel(x, y, out.get_pixel(x, y).lerp(Color.WHITE, 0.25))
	if room != null:
		for node in room.get_children():
			var kind := _kind_of(node)
			if kind == "":
				continue
			var r := _node_rect(node)
			var scaled := Rect2i(roundi(r.position.x * scale), roundi(r.position.y * scale),
					roundi(r.size.x * scale), roundi(r.size.y * scale))
			_outline_rect(out, scaled, KIND_COLORS[kind])
	return out


static func _kind_of(node: Node) -> String:
	if node is RoomEntrance:
		return "entrance"
	if node is RoomWord:
		return "word"
	if node is RoomSlot:
		return "slot"
	if node is RoomDoor:
		return "door"
	if node is RoomLift:
		return "lift"
	if node is RoomCrate:
		return "crate"
	if node is RoomSpring:
		return "spring"
	if node is RoomCrusher:
		return "crusher"
	if node is RoomGrate:
		return "grate"
	if node is RoomBeacon:
		return "beacon"
	if node is RoomSkylight:
		return "skylight"
	if node is RoomLight:
		return "light"
	return ""


static func _node_rect(node: Node) -> Rect2:
	var p: Vector2 = (node as Node2D).position
	if node is RoomEntrance:
		return Rect2(p - Vector2(4, 16), Vector2(8, 16))
	if node is RoomWord or node is RoomSlot:
		return Rect2(p, RoomWord.SIZE)
	if node is RoomDoor:
		return Rect2(p, Vector2((node as RoomDoor).size))
	if node is RoomLift:
		return Rect2(p, Vector2((node as RoomLift).size))
	if node is RoomCrate:
		return Rect2(p, Vector2((node as RoomCrate).size))
	if node is RoomCrusher:
		return Rect2(p, Vector2((node as RoomCrusher).size))
	if node is RoomGrate:
		return Rect2(p, Vector2((node as RoomGrate).size))
	return Rect2(p - Vector2(4, 4), Vector2(8, 8))


static func _outline_rect(img: Image, r: Rect2i, color: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var x0 := clampi(r.position.x, 0, w)
	var x1 := clampi(r.end.x, 0, w)
	var y0 := clampi(r.position.y, 0, h)
	var y1 := clampi(r.end.y, 0, h)
	if x1 <= x0 or y1 <= y0:
		return
	for x in range(x0, x1):
		if r.position.y >= 0 and r.position.y < h:
			img.set_pixel(x, r.position.y, color)
		var bottom := r.end.y - 1
		if bottom >= 0 and bottom < h:
			img.set_pixel(x, bottom, color)
	for y in range(y0, y1):
		if r.position.x >= 0 and r.position.x < w:
			img.set_pixel(r.position.x, y, color)
		var right := r.end.x - 1
		if right >= 0 and right < w:
			img.set_pixel(right, y, color)
