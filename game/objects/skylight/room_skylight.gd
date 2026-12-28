@tool
class_name RoomSkylight
extends RoomLight
## A Celeste-style skylight beam (Celeste's `LightBeam`): a pale cyan strip built from a full-width
## base strip plus overlapping animated 4-cell strips, drawn with an 80x1 alpha gradient that fades
## along the beam, with slow cream glow particles drifting from its source. The node position is
## the beam's source; the beam extends along `beam_rotation` (0 = straight down).

## Width in cells; 0 = the whole room across the beam.
@export var beam_width: float = 0.0:
	set(value):
		beam_width = maxf(value, 0.0)
		queue_redraw()
## Length in cells; 0 = across the whole room along the beam (fading over 1.8x the reach,
## as Celeste's LightBeam does when its length is longer than its room).
@export var beam_length: float = 0.0:
	set(value):
		beam_length = maxf(value, 0.0)
		queue_redraw()
## Degrees, as in Celeste's LightBeam (`rotation`): 0 points down, 180 points up.
@export var beam_rotation: float = 0.0:
	set(value):
		beam_rotation = value
		queue_redraw()
## Multiplier on the beam's alpha (1 = Celeste's brightness).
@export var strength: float = 1.0:
	set(value):
		strength = clampf(value, 0.0, 2.0)
		queue_redraw()

## Celeste's `util/lightbeam` texture is 80x1 white pixels with this alpha ramp.
const GRADIENT := [
	255, 251, 247, 242, 237, 231, 225, 218, 212, 205, 197, 190, 182, 173, 165, 157, 148, 140,
	131, 126, 123, 121, 119, 116, 113, 110, 108, 105, 103, 100, 97, 95, 93, 90, 88, 85, 83, 81,
	77, 76, 73, 70, 69, 66, 64, 61, 59, 57, 54, 52, 50, 48, 45, 44, 42, 40, 37, 36, 34, 32, 29,
	28, 26, 24, 23, 21, 19, 17, 16, 14, 12, 11, 10, 9, 7, 6, 5, 3, 2, 1,
]
## LightBeam.P_Glow in Celeste: `#fcf8de` at 0.4 alpha, a 4x2 rect, fading in then out.
const GLOW_COLOR := Color(0.988, 0.973, 0.871)
const GLOW_ALPHA := 0.4
const GLOW_INTERVAL := 0.8
## a-01x's beam starts 0.57 room-heights above the room and is 1.833x as long as the room is tall.
const BEAM_LEAD := 0.57
const BEAM_LENGTH_SCALE := 1.833
## a-01x's beam is half the 320-wide screen (160), so a room-wide auto beam is half the room across.
const AUTO_WIDTH := 0.5
## Soft bloom around each strip, standing in for Celeste's bloom pass.
const BLOOM_ALPHA := 0.3
const BLOOM_PAD := 10.0
const BLOOM_WEIGHTS := [0.03, 0.10, 0.25, 0.50, 0.78, 1.0, 0.78, 0.50, 0.25, 0.10, 0.03]

static var _gradient_texture: ImageTexture
static var _bloom_texture: ImageTexture

var _timer := 0.0
var _glow_clock := 0.0
var _particles: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	set_notify_transform(true)
	_rng.seed = int(position.x) * 73856093 ^ int(position.y) * 19349663 ^ 0x5eed
	_glow_clock = _rng.randf_range(0.0, GLOW_INTERVAL)
	set_process(not Engine.is_editor_hint())


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		_particles.clear()
		queue_redraw()


func _fit() -> void:
	queue_redraw()


func _process(delta: float) -> void:
	_timer += delta
	_glow_clock += delta
	while _glow_clock >= GLOW_INTERVAL:
		_glow_clock -= GLOW_INTERVAL
		_emit_glow()
	_update_particles(delta)
	queue_redraw()


func _room_size() -> Vector2i:
	var room := get_parent() as Room
	if room != null and room.screens.size.x > 0 and room.screens.size.y > 0:
		return room.screens.size * Vector2i(480, 270)
	return Vector2i(480, 270)


## The beam's width: `beam_width` when set, else the whole room across the beam.
func beam_width_for(size: Vector2i) -> float:
	if beam_width > 0.0:
		return beam_width
	var direction := Vector2.from_angle(deg_to_rad(beam_rotation) + PI * 0.5)
	var across := Vector2(-direction.y, direction.x)
	var span := 0.0
	if absf(across.x) > 0.999:
		span = float(size.x)
	elif absf(across.y) > 0.999:
		span = float(size.y)
	else:
		span = absf(across.x) * float(size.x) + absf(across.y) * float(size.y)
	return maxf(span * AUTO_WIDTH, 1.0)


## Where the beam's room projection starts and ends along its direction, in local cells from the node.
func _projection(size: Vector2i) -> Array:
	var direction := Vector2.from_angle(deg_to_rad(beam_rotation) + PI * 0.5)
	var first := INF
	var last := -INF
	for corner: Vector2 in [Vector2.ZERO, Vector2(size.x, 0), Vector2(0, size.y), Vector2(size),
			Vector2(size.x * 0.5, size.y * 0.5)]:
		var t := (corner - position).dot(direction)
		first = minf(first, t)
		last = maxf(last, t)
	return [first, last, direction]


## The length of the beam: `beam_length` when set, else 1.833x the room's span along its direction.
func beam_length_for(size: Vector2i) -> float:
	if beam_length > 0.0:
		return beam_length
	var span: float = float(_projection(size)[1]) - float(_projection(size)[0])
	return maxf(span, 1.0) * BEAM_LENGTH_SCALE


## Where the beam starts along its direction (negative = before the node): explicit beams start at the
## node; automatic ones start above the room like Golden Ridge a-01x, so the room shows the middle of
## the alpha ramp instead of its brightest end.
func beam_start_for(size: Vector2i) -> float:
	if beam_length > 0.0:
		return 0.0
	var projection := _projection(size)
	var first: float = projection[0]
	var last: float = projection[1]
	return first - maxf(last - first, 1.0) * BEAM_LEAD


func _emit_glow() -> void:
	var width := int(round(beam_width_for(_room_size())))
	if width <= 4:
		return
	var rotation := deg_to_rad(beam_rotation)
	var direction := Vector2.from_angle(rotation + PI * 0.5)
	var perpendicular := Vector2(-direction.y, direction.x)
	var lateral := _rng.randf_range(0.0, float(width - 4)) + 2.0 - float(width) * 0.5
	var at := position - direction * 4.0 + perpendicular * lateral
	var life := _rng.randf_range(1.4, 2.8)
	_particles.append({
		"pos": at,
		"vel": direction * _rng.randf_range(16.0, 20.0),
		"life": life,
		"max_life": life,
	})


func _update_particles(delta: float) -> void:
	for i in range(_particles.size() - 1, -1, -1):
		var p := _particles[i]
		p["pos"] = p["pos"] + p["vel"] * delta
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0:
			_particles.remove_at(i)


func _draw() -> void:
	var size := _room_size()
	var bounds := Rect2(-position, Vector2(size))
	var length := beam_length_for(size)
	var rotation := deg_to_rad(beam_rotation)
	var draw_rotation := rotation + PI * 0.5
	var width := beam_width_for(size)
	var texture := _gradient()
	var direction := Vector2.from_angle(rotation + PI * 0.5)
	var start := direction * beam_start_for(size)
	var strips := beam_strips(_timer, width, length)
	var across := Vector2.from_angle(rotation)
	# Bloom first: a wider, soft-edged copy of every strip, like Celeste's bloom pass.
	var bloom_texture := _bloom_gradient()
	for s in strips:
		var strip_width := float(s["width"])
		var alpha := float(s["alpha"]) * strength * color.a * BLOOM_ALPHA
		if strip_width < 0.5 or alpha <= 0.0:
			continue
		_draw_strip(start, direction, across, float(s["offset"]), -4.0, float(s["length"]) + 8.0,
				strip_width + BLOOM_PAD, bloom_texture, Color(color.r, color.g, color.b, alpha), bounds)
	for s in strips:
		var strip_width := float(s["width"])
		var alpha := float(s["alpha"]) * strength * color.a
		if strip_width < 0.5 or alpha <= 0.0:
			continue
		_draw_strip(start, direction, across, float(s["offset"]), 0.0, float(s["length"]),
				strip_width, texture, Color(color.r, color.g, color.b, alpha), bounds)
	_draw_particles(draw_rotation, Rect2(Vector2.ZERO, Vector2(size)))


## One beam strip clipped to the room, so beams of adjacent rooms never overlap.
func _draw_strip(start: Vector2, direction: Vector2, across: Vector2, lateral: float, along: float,
		strip_length: float, strip_width: float, texture: Texture2D, tint: Color, bounds: Rect2) -> void:
	var half := strip_width * 0.5
	var centre := start + across * lateral
	var points := PackedVector2Array([
		centre + direction * along - across * half,
		centre + direction * (along + strip_length) - across * half,
		centre + direction * (along + strip_length) + across * half,
		centre + direction * along + across * half,
	])
	var uvs := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	var clipped := _clip_polygon(points, uvs, bounds)
	var clipped_points: PackedVector2Array = clipped[0]
	if clipped_points.size() < 3:
		return
	var colors := PackedColorArray()
	colors.resize(clipped_points.size())
	colors.fill(tint)
	draw_polygon(clipped_points, colors, clipped[1], texture)


## Sutherland-Hodgman clip of a convex polygon (points and their UVs) to `rect`.
static func _clip_polygon(points: PackedVector2Array, uvs: PackedVector2Array, rect: Rect2) -> Array:
	var p := points
	var u := uvs
	for edge: Array in [[0, rect.position.x, true], [0, rect.end.x, false],
			[1, rect.position.y, true], [1, rect.end.y, false]]:
		var clipped := _clip_edge(p, u, int(edge[0]), float(edge[1]), bool(edge[2]))
		p = clipped[0]
		u = clipped[1]
		if p.is_empty():
			break
	return [p, u]


static func _clip_edge(points: PackedVector2Array, uvs: PackedVector2Array, axis: int, limit: float,
		keep_greater: bool) -> Array:
	var out_points := PackedVector2Array()
	var out_uvs := PackedVector2Array()
	var count := points.size()
	for i in count:
		var a := points[i]
		var b := points[(i + 1) % count]
		var ua := uvs[i]
		var ub := uvs[(i + 1) % count]
		var va := a.x if axis == 0 else a.y
		var vb := b.x if axis == 0 else b.y
		var in_a := va >= limit if keep_greater else va <= limit
		var in_b := vb >= limit if keep_greater else vb <= limit
		if in_a:
			_push(out_points, out_uvs, a, ua)
		if in_a != in_b:
			var t := (limit - va) / (vb - va)
			_push(out_points, out_uvs, a.lerp(b, t), ua.lerp(ub, t))
	return [out_points, out_uvs]


static func _push(points: PackedVector2Array, uvs: PackedVector2Array, at: Vector2, uv: Vector2) -> void:
	if points.is_empty() or points[points.size() - 1].distance_squared_to(at) > 0.0001:
		points.append(at)
		uvs.append(uv)


func _draw_particles(draw_rotation: float, room: Rect2) -> void:
	if _particles.is_empty():
		return
	for p in _particles:
		var t := 1.0 - float(p["life"]) / float(p["max_life"])
		var fade := 1.0
		if t < 0.25:
			fade = t / 0.25
		elif t > 0.75:
			fade = 1.0 - (t - 0.75) / 0.25
		var alpha := GLOW_ALPHA * fade * clampf(strength, 0.0, 1.0)
		if alpha <= 0.0 or not room.has_point(p["pos"]):
			continue
		var at: Vector2 = p["pos"] - position
		draw_set_transform(at.floor(), draw_rotation, Vector2.ONE)
		draw_rect(Rect2(-2.0, -1.0, 4.0, 2.0), Color(GLOW_COLOR.r, GLOW_COLOR.g, GLOW_COLOR.b, alpha))


## The draw calls of Celeste's LightBeam at `timer`: the full-width base strip, then one strip
## every 4 cells of width, each with its own width, sideways offset, length and alpha oscillation.
static func beam_strips(timer: float, p_width: float, p_length: float) -> Array:
	var strips := [{
		"offset": 0.0,
		"width": p_width,
		"length": p_length - 4.0 + sin(timer * 2.0) * 4.0,
		"alpha": 0.4,
	}]
	var i := 0
	while i < int(round(p_width)):
		var num := timer + float(i) * 0.6
		var w := 4.0 + sin(num * 0.5 + 1.2) * 4.0
		if w >= 1.0:
			var offset := sin((num + float(i * 32)) * 0.1 + sin(num * 0.05 + float(i) * 0.1) * 0.25) \
					* (p_width * 0.5 - w * 0.5)
			strips.append({
				"offset": offset,
				"width": w,
				"length": p_length + sin(num * 0.25) * 8.0,
				"alpha": 0.6 + sin(num + 0.8) * 0.3,
			})
		i += 4
	return strips


## 80x11 soft-edged beam gradient for the bloom halo: the same length ramp crossed with a
## rounded across-the-strip falloff.
static func beam_bloom_gradient() -> Image:
	var rows := BLOOM_WEIGHTS.size()
	var image := Image.create_empty(GRADIENT.size(), rows, false, Image.FORMAT_RGBA8)
	for x in GRADIENT.size():
		var length_alpha := float(GRADIENT[x]) / 255.0
		for y in rows:
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, length_alpha * float(BLOOM_WEIGHTS[y])))
	return image


## Celeste's `util/lightbeam`: 80x1 white pixels with the alpha ramp from `GRADIENT`.
static func beam_gradient() -> Image:
	var image := Image.create_empty(GRADIENT.size(), 1, false, Image.FORMAT_RGBA8)
	for x in GRADIENT.size():
		image.set_pixel(x, 0, Color(1.0, 1.0, 1.0, float(GRADIENT[x]) / 255.0))
	return image


static func _gradient() -> ImageTexture:
	if _gradient_texture == null:
		_gradient_texture = ImageTexture.create_from_image(beam_gradient())
	return _gradient_texture


static func _bloom_gradient() -> ImageTexture:
	if _bloom_texture == null:
		_bloom_texture = ImageTexture.create_from_image(beam_bloom_gradient())
	return _bloom_texture
