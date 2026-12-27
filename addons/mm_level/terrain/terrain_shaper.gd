class_name TerrainShaper
extends RefCounted
## Turns a flat sketch into natural rock: warped outlines, lumps, veins, gravel, level liquid.
## Pure and deterministic: the same arguments always give the same pixels. Noise follows world
## position, so neighbouring rooms' patterns join.
##
## Shapes are signed distance fields (cells to the nearest edge, positive inside rock). The result is
## the sketch's field mixed with a roughened one; the mix is 0 at the room's edge, at objects and at
## `smooth` or built edges, so those come out exactly as drawn.

enum { AIR, ROCK, BUILT, FILL }  # what a sketch cell is; BUILT keeps its edge, FILL is loose or liquid

const BUILT_NAMES: Array[StringName] = [&"wood", &"wood_seal", &"door", &"lift"]
const FILL_NAMES: Array[StringName] = [&"water", &"lava", &"sand", &"radiant"]
## The player's box, and the tallest step it walks up.
const PLAYER := Vector2i(8, 16)
const STEP := 3

const EDGE_FADE := 30.0  # cells over which roughness grows from the room's edge
const KEEP_FADE := 9.0  # and from an object or a smooth edge, after KEEP_CLEAR cells of none
const KEEP_CLEAR := 3.0
const AREA_BLEND := 8.0
const REACH := 24.0  # no edge moves further than this
const THIN := 16.0  # rock thinner than this gets no bites
const NARROW := 20.0  # passages narrower than this get no lumps
const HEADROOM := 24  # kept above walkable floors, where the sketch had it
const LOOSE := 60  # smaller specks of rock or air that nobody drew are dropped
const FLOW := 14.0  # how far liquid is refilled beyond where it was drawn


## `origin` is the room's top-left world cell; `keep` holds rectangles that must stay as sketched; each
## area is {rect: Rect2i, amount: float, seed: int}, later ones on top.
static func shape(sketch: Image, palette: Dictionary, origin: Vector2i, keep: Array[Rect2i],
		areas: Array[Dictionary]) -> Image:
	var w := sketch.get_width()
	var h := sketch.get_height()
	var kinds := classify(sketch, palette)
	var drawn := _solids(kinds)
	var drawn_field := field(drawn, w, h)
	var amount := _amounts(kinds, keep, w, h)
	var out_field := _mix(drawn_field, _rough(drawn_field, w, h, origin, 0, Rect2i(0, 0, w, h)), amount, 1.0)
	for area in areas:
		var r: Rect2i = area.rect.intersection(Rect2i(0, 0, w, h))
		if not r.has_area():
			continue
		var redone := _mix(drawn_field, _rough(drawn_field, w, h, origin, area.seed, r), amount, area.amount)
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var inside := minf(minf(x - r.position.x, r.end.x - 1 - x), minf(y - r.position.y, r.end.y - 1 - y))
				var i := y * w + x
				out_field[i] = lerpf(out_field[i], redone[i], minf(inside / AREA_BLEND, 1.0))
	var solid := PackedByteArray()
	solid.resize(w * h)
	for i in w * h:
		solid[i] = int(out_field[i] > 0.0) if amount[i] > 0.0 else drawn[i]

	_despeckle(solid, amount, w, h)
	_smooth_floors(solid, drawn, amount, w, h)
	_close_cracks(solid, amount, w, h)
	_drop_loose(solid, drawn, amount, w, h)
	return _paint(sketch, palette, kinds, solid, w, h, origin)


## What each cell is, by its colour's material: rock unless it is air, built or loose.
static func classify(img: Image, palette: Dictionary) -> PackedByteArray:
	var kind_of := {LevelSession.SMOOTH.to_abgr32(): BUILT}
	for color: Color in palette:
		var m: StringName = palette[color]
		kind_of[color.to_abgr32()] = BUILT if m in BUILT_NAMES else (FILL if m in FILL_NAMES else ROCK)
	var pixels := img.get_data().to_int32_array()
	var kinds := PackedByteArray()
	kinds.resize(pixels.size())
	for i in pixels.size():
		var p := pixels[i] & 0xffffffff
		kinds[i] = AIR if p >> 24 == 0 else kind_of.get(p, ROCK)
	return kinds


static func _solids(kinds: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(kinds.size())
	for i in kinds.size():
		out[i] = int(kinds[i] == ROCK or kinds[i] == BUILT)
	return out


## Signed distance in cells from each cell to the nearest cell of the other kind, less a half:
## positive in the mask, negative outside. Within one kind the walk to the nearest edge never leaves it,
## so one transform serves both sides. Chamfer 1, 4/3.
static func field(mask: PackedByteArray, w: int, h: int) -> PackedFloat32Array:
	var d := PackedFloat32Array()
	d.resize(w * h)
	d.fill(1000.0)
	for y in h:
		var row := y * w
		for x in w:
			var i := row + x
			var m := mask[i]
			var best := d[i]
			if x > 0:
				best = minf(best, d[i - 1] + 1.0 if mask[i - 1] == m else 1.0)
			if y > 0:
				best = minf(best, d[i - w] + 1.0 if mask[i - w] == m else 1.0)
				if x > 0:
					best = minf(best, d[i - w - 1] + 1.3333 if mask[i - w - 1] == m else 1.3333)
				if x < w - 1:
					best = minf(best, d[i - w + 1] + 1.3333 if mask[i - w + 1] == m else 1.3333)
			d[i] = best
	for y in range(h - 1, -1, -1):
		var row := y * w
		for x in range(w - 1, -1, -1):
			var i := row + x
			var m := mask[i]
			var best := d[i]
			if x < w - 1:
				best = minf(best, d[i + 1] + 1.0 if mask[i + 1] == m else 1.0)
			if y < h - 1:
				best = minf(best, d[i + w] + 1.0 if mask[i + w] == m else 1.0)
				if x < w - 1:
					best = minf(best, d[i + w + 1] + 1.3333 if mask[i + w + 1] == m else 1.3333)
				if x > 0:
					best = minf(best, d[i + w - 1] + 1.3333 if mask[i + w - 1] == m else 1.3333)
			d[i] = best
	for i in w * h:
		d[i] = d[i] - 0.5 if mask[i] else 0.5 - d[i]
	return d


## Connected pieces (by edges) of equal cells: {label: per cell, solid, size, loose: per piece}.
## A loose piece doesn't touch the border.
static func pieces(mask: PackedByteArray, w: int, h: int) -> Dictionary:
	var label := PackedInt32Array()
	label.resize(w * h)
	label.fill(-1)
	var solid := PackedByteArray()
	var size := PackedInt32Array()
	var loose := PackedByteArray()
	var todo := PackedInt32Array()
	todo.resize(w * h)
	for start in w * h:
		if label[start] >= 0:
			continue
		var id := size.size()
		var m := mask[start]
		var free := 1
		var n := 1
		var at := 0
		todo[0] = start
		label[start] = id
		while at < n:
			var i := todo[at]
			at += 1
			var x := i % w
			if x > 0:
				if label[i - 1] < 0 and mask[i - 1] == m:
					label[i - 1] = id
					todo[n] = i - 1
					n += 1
			else:
				free = 0
			if x < w - 1:
				if label[i + 1] < 0 and mask[i + 1] == m:
					label[i + 1] = id
					todo[n] = i + 1
					n += 1
			else:
				free = 0
			if i >= w:
				if label[i - w] < 0 and mask[i - w] == m:
					label[i - w] = id
					todo[n] = i - w
					n += 1
			else:
				free = 0
			if i < (h - 1) * w:
				if label[i + w] < 0 and mask[i + w] == m:
					label[i + w] = id
					todo[n] = i + w
					n += 1
			else:
				free = 0
		solid.append(m)
		size.append(n)
		loose.append(free)
	return {label = label, solid = solid, size = size, loose = loose}


## Walkable floor lines of a mask: chains of [x, y] cells, one per column left to right, where y is the
## solid cell stood on, each at most STEP from the last, with the player's height free above.
static func floor_lines(solid: PackedByteArray, w: int, h: int) -> Array[PackedVector2Array]:
	var lines: Array[PackedVector2Array] = []
	var open: Array[int] = []  # lines that reach the previous column
	for x in w:
		var next: Array[int] = []
		var air := PLAYER.y  # above the room counts as open
		for y in h:
			if not solid[y * w + x]:
				air += 1
				continue
			if air >= PLAYER.y and y > 0:
				var joined := -1
				for id in open:
					if absf(lines[id][-1].y - y) <= STEP:
						joined = id
						break
				if joined >= 0:
					open.erase(joined)
				else:
					joined = lines.size()
					lines.append(PackedVector2Array())
				lines[joined].append(Vector2(x, y))
				next.append(joined)
			air = 0
		open = next
	return lines


## How rough each cell may be, 0 to 1.
static func _amounts(kinds: PackedByteArray, keep: Array[Rect2i], w: int, h: int) -> PackedFloat32Array:
	var fixed := PackedByteArray()
	fixed.resize(w * h)
	var any := false
	for i in w * h:
		if kinds[i] == BUILT:
			fixed[i] = 1
			any = true
	for r in keep:
		r = r.intersection(Rect2i(0, 0, w, h))
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				fixed[y * w + x] = 1
				any = true
	var away := field(fixed, w, h) if any else PackedFloat32Array()
	var out := PackedFloat32Array()
	out.resize(w * h)
	for y in h:
		for x in w:
			var i := y * w + x
			var a := smoothstep(0.0, EDGE_FADE, minf(minf(x, w - 1 - x), minf(y, h - 1 - y)))
			if any:
				a *= clampf((-away[i] - KEEP_CLEAR) / KEEP_FADE, 0.0, 1.0)
			out[i] = a
	return out


static func _mix(drawn: PackedFloat32Array, rough: PackedFloat32Array, amount: PackedFloat32Array,
		scale: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(drawn.size())
	for i in drawn.size():
		out[i] = lerpf(drawn[i], rough[i], amount[i] * scale)
	return out


static func _noise(seed: int, salt: int, cells: float, octaves := 1) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = hash(Vector2i(seed, salt))
	n.noise_type = FastNoiseLite.TYPE_VALUE_CUBIC
	n.frequency = 1.0 / cells
	n.fractal_type = FastNoiseLite.FRACTAL_FBM if octaves > 1 else FastNoiseLite.FRACTAL_NONE
	n.fractal_octaves = octaves
	return n


static func _random(x: int, y: int, salt: int, seed: int) -> float:
	return (hash(Vector4i(x, y, salt, seed)) & 0xffffff) / float(0x1000000)


## The roughened field over `area`; outside it the values are the drawn ones.
static func _rough(drawn: PackedFloat32Array, w: int, h: int, origin: Vector2i, seed: int, area: Rect2i) -> PackedFloat32Array:
	var reach := area.grow(int(REACH) + 8).intersection(Rect2i(0, 0, w, h))
	var thin := _thinness(drawn, w, h, THIN / 2.0, 1.0)
	var narrow := _thinness(drawn, w, h, NARROW / 2.0, -1.0)
	var soft := _blurred(drawn, w, h, 2)
	var big_x := _noise(seed, 11, 45, 3)
	var big_y := _noise(seed, 21, 45, 3)
	var mid_x := _noise(seed, 12, 13, 3)
	var mid_y := _noise(seed, 22, 13, 3)
	var fine_x := _noise(seed, 13, 9)
	var fine_y := _noise(seed, 23, 9)
	var calm_noise := _noise(0, 5, 60)

	var warped := drawn.duplicate()
	var solid := PackedByteArray()
	solid.resize(w * h)
	for i in w * h:
		solid[i] = int(drawn[i] > 0.0)
	for y in range(reach.position.y, reach.end.y):
		for x in range(reach.position.x, reach.end.x):
			var i := y * w + x
			if absf(drawn[i]) > REACH:
				continue
			var wx := x + origin.x
			var wy := y + origin.y
			var calm := clampf(0.55 + 2.2 * calm_noise.get_noise_2d(wx, wy), 0.15, 1.0)
			var bx := 20.0 * big_x.get_noise_2d(wx, wy)
			var by := 20.0 * big_y.get_noise_2d(wx, wy)
			# Thin rock moves as one piece: the short waves that would fold or snap it are damped.
			var detail := calm * clampf(thin[i] / 10.0, 0.3, 1.0)
			var dx := bx + detail * (17.0 * mid_x.get_noise_2d(wx, wy) + 9.0 * fine_x.get_noise_2d(wx, wy))
			var dy := by + detail * (17.0 * mid_y.get_noise_2d(wx, wy) + 9.0 * fine_y.get_noise_2d(wx, wy))
			var v := _sample(soft, w, h, x + dx, y + dy)
			if thin[i] < 12.0:
				var k := clampi(roundi(y + by * 0.6), 0, h - 1) * w + clampi(roundi(x + bx * 0.6), 0, w - 1)
				if thin[k] <= 0.0 and drawn[k] > 1.0:
					v = maxf(v, 0.5)
			warped[i] = v
			solid[i] = int(v > 0.0)
	_lumps(solid, warped, thin, narrow, w, h, origin, seed, reach, calm_noise)
	return field(solid, w, h)


## Distance to the nearest part of `drawn`'s rock (side 1) or air (side -1) that is thinner than twice
## `half`; 0 inside it.
static func _thinness(drawn: PackedFloat32Array, w: int, h: int, half: float, side: float) -> PackedFloat32Array:
	var core := PackedByteArray()
	core.resize(w * h)
	for i in w * h:
		core[i] = int(drawn[i] * side >= half - 0.5)
	var to_core := field(core, w, h)
	var thin := PackedByteArray()
	thin.resize(w * h)
	var any := false
	for i in w * h:
		if drawn[i] * side > 0.0 and to_core[i] < -(half + 1.5):
			thin[i] = 1
			any = true
	var out := PackedFloat32Array()
	out.resize(w * h)
	if not any:
		out.fill(1000.0)
		return out
	var away := field(thin, w, h)
	for i in w * h:
		out[i] = maxf(-away[i], 0.0)
	return out


## Box blur of radius `r`, edges repeated.
static func _blurred(src: PackedFloat32Array, w: int, h: int, r: int) -> PackedFloat32Array:
	var out := src
	for pass_ in 2:
		var from := out
		out = PackedFloat32Array()
		out.resize(w * h)
		var along := 1 if pass_ == 0 else w
		var across := w if pass_ == 0 else 1
		var n := w if pass_ == 0 else h
		for line in (h if pass_ == 0 else w):
			var base := line * across
			var sum := 0.0
			for k in range(-r, r + 1):
				sum += clampf(from[base + clampi(k, 0, n - 1) * along], -REACH, REACH)
			for k in n:
				out[base + k * along] = sum / (2 * r + 1)
				sum += clampf(from[base + mini(k + r + 1, n - 1) * along], -REACH, REACH) \
						- clampf(from[base + maxi(k - r, 0) * along], -REACH, REACH)
	return out


static func _sample(f: PackedFloat32Array, w: int, h: int, x: float, y: float) -> float:
	x = clampf(x, 0.0, w - 1.001)
	y = clampf(y, 0.0, h - 1.001)
	var x0 := int(x)
	var y0 := int(y)
	var i := y0 * w + x0
	var tx := x - x0
	return lerpf(lerpf(f[i], f[i + 1], tx), lerpf(f[i + w], f[i + w + 1], tx), y - y0)


## Knobs along the edge, 6 to 20 cells wide, low ones on floors; a few bites out of thick walls.
static func _lumps(solid: PackedByteArray, shape_field: PackedFloat32Array, thin: PackedFloat32Array,
		narrow: PackedFloat32Array, w: int, h: int, origin: Vector2i, seed: int, area: Rect2i, calm_noise: FastNoiseLite) -> void:
	var adds: Array[Vector3] = []
	var bites: Array[Vector3] = []
	for y in range(maxi(area.position.y, 4), mini(area.end.y, h - 4)):
		for x in range(maxi(area.position.x, 4), mini(area.end.x, w - 4)):
			var i := y * w + x
			if not solid[i] or (solid[i - 1] and solid[i + 1] and solid[i - w] and solid[i + w]):
				continue
			var wx := x + origin.x
			var wy := y + origin.y
			var calm := clampf(0.55 + 2.2 * calm_noise.get_noise_2d(wx, wy), 0.15, 1.0)
			if _random(wx, wy, 1, seed) > 0.15 * calm:
				continue
			var into := Vector2(shape_field[i + 3] - shape_field[i - 3], shape_field[i + 3 * w] - shape_field[i - 3 * w]).normalized()
			var up := into.y > absf(into.x) * 0.8
			var size := _random(wx, wy, 2, seed)
			var big := _random(wx, wy, 3, seed) < 0.3 and narrow[i] > 6.0
			var r := lerpf(5.0, 9.0, size) if big else lerpf(2.5, 4.5, size)
			var out := lerpf(1.0, 2.4, _random(wx, wy, 4, seed))
			if not up:
				r = lerpf(6.0, 10.0, size) if big else lerpf(2.5, 5.5, size)
				out = lerpf(1.5, 5.0, _random(wx, wy, 4, seed))
			var centre := Vector2(x, y) + into * (r - out)
			var bite := Vector2(x, y) - into * (r - out)
			if not up and thin[i] > 9.0 and _random(wx, wy, 5, seed) < 0.22:
				bites.append(Vector3(bite.x, bite.y, r))
			elif narrow[i] > 0.0:
				adds.append(Vector3(centre.x, centre.y, r))
	for list: Array[Vector3] in [adds, bites]:
		for c in list:
			for y in range(maxi(ceili(c.y - c.z), 0), mini(floori(c.y + c.z), h - 1) + 1):
				var half := sqrt(maxf(c.z * c.z - (y - c.y) * (y - c.y), 0.0))
				for x in range(maxi(ceili(c.x - half), 0), mini(floori(c.x + half), w - 1) + 1):
					solid[y * w + x] = int(list == adds)


## Removes one-cell spurs and fills one-cell pits.
static func _despeckle(solid: PackedByteArray, amount: PackedFloat32Array, w: int, h: int) -> void:
	var before := solid.duplicate()
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var i := y * w + x
			if amount[i] <= 0.0:
				continue
			var n := before[i - 1] + before[i + 1] + before[i - w] + before[i + w]
			if before[i] and n <= 1:
				solid[i] = 0
			elif not before[i] and n >= 3:
				solid[i] = 1


## Fills gaps up to 3 cells wide between two walls: too narrow for anything but a trapped word.
static func _close_cracks(solid: PackedByteArray, amount: PackedFloat32Array, w: int, h: int) -> void:
	for y in h:
		var wall := -9  # the last solid column
		for x in w:
			if not solid[y * w + x]:
				continue
			if x - wall > 1 and x - wall <= 4:
				for gap in range(wall + 1, x):
					if amount[y * w + gap] > 0.0:
						solid[y * w + gap] = 1
			wall = x


## Along every floor that could be walked in the drawn mask: fills notches until no step is over STEP and
## no short slope is steeper than the player climbs, then clears the headroom the sketch had.
static func _smooth_floors(solid: PackedByteArray, drawn: PackedByteArray, amount: PackedFloat32Array, w: int, h: int) -> void:
	for line in floor_lines(drawn, w, h):
		var n := line.size()
		if n < PLAYER.x:
			continue
		var ys := PackedInt32Array()
		ys.resize(n)
		for k in n:
			ys[k] = _floor_near(solid, w, h, int(line[k].x), int(line[k].y))
		var was := ys.duplicate()
		for sweep: int in [1, -1]:
			for at in n:
				var k := at if sweep > 0 else n - 1 - at
				for reach in range(1, 9):
					var from := k - sweep * reach
					if from < 0 or from >= n:
						break
					var allowed := STEP if reach == 1 else 2 + maxi(reach, int(line[k].y - line[from].y))
					ys[k] = mini(ys[k], ys[from] + allowed)
		for k in n:
			var x := int(line[k].x)
			for y in range(ys[k], was[k]):
				if amount[y * w + x] > 0.0:
					solid[y * w + x] = 1
			var drawn_top := int(line[k].y) - 1
			var room := 0
			while room < HEADROOM and drawn_top - room >= 0 and not drawn[(drawn_top - room) * w + x]:
				room += 1
			for y in range(maxi(ys[k] - room, 0), ys[k]):
				if amount[y * w + x] > 0.0:
					solid[y * w + x] = 0


## The floor cell of column `x` nearest below `y` - 14, for a floor drawn at `y`.
static func _floor_near(solid: PackedByteArray, w: int, h: int, x: int, y: int) -> int:
	for at in range(maxi(y - 14, 1), mini(y + 20, h)):
		if solid[at * w + x] and not solid[(at - 1) * w + x]:
			return at
	return y


## Drops loose rock and fills small holes that the drawn mask doesn't have.
static func _drop_loose(solid: PackedByteArray, drawn: PackedByteArray, amount: PackedFloat32Array, w: int, h: int) -> void:
	var now := pieces(solid, w, h)
	var then := pieces(drawn, w, h)
	var meant := PackedByteArray()
	meant.resize(now.size.size())
	for i in w * h:
		var a: int = now.label[i]
		var b: int = then.label[i]
		if amount[i] <= 0.0 or (solid[i] == drawn[i] and then.loose[b] and (solid[i] or then.size[b] < LOOSE)):
			meant[a] = 1
	for i in w * h:
		var a: int = now.label[i]
		if not meant[a] and now.loose[a] and (solid[i] or now.size[a] < LOOSE):
			solid[i] = 1 - solid[i]


static func _paint(sketch: Image, palette: Dictionary, kinds: PackedByteArray, solid: PackedByteArray,
		w: int, h: int, origin: Vector2i) -> Image:
	var color_of := {}
	for color: Color in palette:
		color_of[palette[color]] = color.to_abgr32()
	var bedrock: int = color_of.get(&"bedrock", Color.BLACK.to_abgr32())
	var loam: int = color_of.get(&"bedrock_loam", bedrock)
	var gravel: int = color_of.get(&"bedrock_gravel", bedrock)
	var smooth := LevelSession.SMOOTH.to_abgr32()
	var drawn := sketch.get_data().to_int32_array()
	var rock := _nearest_rock(drawn, kinds, w, h)
	var depth := field(solid, w, h)
	var vein := _noise(0, 51, 110, 3)
	var vein_x := _noise(0, 31, 80, 3)
	var vein_y := _noise(0, 41, 80, 3)
	var patch := _noise(0, 61, 60)
	for n: FastNoiseLite in [vein, vein_x, vein_y, patch]:
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH  # rounder than value noise
	var out := PackedInt32Array()
	out.resize(w * h)
	for y in h:
		for x in w:
			var i := y * w + x
			if not solid[i]:
				continue
			var p := drawn[i] if kinds[i] == BUILT else rock[i]
			if p & 0xffffffff == smooth:
				p = bedrock
			if p & 0xffffffff == bedrock:
				var wx := x + origin.x
				var wy := y + origin.y
				var v := vein.get_noise_2d(wx * 0.8 + 34.0 * vein_x.get_noise_2d(wx, wy), wy + 34.0 * vein_y.get_noise_2d(wx, wy))
				if v > 0.06 and v < 0.34:
					p = loam
				if depth[i] < 14.0 and patch.get_noise_2d(wx, wy) + 0.5 * (_random(wx, wy, 7, 0) - 0.5) > 0.1 + depth[i] * 0.03 \
						and _air_below(solid, w, h, x, y):
					p = gravel
			out[i] = p
	_refill(out, drawn, kinds, solid, w, h, color_of.get(&"sand", 0))
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, out.to_byte_array())


static func _air_below(solid: PackedByteArray, w: int, h: int, x: int, y: int) -> bool:
	for d: int in [4, 8, 12, 16]:
		if y + d < h and not solid[(y + d) * w + x]:
			return true
	return false


## Per cell, the drawn pixel of the nearest rock, for cells the roughening made solid.
static func _nearest_rock(drawn: PackedInt32Array, kinds: PackedByteArray, w: int, h: int) -> PackedInt32Array:
	var out := drawn.duplicate()
	var d := PackedInt32Array()
	d.resize(w * h)
	for i in w * h:
		d[i] = 0 if kinds[i] == ROCK else 1 << 20
	for sweep: int in [1, -1]:
		for at in w * h:
			var i := at if sweep > 0 else w * h - 1 - at
			var x := i % w
			if (x > 0 if sweep > 0 else x < w - 1) and d[i - sweep] + 1 < d[i]:
				d[i] = d[i - sweep] + 1
				out[i] = out[i - sweep]
			var above := i - sweep * w
			if above >= 0 and above < w * h and d[above] + 1 < d[i]:
				d[i] = d[above] + 1
				out[i] = out[above]
	return out


## Pours each drawn pool of liquid or sand back into the rough hollow: sideways and down from where it
## was drawn, never above its drawn top line and at most FLOW cells away from it.
static func _refill(out: PackedInt32Array, drawn: PackedInt32Array, kinds: PackedByteArray, solid: PackedByteArray,
		w: int, h: int, sand: int) -> void:
	var pools := PackedByteArray()
	pools.resize(w * h)
	var any := false
	for i in w * h:
		if kinds[i] == FILL:
			pools[i] = 1
			any = true
	if not any:
		return
	var away := field(pools, w, h)
	var parts := pieces(pools, w, h)
	var top := PackedInt32Array()  # per pool
	top.resize(parts.size.size())
	top.fill(h)
	var todo := PackedInt32Array()
	var pool := PackedInt32Array()
	pool.resize(w * h)
	pool.fill(-1)
	for i in w * h:
		if pools[i]:
			var id: int = parts.label[i]
			top[id] = mini(top[id], i / w)
			if not solid[i]:
				out[i] = drawn[i]
				pool[i] = id
				todo.append(i)
	var at := 0
	while at < todo.size():
		var i := todo[at]
		at += 1
		var x := i % w
		for n: int in [i - 1 if x > 0 else -1, i + 1 if x < w - 1 else -1, i + w if i + w < w * h else -1, i - w]:
			if n < 0 or solid[n] or out[n] != 0 or away[n] < -FLOW or n / w < top[pool[i]]:
				continue
			if n == i - w and out[i] & 0xffffffff == sand:
				continue  # sand's drawn top may slope; only liquid levels out
			out[n] = out[i]
			pool[n] = pool[i]
			todo.append(n)
