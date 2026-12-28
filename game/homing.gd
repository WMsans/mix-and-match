class_name Homing
extends Node
## Lost words go home: a loose word that sits in lava, deep liquid or buried, or leaves the world,
## fades out, reappears at its home and fades in. Words at home, in a slot or anchored are never lost.

const HomingVfxScript := preload("res://game/homing_vfx.gd")
const SHIMMER_LOW_HZ := 3.0
const SHIMMER_HIGH_HZ := 10.0
const SHIMMER_COLOR := Color(1.0, 0.88, 0.45)

@export var lost_after := 2.0
## Liquid cells above a word that drown it.
@export var drown_depth := 32
@export var fade_time := 0.2
## A word this close to its home centre is at home.
const HOME_RADIUS := 2.0
@export var home_radius := HOME_RADIUS
## A different word this close to the home centre is in the way.
@export var occupied_radius := 4.0

## Set before adding.
@export var world: PixelWorld
@export var words: WordSystem
## Words whose centre is outside this are lost at once; zero = no limit.
var world_rect := Rect2i()
## Only words with their centre in this are checked; zero = every word.
var room_rect := Rect2i()

var _fades := {}  # Word -> seconds since send_home
var _lost := {}  # Word -> seconds it has been drowned or buried
var _shimmer := {}  # Word -> shimmer phase
var _vfx
var _class := {}  # material name -> PixelMaterial.CLASS_*
var _held := {}  # liquid material name -> true while a rule holds it SOLID


func _ready() -> void:
	_vfx = HomingVfxScript.new()
	add_child(_vfx)
	for m: PixelMaterial in world.material_set.materials:
		_class[m.get_material_name()] = m.material_class
	words.rules_changed.connect(_on_rules)
	_on_rules(words.rules)


func _on_rules(table: RuleTable) -> void:
	_held.clear()
	var materials := MatterRules.build(table).materials
	for name: StringName in materials:
		if materials[name].get("solid", false):
			_held[name] = true


static func home_centre(word: Word) -> Vector2:
	return Vector2(word.home_pos) + Vector2(Word.SIZE) / 2


## Zero to one as a word sits lost, reaching one when it homes.
func drown_progress(word: Word) -> float:
	return clampf(float(_lost.get(word, 0.0)) / lost_after, 0.0, 1.0)


func active_trails() -> int:
	return _vfx.trail_count() if _vfx else 0


func active_flashes() -> int:
	return _vfx.flash_count() if _vfx else 0


## True from `send_home` until the word is placed at home and unpaused.
func is_homing(word: Word) -> bool:
	return _fades.get(word, 2.0 * fade_time) < fade_time


func is_safe(word: Word) -> bool:
	return (word.carried or word.slot != null or words.is_fixed_group(words.group_of(word))
		or is_at_home(word))


func is_at_home(word: Word) -> bool:
	return word.global_position.distance_to(home_centre(word)) <= home_radius


## The word must be in the tree.
func send_home(word: Word) -> void:
	if is_homing(word):
		return
	words.unlink_all(word)
	word.paused = true
	_fades[word] = 0.0
	_lost.erase(word)
	_stop_shimmer(word)
	if _vfx:
		_vfx.add_trail(word, word.global_position, home_centre(word), fade_time)


func _physics_process(delta: float) -> void:
	_step_fades(delta)
	for tile in words.tiles():
		if not is_instance_valid(tile) or not tile is Word:
			continue
		var w: Word = tile
		w.home_glyph.visible = not w.is_inside_tree() or w.global_position.distance_to(home_centre(w)) > home_radius
		if w.carried or not w.is_inside_tree() or is_homing(w) or is_safe(w):
			_lost.erase(w)
		elif world_rect.size != Vector2i.ZERO and not world_rect.has_point(Vector2i(w.global_position.floor())):
			send_home(w)  # outside every room, so before the room filter
		elif not _in_room(w):
			_lost.erase(w)
		elif _is_lost(w, delta):
			send_home(w)
		elif _lost.has(w):
			_pulse_shimmer(w, delta)
		if not _lost.has(w):
			_stop_shimmer(w)
	_prune_shimmer()


func _pulse_shimmer(w: Word, delta: float) -> void:
	var progress := drown_progress(w)
	var freq := lerpf(SHIMMER_LOW_HZ, SHIMMER_HIGH_HZ, progress)
	var phase: float = float(_shimmer.get(w, 0.0)) + TAU * freq * delta
	_shimmer[w] = phase
	var amount := 0.65 + 0.35 * sin(phase)
	var tint := Color.WHITE.lerp(SHIMMER_COLOR, amount)
	tint.a = w.modulate.a
	w.modulate = tint


func _stop_shimmer(w: Word) -> void:
	if _shimmer.erase(w):
		w.modulate = Color.WHITE


func _prune_shimmer() -> void:
	for k in _shimmer.keys():
		if not is_instance_valid(k):
			_shimmer.erase(k)
		elif not _lost.has(k):
			_stop_shimmer(k)


func _in_room(w: Word) -> bool:
	return room_rect.size == Vector2i.ZERO or room_rect.has_point(Vector2i(w.global_position.floor()))


func _step_fades(delta: float) -> void:
	for k in _fades.keys():  # untyped: a freed key would error on a typed loop variable
		if not is_instance_valid(k):
			if _vfx:
				_vfx.cancel_trail(k)
			_fades.erase(k)
			continue
		var w: Word = k
		if w.carried or not w.is_inside_tree():  # grabbed mid-fade: leave it alone
			w.modulate = Color.WHITE
			w.paused = false
			if _vfx:
				_vfx.cancel_trail(w)
			_fades.erase(w)
			continue
		var before: float = _fades[w]
		var t := before + delta
		_fades[w] = t
		if before < fade_time and t >= fade_time:
			place(w)
		w.modulate.a = (1.0 - t / fade_time) if t < fade_time else minf((t - fade_time) / fade_time, 1.0)
		if t >= 2.0 * fade_time:
			w.modulate = Color.WHITE
			_fades.erase(w)


## Puts the word at home at once: whoever stands there is moved aside, powder and liquid are cleared.
func place(w: Word) -> void:
	var centre := home_centre(w)
	for tile in words.tiles():
		if is_instance_valid(tile) and tile is Word and tile != w and not tile.carried and tile.is_inside_tree() \
				and tile.global_position.distance_to(centre) <= occupied_radius:
			words.unlink_all(tile)
			tile.teleport(_aside(tile, centre))
			tile.linear_velocity = Vector2.ZERO
	world.displace_cells([centre], [Vector2(Word.SIZE)], PixelWorld.RAY_POWDER | PixelWorld.RAY_LIQUID,
			[Vector2(1.0, -2.0)], [Word.SIZE.x * Word.SIZE.y], true, -1.0)
	words.unlink_all(w)  # the snap pass may have re-linked it during the fade
	w.teleport(centre)
	w.linear_velocity = Vector2.ZERO
	w.paused = false
	if _vfx:
		_vfx.add_flash(centre)


## The nearest free spot at least 16 cells from `centre`, trying a word-and-a-gap to either side, then up.
## ponytail: free_spot ignores bodies, so a crowded home can still put two words together.
func _aside(tile: Word, centre: Vector2) -> Vector2:
	var best := tile.global_position
	for d in [Vector2(32, 0), Vector2(-32, 0), Vector2(0, -32)]:
		best = words.free_spot([Vector2.ZERO], tile.global_position + d)
		if best.distance_to(centre) >= 16.0:
			break
	return best


func _is_lost(w: Word, delta: float) -> bool:
	var at := Vector2i(w.global_position.floor())
	var box := Rect2i(at - Word.SIZE / 2, Word.SIZE)
	var ring := box.grow(1)
	var buried := true
	for y in range(ring.position.y, ring.end.y):
		for x in range(ring.position.x, ring.end.x):
			var cell := Vector2i(x, y)
			if box.has_point(cell):
				continue
			var m := world.get_material_at(cell)
			if m == &"lava":
				return true
			buried = buried and _blocks(m)
	var drowned := true
	for y in range(box.position.y - drown_depth, box.position.y):
		if _class.get(world.get_material_at(Vector2i(at.x, y))) != PixelMaterial.CLASS_LIQUID:
			drowned = false
			break
	if not (drowned or buried):
		_lost.erase(w)
		return false
	_lost[w] = _lost.get(w, 0.0) + delta
	return _lost[w] >= lost_after


func _blocks(material: StringName) -> bool:
	var c: int = _class.get(material, -1)
	return c == PixelMaterial.CLASS_SOLID or c == PixelMaterial.CLASS_POWDER or (c == PixelMaterial.CLASS_LIQUID and _held.has(material))
