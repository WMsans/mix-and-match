class_name TerrainCheck
extends RefCounted
## Compares a room's matter with its sketch and names what a player would notice: changed openings,
## cut rock, blocked objects, leaks, places cut off or joined, floors that can't be walked.

## Pieces smaller than this many positions of the player's box are ignored.
const PLACE := 48
## How far from where the sketch's liquid could get still counts as the same pool.
const LEAK := 16.0
const NEAR := 12  # an issue this close to another is part of it; twice that for the same kind


## Each {text: String, rect: Rect2i} in room cells. Damage already named hides later findings beside it.
static func issues(sketch: Image, matter: Image, palette: Dictionary, keep: Array[Rect2i]) -> Array[Dictionary]:
	var w := sketch.get_width()
	var h := sketch.get_height()
	var drawn_kinds := TerrainShaper.classify(sketch, palette)
	var kinds := TerrainShaper.classify(matter, palette)
	var drawn := TerrainShaper._solids(drawn_kinds)
	var solid := TerrainShaper._solids(kinds)
	var found: Array[Dictionary] = []
	_openings(found, drawn, solid, w, h)
	_objects(found, drawn, solid, w, h, keep)
	_cuts(found, drawn, solid, w, h)
	_leaks(found, sketch, matter, palette, drawn, solid, w, h)
	_places(found, drawn, solid, w, h)
	_floors(found, drawn, solid, w, h)
	return found


static func _add(found: Array[Dictionary], text: String, rect: Rect2i) -> void:
	for f in found:
		if f.text == text and f.rect.grow(NEAR * 2).intersects(rect):
			f.rect = f.rect.merge(rect)
			return
		if f.rect.grow(NEAR).intersects(rect):
			return
	found.append({text = text, rect = rect})


static func _openings(found: Array[Dictionary], drawn: PackedByteArray, solid: PackedByteArray, w: int, h: int) -> void:
	for y in h:
		for x: int in [0, w - 1]:
			if drawn[y * w + x] != solid[y * w + x]:
				_add(found, "the opening at the room's edge changed", Rect2i(x, y, 1, 1))
	for x in w:
		for y: int in [0, h - 1]:
			if drawn[y * w + x] != solid[y * w + x]:
				_add(found, "the opening at the room's edge changed", Rect2i(x, y, 1, 1))


static func _objects(found: Array[Dictionary], drawn: PackedByteArray, solid: PackedByteArray, w: int, h: int, keep: Array[Rect2i]) -> void:
	for r in keep:
		r = r.intersection(Rect2i(0, 0, w, h))
		var bad := Rect2i()
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if drawn[y * w + x] != solid[y * w + x]:
					var cell := Rect2i(x, y, 1, 1)
					bad = bad.merge(cell) if bad.has_area() else cell
		if bad.has_area():
			_add(found, "the rock around an object changed", bad)


## Walks thin rock in windows: wherever drawn rock runs through a window from side to side, what is left
## must still join those sides inside it.
static func _cuts(found: Array[Dictionary], drawn: PackedByteArray, solid: PackedByteArray, w: int, h: int) -> void:
	var depth := TerrainShaper.field(drawn, w, h)
	var thin := TerrainShaper._thinness(depth, w, h, TerrainShaper.THIN / 2.0, 1.0)
	var done := {}
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var i := y * w + x
			if thin[i] > 0.0 or depth[i] < maxf(maxf(depth[i - 1], depth[i + 1]), maxf(depth[i - w], depth[i + w])):
				continue
			var spot := Vector2i(x / 8, y / 8)
			if done.has(spot):
				continue
			done[spot] = true
			var r := Rect2i(x, y, 1, 1).grow(20).intersection(Rect2i(0, 0, w, h))
			var was := _window(drawn, w, r)
			var now := _window(solid, w, r)
			var here: int = was.label[(y - r.position.y) * r.size.x + x - r.position.x]
			var sides := _sides(was.label, r.size, here)
			if sides.size() < 2:
				continue
			var first := _labels_near(now, r.size, sides[0])
			for k in range(1, sides.size()):
				var other := _labels_near(now, r.size, sides[k])
				if first.keys().any(func(id: int) -> bool: return other.has(id)):
					continue
				var gap := Rect2i()
				for gy in range(maxi(r.position.y, y - 12), mini(r.end.y, y + 13)):
					for gx in range(maxi(r.position.x, x - 12), mini(r.end.x, x + 13)):
						if drawn[gy * w + gx] and not solid[gy * w + gx]:
							var cell := Rect2i(gx, gy, 1, 1)
							gap = gap.merge(cell) if gap.has_area() else cell
				if gap.has_area():
					_add(found, "thin rock is cut through", gap)
				break


static func _window(mask: PackedByteArray, w: int, r: Rect2i) -> Dictionary:
	var part := PackedByteArray()
	for y in range(r.position.y, r.end.y):
		part.append_array(mask.slice(y * w + r.position.x, y * w + r.end.x))
	return TerrainShaper.pieces(part, r.size.x, r.size.y)


## The window's border cells in order around it.
static func _border(size: Vector2i) -> PackedInt32Array:
	var out := PackedInt32Array()
	for x in size.x:
		out.append(x)
	for y in range(1, size.y):
		out.append(y * size.x + size.x - 1)
	for x in range(size.x - 2, -1, -1):
		out.append((size.y - 1) * size.x + x)
	for y in range(size.y - 2, 0, -1):
		out.append(y * size.x)
	return out


## Runs of border positions where piece `id` reaches the window's border.
static func _sides(label: PackedInt32Array, size: Vector2i, id: int) -> Array[PackedInt32Array]:
	var ring := _border(size)
	var n := ring.size()
	var start := 0
	while start < n and label[ring[start]] == id:
		start += 1
	var out: Array[PackedInt32Array] = []
	if start == n:
		return out
	var run := PackedInt32Array()
	for k in range(1, n + 1):
		var at := (start + k) % n
		if label[ring[at]] == id:
			run.append(at)
		elif not run.is_empty():
			out.append(run)
			run = PackedInt32Array()
	return out


## The rock pieces at the border positions of `side` or up to 10 cells along from them.
static func _labels_near(now: Dictionary, size: Vector2i, side: PackedInt32Array) -> Dictionary:
	var ring := _border(size)
	var out := {}
	for k in range(-10, side.size() + 10):
		var at := posmod(side[0] + k, ring.size())
		var id: int = now.label[ring[at]]
		if now.solid[id]:
			out[id] = true
	return out


## Liquid (down and sideways) and sand (down and diagonally) must not get anywhere the sketch's couldn't.
static func _leaks(found: Array[Dictionary], sketch: Image, matter: Image, palette: Dictionary,
		drawn: PackedByteArray, solid: PackedByteArray, w: int, h: int) -> void:
	for color: Color in palette:
		var m: StringName = palette[color]
		if not m in TerrainShaper.FILL_NAMES:
			continue
		var pixel := color.to_abgr32()
		var allowed := _flow(sketch, pixel, drawn, w, h, m == &"sand")
		var got := _flow(matter, pixel, solid, w, h, m == &"sand")
		if got.order.is_empty():
			if not allowed.order.is_empty():
				_add(found, "the %s is gone" % m, Rect2i(allowed.order[0] % w, allowed.order[0] / w, 1, 1))
			continue
		var reach := PackedByteArray()
		reach.resize(w * h)
		for i: int in allowed.order:
			reach[i] = 1
		var away := TerrainShaper.field(reach, w, h)
		for i: int in got.order:
			if away[i] > -LEAK and not allowed.order.is_empty():
				continue
			var hole := Rect2i(i % w, i / w, 1, 1)
			var at := i
			var through := Rect2i()
			while at >= 0:
				if drawn[at]:
					var cell := Rect2i(at % w, at / w, 1, 1)
					through = through.merge(cell) if through.has_area() else cell
				at = got.from[at]
			_add(found, "%s can drain out" % m, through if through.has_area() else hole)
			break  # ponytail: one leak per material; the next shows once this one is fixed


## Where `pixel`'s cells can flow: {order: cells reached, from: per cell, the one before it or -1}.
static func _flow(img: Image, pixel: int, solid: PackedByteArray, w: int, h: int, powder: bool) -> Dictionary:
	var pixels := img.get_data().to_int32_array()
	var from := PackedInt32Array()
	from.resize(w * h)
	from.fill(-2)
	var order := PackedInt32Array()
	for i in w * h:
		if pixels[i] & 0xffffffff == pixel:
			from[i] = -1
			order.append(i)
	var at := 0
	while at < order.size():
		var i := order[at]
		at += 1
		var x := i % w
		var below := i + w if i + w < w * h else -1
		var steps: Array[int] = [below]
		if powder:
			if below >= 0:
				steps.append_array([below - 1 if x > 0 else -1, below + 1 if x < w - 1 else -1])
		else:
			steps.append_array([i - 1 if x > 0 else -1, i + 1 if x < w - 1 else -1])
		for n in steps:
			if n >= 0 and from[n] == -2 and not solid[n]:
				from[n] = i
				order.append(n)
	return {order = order, from = from}


## The top-left cells where the player's box fits.
static func _fits(solid: PackedByteArray, w: int, h: int) -> PackedByteArray:
	var sum := PackedInt32Array()
	sum.resize((w + 1) * (h + 1))
	for y in h:
		var row := 0
		for x in w:
			row += solid[y * w + x]
			sum[(y + 1) * (w + 1) + x + 1] = sum[y * (w + 1) + x + 1] + row
	var out := PackedByteArray()
	out.resize(w * h)
	var box := TerrainShaper.PLAYER
	for y in h - box.y + 1:
		for x in w - box.x + 1:
			var a := y * (w + 1) + x
			var b := a + box.y * (w + 1)
			out[y * w + x] = int(sum[b + box.x] - sum[b] - sum[a + box.x] + sum[a] == 0)
	return out


static func _places(found: Array[Dictionary], drawn: PackedByteArray, solid: PackedByteArray, w: int, h: int) -> void:
	var was_fit := _fits(drawn, w, h)
	var now_fit := _fits(solid, w, h)
	var was := TerrainShaper.pieces(was_fit, w, h)
	var now := TerrainShaper.pieces(now_fit, w, h)
	var shared := {}  # [drawn place, place] -> cells in both
	for i in w * h:
		if was_fit[i] and now_fit[i]:
			var key := Vector2i(was.label[i], now.label[i])
			shared[key] = shared.get(key, 0) + 1
	var parts := {}  # drawn place -> places it became
	var sources := {}  # place -> drawn places in it
	for key: Vector2i in shared:
		if shared[key] >= PLACE:
			parts.get_or_add(key.x, []).append(key.y)
			sources.get_or_add(key.y, []).append(key.x)
	for id in was.size.size():
		if not was.solid[id] or was.size[id] < PLACE * 4:
			continue
		if not parts.has(id):
			_add(found, "a place is cut off: it is filled in", _bounds(was.label, id, w, h))
			continue
		for k in range(1, parts[id].size()):
			_add(found, "a place is cut off: the player no longer fits through",
					_between(was.label, id, now.label, parts[id][0], parts[id][k], now_fit, w, h))
	for id: int in sources:
		for k in range(1, sources[id].size()):
			_add(found, "two separate places are joined",
					_between(now.label, id, was.label, sources[id][0], sources[id][k], was_fit, w, h))


static func _bounds(label: PackedInt32Array, id: int, w: int, h: int) -> Rect2i:
	var out := Rect2i()
	for i in w * h:
		if label[i] == id:
			var cell := Rect2i(i % w, i / w, 1, 1)
			out = out.merge(cell) if out.has_area() else cell
	return Rect2i(out.position, out.size + TerrainShaper.PLAYER - Vector2i.ONE)


## Shortest way inside piece `within` of `label` from piece `a` to piece `b` of `other`: the cells the
## player's box covers on the longest part of it where `fit` has no room.
static func _between(label: PackedInt32Array, within: int, other: PackedInt32Array, a: int, b: int,
		fit: PackedByteArray, w: int, h: int) -> Rect2i:
	var from := PackedInt32Array()
	from.resize(w * h)
	from.fill(-2)
	var order := PackedInt32Array()
	for i in w * h:
		if label[i] == within and other[i] == a:
			from[i] = -1
			order.append(i)
	var at := 0
	while at < order.size():
		var i := order[at]
		at += 1
		if other[i] == b:
			var longest := Rect2i()
			var most := 0
			var run := Rect2i()
			var n := 0
			while i >= 0:
				if fit[i]:
					run = Rect2i()
					n = 0
				else:
					var cell := Rect2i(Vector2i(i % w, i / w), TerrainShaper.PLAYER)
					run = run.merge(cell) if n > 0 else cell
					n += 1
					if n > most:
						most = n
						longest = run
				i = from[i]
			return longest
		var x := i % w
		for n: int in [i - 1 if x > 0 else -1, i + 1 if x < w - 1 else -1, i - w, i + w if i + w < w * h else -1]:
			if n >= 0 and from[n] == -2 and label[n] == within:
				from[n] = i
				order.append(n)
	return Rect2i()


static func _floors(found: Array[Dictionary], drawn: PackedByteArray, solid: PackedByteArray, w: int, h: int) -> void:
	for line in TerrainShaper.floor_lines(drawn, w, h):
		if line.size() < TerrainShaper.PLAYER.x:
			continue
		var before := -1
		for p in line:
			var y := TerrainShaper._floor_near(solid, w, h, int(p.x), int(p.y))
			if before >= 0 and absi(y - before) > TerrainShaper.STEP:
				_add(found, "a floor has a step the player can't walk up", Rect2i(int(p.x) - 1, mini(y, before), 2, absi(y - before)))
			before = y
