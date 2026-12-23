class_name WordSystem
extends Node2D
## Owns the words of the world: spawning, neighbour links, springy welds, snapping and glow.
## Links, not positions, are the truth for parsing, so a wobbling sentence reads the same.

signal rules_changed(table: RuleTable)

## Along the reading axis.
const SNAP_GAP := 2.0
## Across the reading axis.
const SNAP_SKEW := 3.0
const WELD_HZ := 15.0
const WELD_DAMPING := 0.7
const BUCKET := 32.0
## Farthest a partner's centre can be: a step plus both tolerances, rounded up.
const REACH := 24.0
const STEPS: Array[Vector2] = [Vector2(16, 0), Vector2(0, 8)]  # by direction: RIGHT, DOWN
const GRID: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

var rules := RuleTable.build([])
## Set before adding to the tree.
var world: PixelWorld

var _tiles: Array[Node2D] = []
var _slots: Array[WordSlot] = []
var _changed := false
## Tiles that snapped or were moved this pass: their sweep is spent, so they sweep from where they are now.
var _caught := {}


func _ready() -> void:
	world.bodies_stepped.connect(_snap_pass)


func add_word(text: StringName, top_left: Vector2, home_room: StringName) -> Word:
	var w := Word.new()
	w.text = text
	w.home_room = home_room
	w.home_pos = Vector2i(top_left)
	w.position = top_left + Vector2(Word.SIZE) / 2
	add_child(w)
	_tiles.append(w)
	return w


func add_fixed(text: StringName, top_left: Vector2) -> FixedWord:
	var f := FixedWord.new()
	f.text = text
	f.position = top_left + Vector2(Word.SIZE) / 2
	world.fill_rect(Rect2i(Vector2i(top_left), Word.SIZE), &"bedrock")
	add_child(f)
	_tiles.append(f)
	return f


func add_slot(top_left: Vector2) -> WordSlot:
	var s := WordSlot.new()
	s.position = top_left + Vector2(Word.SIZE) / 2
	add_child(s)
	_slots.append(s)
	return s


func tiles() -> Array[Node2D]:
	return _tiles


## Tile -> grid coordinate (start (0, 0), right +x, down +y), following links.
func group_of(tile: Node2D) -> Dictionary:
	var out := {tile: Vector2i.ZERO}
	var todo: Array[Node2D] = [tile]
	while not todo.is_empty():
		var t: Node2D = todo.pop_back()
		for d in 4:
			var n: Node2D = t.links[d]
			if n and not out.has(n):
				out[n] = out[t] + GRID[d]
				todo.append(n)
	return out


func is_fixed_group(group: Dictionary) -> bool:
	for t: Node2D in group:
		if t is FixedWord or t.slot:
			return true
	return false


func reparse() -> void:
	var index := {}
	for i in _tiles.size():
		index[_tiles[i]] = i
	var texts: Array[StringName] = []
	var right := PackedInt32Array()
	var down := PackedInt32Array()
	for t in _tiles:
		texts.append(t.text)
		right.append(index.get(t.links[Word.RIGHT], -1))
		down.append(index.get(t.links[Word.DOWN], -1))
	var old := rules.describe()
	rules = RuleTable.build(RuleParser.parse(texts, right, down))
	var lit := rules.glowing_tiles()
	for i in _tiles.size():
		_tiles[i].glowing = i in lit
	var now := rules.describe()
	if now == old:
		return
	if OS.is_debug_build():
		_print_diff(old, now)
	rules_changed.emit(rules)


static func _print_diff(old: PackedStringArray, now: PackedStringArray) -> void:
	var count := {}  # describe() keeps duplicates: diff as multisets
	for s in now:
		count[s] = count.get(s, 0) + 1
	for s in old:
		count[s] = count.get(s, 0) - 1
	for s: String in count:
		for i in absi(count[s]):
			print("rules: %s%s" % ["+" if count[s] > 0 else "-", s])


# --- snapping --------------------------------------------------------------------------------

func _snap_pass() -> void:
	_changed = false
	_caught.clear()
	var buckets := {}
	var live: Array[Node2D] = []
	for t in _tiles:
		if t is FixedWord or (not t.carried and t.is_inside_tree()):
			live.append(t)
			_bucket(buckets, _pos(t)).append(t)
	for s in _slots:
		if not s.occupant:
			_bucket(buckets, s.global_position).append(s)
	for t in live:
		# swept box: a fast word finds partners anywhere along this tick's path
		var box := Rect2(_prev(t), Vector2.ZERO).expand(_pos(t)).grow(REACH)
		for x in range(floori(box.position.x / BUCKET), floori(box.end.x / BUCKET) + 1):
			for y in range(floori(box.position.y / BUCKET), floori(box.end.y / BUCKET) + 1):
				for o: Node2D in buckets.get(Vector2i(x, y), []):
					if o is WordSlot:
						_try_slot(t, o)
					elif o != t:
						for d in [Word.RIGHT, Word.DOWN]:
							_try_link(t, o, d)
							_try_link(o, t, d)
	if _changed:
		reparse()


func _bucket(buckets: Dictionary, p: Vector2) -> Array:
	var key := Vector2i((p / BUCKET).floor())
	if not buckets.has(key):
		buckets[key] = []
	return buckets[key]


func _pos(t: Node2D) -> Vector2:
	return t.get_body_position() if t is Word else t.global_position


func _prev(t: Node2D) -> Vector2:
	if t is FixedWord or _caught.has(t):
		return _pos(t)
	return t.get_previous_position()


## Offset error (actual - wanted) of b against a at the closest point of their relative path
## this tick; for still tiles it is just the current error.
func _swept_error(a: Node2D, b: Node2D, step: Vector2) -> Vector2:
	var now := _pos(b) - _pos(a) - step
	return Geometry2D.get_closest_point_to_segment(Vector2.ZERO, _prev(b) - _prev(a) - step, now)


func _close(error: Vector2, d: int) -> bool:
	var along := error.x if d == Word.RIGHT else error.y
	var across := error.y if d == Word.RIGHT else error.x
	return absf(along) <= SNAP_GAP and absf(across) <= SNAP_SKEW


## a -> b in direction d (RIGHT or DOWN).
func _try_link(a: Node2D, b: Node2D, d: int) -> void:
	var back := (d + 2) % 4
	if a.links[d] or b.links[back]:
		return
	var step := STEPS[d]
	var error := _swept_error(a, b, step)
	if not _close(error, d) or not Grammar.can_neighbour(a.text, b.text):
		return
	var group := group_of(a)
	if group.has(b) and group[b] - group[a] != GRID[d]:
		return
	var now := _pos(b) - _pos(a) - step
	# a snap from the swept point only stands if the tile can actually be moved there
	if not _close(now, d) and (group.has(b) or not _catch_up(a, b, error - now)):
		return
	a.links[d] = b
	b.links[back] = a
	if a is Word and b is Word:
		var weld := _weld(a, b, step, Vector2.ZERO)
		a.welds[b] = weld
		b.welds[a] = weld
	elif a is Word:
		a.welds[b] = _weld(a, null, Vector2.ZERO, b.global_position - step)
	elif b is Word:
		b.welds[a] = _weld(b, null, Vector2.ZERO, a.global_position + step)
	for t: Node2D in group_of(a):
		_caught[t] = true
	for t: Node2D in [a, b]:
		if t is Word:
			t.thrown = false
	_changed = true


## The snap came from the swept point: move the faster tile's group there (b's frame shift;
## a moves the other way) and give it the partner's velocity. False when that group is fixed.
func _catch_up(a: Node2D, b: Node2D, shift_b: Vector2) -> bool:
	if _speed(a) > _speed(b):
		return _shift_group(a, -shift_b, _velocity(b))
	return _shift_group(b, shift_b, _velocity(a))


func _speed(t: Node2D) -> float:
	return (_pos(t) - _prev(t)).length()


func _velocity(t: Node2D) -> Vector2:
	return t.linear_velocity if t is Word and not t.slot else Vector2.ZERO


func _shift_group(t: Node2D, shift: Vector2, velocity: Vector2) -> bool:
	var group := group_of(t)
	if is_fixed_group(group):
		return false
	for w: Word in group:
		w.teleport(w.get_body_position() + shift)
		w.linear_velocity = velocity
		_caught[w] = true
	return true


func _try_slot(w: Node2D, s: WordSlot) -> void:
	if not w is Word or w.slot or s.occupant:
		return
	var now := _pos(w) - s.global_position
	var error := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, _prev(w) - s.global_position, now)
	if not _close(error, Word.RIGHT):
		return
	if not _close(now, Word.RIGHT) and not _shift_group(w, error - now, Vector2.ZERO):
		return
	s.occupant = w
	w.slot = s
	s.weld = _weld(w, null, Vector2.ZERO, s.global_position)
	_caught[w] = true
	w.thrown = false
	_changed = true


## Empty `b` welds `a` to the world with its centre at `at`.
func _weld(a: Word, b: Word, rest: Vector2, at: Vector2) -> PixelWeldJoint:
	var joint := PixelWeldJoint.new()
	joint.rest_offset = rest  # read only when the joint is created
	joint.linear_hertz = WELD_HZ
	joint.linear_damping_ratio = WELD_DAMPING
	add_child(joint)
	joint.global_position = at
	joint.body_a = joint.get_path_to(a)
	if b:
		joint.body_b = joint.get_path_to(b)
	return joint
