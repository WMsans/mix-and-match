class_name HomingVfx
extends Node2D
## Purely visual overlay for homing: a fading trail from a lost word to its home, and an arrival flash.
## Homing owns one as a child and keeps all gameplay timing.

const FLASH_TIME := 0.25
const TRAIL_COLOR := Color(1.0, 0.9, 0.5)
const FLASH_COLOR := Color(1.0, 0.95, 0.7)

var _trails: Array[Dictionary] = []
var _flashes: Array[Dictionary] = []


func _ready() -> void:
	z_index = 100
	z_as_relative = false


func add_trail(w: Word, from: Vector2, to: Vector2, duration: float) -> void:
	cancel_trail(w)
	_trails.append({
		"word": w,
		"word_id": w.get_instance_id() if is_instance_valid(w) else 0,
		"from": from,
		"to": to,
		"t": 0.0,
		"duration": maxf(duration, 0.001),
	})
	queue_redraw()


func cancel_trail(w: Variant) -> void:
	if not is_instance_valid(w):
		for i in range(_trails.size() - 1, -1, -1):
			if not is_instance_valid(_trails[i].word):
				_trails.remove_at(i)
		queue_redraw()
		return
	var id: int = w.get_instance_id()
	for i in range(_trails.size() - 1, -1, -1):
		if _trails[i].word_id == id:
			_trails.remove_at(i)
	queue_redraw()


func add_flash(at: Vector2) -> void:
	_flashes.append({"at": at, "t": 0.0, "duration": FLASH_TIME})
	queue_redraw()


func trail_count() -> int:
	return _trails.size()


func flash_count() -> int:
	return _flashes.size()


func _physics_process(delta: float) -> void:
	for i in range(_trails.size() - 1, -1, -1):
		var tr: Dictionary = _trails[i]
		if not is_instance_valid(tr.word):
			_trails.remove_at(i)
			continue
		tr.t = float(tr.t) + delta
		if tr.t >= tr.duration:
			_trails.remove_at(i)
	for i in range(_flashes.size() - 1, -1, -1):
		var f: Dictionary = _flashes[i]
		f.t = float(f.t) + delta
		if f.t >= f.duration:
			_flashes.remove_at(i)
	if not _trails.is_empty() or not _flashes.is_empty():
		queue_redraw()


func _draw() -> void:
	for tr in _trails:
		var p := clampf(float(tr.t) / float(tr.duration), 0.0, 1.0)
		var from: Vector2 = tr.from
		var to: Vector2 = tr.to
		var head := from.lerp(to, p)
		var alpha := 1.0 - p
		var glow := TRAIL_COLOR
		glow.a = alpha * 0.35
		draw_line(from, head, glow, 6.0 * alpha + 2.0, true)
		var streak := TRAIL_COLOR.lightened(0.4)
		streak.a = alpha
		draw_line(from, head, streak, 2.0, true)
		var mote := Color.WHITE
		mote.a = alpha
		draw_circle(head, 3.0, mote)
	for f in _flashes:
		var p := clampf(float(f.t) / float(f.duration), 0.0, 1.0)
		var half := lerpf(4.0, 24.0, p)
		var color := FLASH_COLOR
		color.a = 1.0 - p
		var at: Vector2 = f.at
		draw_rect(Rect2(at - Vector2(half, half), Vector2(half, half) * 2.0), color, false, 2.0)
