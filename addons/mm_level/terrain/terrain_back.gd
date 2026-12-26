class_name TerrainBack
extends RefCounted
## The dark cave wall drawn behind a room: cracked boulders, deeper hollows with hanging teeth and a few
## old timber frames. Everything follows world position, so neighbouring rooms join without a seam.
## Always darker than the darkest rock, so it never reads as ground.

const WALL := Color8(19, 23, 32)
const STONE := Color8(6, 7, 9)  # added to the brighter boulders
const HOLLOW := Color8(8, 9, 14)
const TIMBER := Color8(28, 25, 22)
const TOOTH := 24  # longest tooth, cells
const FRAME_GRID := Vector2i(300, 190)  # at most one timber frame in each


static func paint(size: Vector2i, origin: Vector2i) -> Image:
	var boulder := _noise(81, 16.0, FastNoiseLite.TYPE_CELLULAR)
	boulder.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	boulder.domain_warp_enabled = true
	boulder.domain_warp_amplitude = 9.0
	boulder.domain_warp_frequency = 0.03
	var crack: FastNoiseLite = boulder.duplicate()
	crack.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var patchy := _noise(83, 70.0, FastNoiseLite.TYPE_SIMPLEX_SMOOTH)
	var hollow := _noise(91, 190.0, FastNoiseLite.TYPE_SIMPLEX_SMOOTH)
	hollow.fractal_type = FastNoiseLite.FRACTAL_FBM
	hollow.fractal_octaves = 3
	var jag := _noise(95, 45.0, FastNoiseLite.TYPE_SIMPLEX_SMOOTH)

	# Which cells are hollow, with a margin: teeth may hang from above the room, rims reach 2 cells.
	var margin := Vector2i(2, TOOTH + 2)
	var w := size.x + 2 * margin.x
	var h := size.y + margin.y + 2
	var deep := PackedByteArray()
	deep.resize(w * h)
	for gx in w:
		var x := gx + origin.x - margin.x
		var tooth := absf(fposmod(x + 12.0 * jag.get_noise_2d(x, 0.0), 13.0) / 6.5 - 1.0) \
				* (8.0 + (TOOTH - 8.0) * clampf(2.0 * jag.get_noise_2d(x * 0.4, 500.0), 0.0, 1.0))
		var since := 0  # rows of hollow above; the first row counts as already deep
		for gy in h:
			var y := gy + origin.y - margin.y
			if hollow.get_noise_2d(x, y * 0.8) <= 0.05:
				since = 1
				continue
			if since > 0 and since <= tooth:
				since += 1
				continue
			since = 0
			deep[gy * w + gx] = 1

	var out := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for py in size.y:
		for px in size.x:
			var x := px + origin.x
			var y := py + origin.y
			var c := WALL + STONE * (roundf((boulder.get_noise_2d(x, y * 1.25) * 0.5 + 0.5) * 3.0) / 3.0)
			if crack.get_noise_2d(x, y * 1.25) < -0.9 and patchy.get_noise_2d(x, y) > -0.25:
				c *= 0.62
			var i := (py + margin.y) * w + px + margin.x
			if deep[i]:
				var rim := not (deep[i - 2] and deep[i + 2] and deep[i - 2 * w] and deep[mini(i + 2 * w, w * h - 1)])
				c = c * (0.42 if rim else 0.3) + HOLLOW * 0.35
			c.a = 1.0
			out.set_pixel(px, py, c)
	_timber(out, origin)
	return out


static func _noise(seed: int, cells: float, type: FastNoiseLite.NoiseType) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed
	n.frequency = 1.0 / cells
	n.noise_type = type
	n.fractal_type = FastNoiseLite.FRACTAL_NONE
	return n


static func _timber(out: Image, origin: Vector2i) -> void:
	var first := Vector2i((Vector2(origin - FRAME_GRID) / Vector2(FRAME_GRID)).floor())
	var last := Vector2i((Vector2(origin + out.get_size()) / Vector2(FRAME_GRID)).floor())
	for gy in range(first.y, last.y + 1):
		for gx in range(first.x, last.x + 1):
			var r := hash(Vector3i(gx, gy, 97))
			if r % 100 >= 45:
				continue
			var at := Vector2i(gx, gy) * FRAME_GRID + Vector2i((r >> 8) % 200, (r >> 16) % 90) - origin
			var a := 32 + (r >> 4) % 14
			var b := 66 + (r >> 12) % 30
			for l: Array in [[0, 0, 0, b], [a, 0, a, b], [-5, 4, a + 5, 4], [0, 8, a, b * 0.55], [a, b * 0.55, 0, b]]:
				MatterPaint.line(out, at + Vector2i(l[0], l[1]), at + Vector2i(l[2], l[3]), 4, TIMBER)
