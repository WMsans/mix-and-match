class_name WordSystem
extends Node2D
## Owns the words of the world: spawning, neighbour links, springy welds, snapping, carrying,
## knocking loose and glow.
## Links, not positions, are the truth for parsing, so a wobbling sentence reads the same.

signal rules_changed(table: RuleTable)
## A word struck terrain (not another body) at `speed`.
signal word_hit_terrain(word: Word, point: Vector2, speed: float)

## Along the reading axis.
@export var snap_gap := 2.0
## Across the reading axis.
@export var snap_skew := 3.0
@export var weld_hz := 15.0
@export var weld_damping := 0.7
const BUCKET := 32.0
## Farthest a partner's centre can be: a step plus both tolerances, rounded up.
const REACH := 24.0
const STEPS: Array[Vector2] = [Vector2(Word.SIZE.x, 0), Vector2(0, Word.SIZE.y)]  # by direction: RIGHT, DOWN
const GRID: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
## A thrown word hitting a word this hard knocks it loose (unless it snaps instead).
@export var knock_speed := 150.0
## A thrown word stops counting as thrown below this speed.
@export var thrown_speed := 20.0
## A thrown word flies like Celeste's Theo crystal, keeping Celeste's numbers scaled by 200/90 (matching
## Player.throw_speed = 460; run_speed was later retuned to 125): no gravity for throw_float, then air_drag
## on the speed across gravity (half while rising) and half gravity while slower than apex_speed along it.
@export var throw_float := 0.1
@export var air_drag := 780.0
@export var apex_speed := 67.0
## It hops off a floor hit faster than bounce_speed with floor_bounce of the speed; a wall returns wall_bounce.
@export var bounce_speed := 310.0
@export var floor_bounce := 0.6
@export var wall_bounce := 0.4
## A word let go of is in flight, and nothing to jump off, until it has rested this many ticks: at the top of a hop it is
## slower than thrown_speed for up to 3. It counts as at rest after flight_max seconds however it moves.
@export var rest_ticks := 5
@export var flight_max := 2.0
## A knocked word can't snap until its centre is farther than this from where it was knocked.
@export var knock_clear := 4.0
## Farthest a released piece is moved to find free space.
const FREE_SEARCH := 32
## Shifts free_spot probes at a time.
const PROBE_BLOCK := 128
const BLOCKING := PixelWorld.RAY_SOLID | PixelWorld.RAY_POWDER

var rules := RuleTable.build([])
## Set before adding to the tree.
@export var world: PixelWorld
## Set by the ObjectSystem that runs these words: it lists the bodies a word can lie on. Without one, only words count.
var objects: ObjectSystem

var _tiles: Array[Node2D] = []
var _slots: Array[WordSlot] = []
var _changed := false
## Tiles that snapped or were moved this pass: their sweep is spent, so they sweep from where they are now.
var _caught := {}
## [struck, by] pairs from this tick's hits, settled after the snap pass.
var _knocks: Array = []
## Offsets within FREE_SEARCH, nearest first.
static var _search: Array[Vector2] = []


func _ready() -> void:
	world.bodies_stepped.connect(_snap_pass)
	world.bodies_stepped.connect(_free_from_walls)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for t in _tiles:
			if not t.get_parent():
				t.free()  # carried: out of the tree, so nothing else frees it


## Takes over a word placed in the tree and returns its running form: a Word, or a FixedWord, whose cells
## become bedrock. A Word takes no matter settings (gravity, damping, collision) until MatterSystem.apply runs again.
func adopt_word(node: RoomWord, room: StringName) -> Node2D:
	var tile := node.start()
	if tile is Word:
		tile.home_room = room
		tile.hit.connect(_on_hit.bind(tile))
	else:
		world.fill_rect(Rect2i(Vector2i(node.global_position), Word.SIZE), &"bedrock")
	_tiles.append(tile)
	return tile


## Takes over a slot placed in the tree.
func adopt_slot(node: RoomSlot) -> WordSlot:
	_slots.append(node.socket)
	return node.socket


func slots() -> Array[WordSlot]:
	return _slots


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

## Links and parses now what the next tick's snap pass would: for words just put in place.
func snap_now() -> void:
	_snap_pass()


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
	for k: Array in _knocks:
		if not group_of(k[0]).has(k[1]):
			knock(k[0])
	_knocks.clear()
	for t in live:
		if t is Word and t.knocked_at != null and _pos(t).distance_to(t.knocked_at) > knock_clear:
			t.knocked_at = null
		if t is Word and t.thrown:
			if t.get_mass() > 0.0 and t.linear_velocity.length() < thrown_speed:
				t.thrown = false  # get_mass() is 0 until it joins, and so is the velocity
			else:
				_fly(t, get_physics_process_delta_time())
		if t is Word and t.flight > 0.0:
			t.flight = maxf(t.flight - get_physics_process_delta_time(), 0.0)
			t.rested = t.rested + 1 if group_of(t).keys().any(rests) else 0
			if t.rested >= rest_ticks:
				t.flight = 0.0
		if (t is Word and t.unhindered and t.flight == 0.0
				and not group_of(t).keys().any(func(o: Node2D) -> bool: return o is Word and o.unhindered and _over(o, o.thrower))):
			_collide_again(t)


## The tile is slow, lies on something (also one that moves, as a lift, but not only on words in flight) or is afloat.
func rests(t: Node2D) -> bool:
	if t is FixedWord or t.linear_velocity.length() < thrown_speed:
		return true
	if t.thrown and t.float_time > 0.0:  # just thrown: what it touches is the thrower's head
		return false
	if _pressed_down(t):
		var on := _bodies_under(t, _bodies())
		if on.is_empty() or not on.all(func(b: PixelRigidBody) -> bool: return b is Word and b.flight > 0.0):
			return true
	var under: Vector2 = _pos(t) + t.gravity_direction * (Word.SIZE.y / 2.0 + 1.0)
	return world.get_material_at(Vector2i(under.floor())) in [&"water", &"lava"]


## It touches something on its own gravity side.
func _pressed_down(w: Word) -> bool:
	var contacts: int = world.body_contacts([w])[0]
	for side: int in CharacterSystem.SIDE_DIRS:
		if contacts & side and Vector2(CharacterSystem.SIDE_DIRS[side]).dot(w.gravity_direction) > 0.5:
			return true
	return false


## Moves words on that hang beside a wall with nothing under their piece. The engine outlines the rock of each 64x64
## chunk by itself, so a straight wall has an edge at every chunk border, and Box2D sets a word down on it. The outline
## also stands out from rough rock by up to half a cell. A cell further on, the wall is at the word's side and pushes it
## out. A word that anything holds by less than half a cell falls past it the same way.
func _free_from_walls() -> void:
	var bodies: Array[PixelRigidBody] = []
	for t in _tiles:
		# one moved in this tick has the contacts of where it was
		if (t is FixedWord or t.carried or not t.is_inside_tree() or _caught.has(t) or t.is_sleeping()
				or t.linear_velocity.length() >= thrown_speed or not _pressed_down(t)):
			continue
		if bodies.is_empty():
			bodies = _bodies()
		var group := group_of(t)
		if not group.keys().any(_has_under.bind(group, bodies)):
			_shift_group(t, t.gravity_direction, Vector2.ZERO)


## A fixed word or one in a slot, or a tile with a cell, a grate or one of `bodies` not of its own `group` within 2 under
## it. What overlaps it by less than half a cell at the side doesn't count.
func _has_under(t: Node2D, group: Dictionary, bodies: Array[PixelRigidBody]) -> bool:
	if t is FixedWord or t.slot:
		return true
	var g: Vector2 = t.gravity_direction
	if world.probe_boxes([_pos(t) + g * 2.0], [Vector2(Word.SIZE) - g.orthogonal().abs()], BLOCKING)[0]:
		return true
	if _bodies_under(t, bodies).any(func(b: PixelRigidBody) -> bool: return not group.has(b)):
		return true
	for x: float in [-7.5, 0.0, 7.5]:  # the probe doesn't see one-way grates
		var from: Vector2 = _pos(t) + g.orthogonal() * x
		if world.raycast(from, from + g * (Word.SIZE.y / 2.0 + 2.0), BLOCKING):
			return true
	return false


func _bodies() -> Array[PixelRigidBody]:
	if objects:
		return objects.bodies()
	var out: Array[PixelRigidBody] = []
	out.assign(_tiles.filter(func(t: Node2D) -> bool: return t is Word and not t.carried and t.is_inside_tree()))
	return out


## Those of `bodies` within 2 under the word. A landing word is pressed cells deep into what it lands on for a tick, so
## how deep doesn't matter, only that their centre is further down.
func _bodies_under(w: Word, bodies: Array[PixelRigidBody]) -> Array[PixelRigidBody]:
	var at := _pos(w)
	var g := w.gravity_direction
	var size := Vector2(Word.SIZE) - g.orthogonal().abs()
	var box := Rect2(at + g * 2.0 - size / 2.0, size)
	var out: Array[PixelRigidBody] = []
	for b in bodies:
		var c := b.get_body_position()
		var b_size := Vector2(Word.SIZE if b is Word else b.body_size)
		if (c - at).dot(g) > 0.0 and box.intersects(Rect2(c - b_size / 2.0, b_size)):
			out.append(b)
	return out


## One tick of a thrown word's flight (see throw_float). A weightless one just coasts.
func _fly(w: Word, delta: float) -> void:
	var d := w.gravity_direction
	if d == Vector2.ZERO:
		return
	var v := w.linear_velocity
	var along := v.dot(d)
	var across := v - d * along
	w.linear_velocity = d * along + across.move_toward(Vector2.ZERO, air_drag * (0.5 if along < 0.0 else 1.0) * delta)
	w.float_time -= delta
	w.gravity_scale = 0.0 if w.float_time > 0.0 else 0.5 if absf(along) < apex_speed else 1.0


## How far a single word let go of at `at`, thrown at `v`, is from the middle of an open slot between two anchored words just ahead
## of it, if it is off the line to it by no more than a snap allows and nothing is in between; else zero. Such a slot is
## exactly a word wide: nothing thrown by hand meets that, and what does still catches on their corners.
func _into_slot(at: Vector2, v: Vector2) -> Vector2:
	var ahead := Vector2(signf(v.x), 0) if absf(v.x) > absf(v.y) else Vector2(0, signf(v.y))
	for s in _slots:
		var to := s.global_position - at
		var far := to.dot(ahead)
		if (s.occupant or far <= 0.0 or far > REACH or (to - ahead * far).length() > snap_skew
				or not _between_words(s, ahead.orthogonal())):
			continue
		# from the start box to the halfway one to the slot there is no gap: each is less than a word from the next
		var way := Rect2(at - Vector2(Word.SIZE) / 2.0, Word.SIZE).merge(Rect2(at + to - Vector2(Word.SIZE) / 2.0, Word.SIZE)).grow(-1.0)
		if (_free_of([Vector2.ZERO], at, [to - ahead * far / 2.0, to]).size() == 2
				and not _tiles.any(func(t: Node2D) -> bool: return (t is Word and not t.carried and t.is_inside_tree()
						and way.intersects(Rect2(_pos(t) - Vector2(Word.SIZE) / 2.0, Word.SIZE))))):
			return to
	return Vector2.ZERO


## Anchored words stand against both sides of the slot along `axis`.
func _between_words(s: WordSlot, axis: Vector2) -> bool:
	return [-1.0, 1.0].all(func(side: float) -> bool:
		var beside := s.global_position + axis * side * Vector2(Word.SIZE)
		return _tiles.any(func(t: Node2D) -> bool: return t is FixedWord and t.global_position.is_equal_approx(beside)))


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
	var prev: Vector2 = t.get_previous_position()
	# A body outside the active zone has not stepped yet and reports (0, 0); don't sweep from there.
	if prev == Vector2.ZERO and _pos(t) != Vector2.ZERO:
		return _pos(t)
	return prev


## Offset error (actual - wanted) of b against a at the closest point of their relative path
## this tick; for still tiles it is just the current error.
func _swept_error(a: Node2D, b: Node2D, step: Vector2) -> Vector2:
	var now := _pos(b) - _pos(a) - step
	return Geometry2D.get_closest_point_to_segment(Vector2.ZERO, _prev(b) - _prev(a) - step, now)


func _close(error: Vector2, d: int) -> bool:
	var along := error.x if d == Word.RIGHT else error.y
	var across := error.y if d == Word.RIGHT else error.x
	return absf(along) <= snap_gap and absf(across) <= snap_skew


## a -> b in direction d (RIGHT or DOWN).
func _try_link(a: Node2D, b: Node2D, d: int) -> void:
	var back := (d + 2) % 4
	if a.links[d] or b.links[back] or _knocked(a) or _knocked(b):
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


func _knocked(t: Node2D) -> bool:
	return t is Word and t.knocked_at != null


func _try_slot(w: Node2D, s: WordSlot) -> void:
	if not w is Word or w.slot or s.occupant or _knocked(w):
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
func _weld(a: Word, b: PixelRigidBody, rest: Vector2, at: Vector2) -> PixelWeldJoint:
	var joint := PixelWeldJoint.new()
	joint.rest_offset = rest  # read only when the joint is created
	joint.linear_hertz = weld_hz
	joint.linear_damping_ratio = weld_damping
	add_child(joint)
	joint.global_position = at
	joint.body_a = joint.get_path_to(a)
	if b:
		joint.body_b = joint.get_path_to(b)
	return joint


# --- carrying and knocking -------------------------------------------------------------------

func nearest_word(pos: Vector2, reach: float) -> Word:
	var best: Word = null
	for t in _tiles:
		if t is Word and not t.carried and t.is_inside_tree() and t.global_position.distance_to(pos) <= reach:
			best = t
			reach = t.global_position.distance_to(pos)
	return best


## Frees every weld touching `word`, clears the links on both sides and leaves its slot.
func unlink_all(word: Word) -> void:
	for d in 4:
		if word.links[d]:
			word.links[d].links[(d + 2) % 4] = null
			word.links[d] = null
	for n: Node2D in word.welds:
		word.welds[n].free()
		if n is Word:
			n.welds.erase(word)
	word.welds.clear()
	if word.slot:
		word.slot.weld.free()
		word.slot.weld = null
		word.slot.occupant = null
		word.slot = null
	reparse()


func knock(word: Word) -> void:
	if not word.carried:
		word.knocked_at = _pos(word)
		unlink_all(word)


## Takes `word` out of the world: with its whole group when asked and the group isn't anchored,
## else alone. The piece's welds and sentences stay. The grabbed word comes first.
func grab(word: Word, whole_group: bool) -> Array[Word]:
	var piece: Array[Word] = [word]
	var group := group_of(word)
	if whole_group and not is_fixed_group(group):
		for t: Word in group:
			if t != word:
				piece.append(t)
	else:
		unlink_all(word)
	for w in piece:
		w.carried = true
		w.knocked_at = null
		_collide_again(w)
		w.holder.remove_child(w)  # its weld nodes stay, so the welds come back on release
	return piece


## Word -> centre offset from piece[0].
func piece_layout(piece: Array[Word]) -> Dictionary:
	var grid := group_of(piece[0])
	var out := {}
	for w in piece:
		out[w] = Vector2(grid[w] * Word.SIZE)
	return out


## Puts the piece back with piece[0] at `centre`, or at the nearest place it fits. From the player's `hands` (the
## hitbox) it only goes where they could have moved it, around `crates` too; false, nothing let go, when there is
## no such place. Without `hands` it always lets go. `apart`: it isn't put over the hands, and has no speed where that
## would throw it at them.
func release(piece: Array[Word], centre: Vector2, velocity: Vector2, hands := Rect2(), crates: Array[Rect2i] = [],
		apart := false) -> bool:
	var layout := piece_layout(piece)
	var at := free_spot(layout.values(), centre, hands, crates, apart)
	if not at.is_finite():
		return false
	if apart and range(1, Word.SIZE.x).any(func(i: int) -> bool:
			return _inside(hands, layout.values(), at + velocity.normalized() * i)):
		velocity = Vector2.ZERO
	if piece.size() == 1 and velocity != Vector2.ZERO:
		at += _into_slot(at, velocity)
	for w in piece:
		w.holder.add_child(w)  # the same place as before, or its welds would not find it
		w.global_position = at + layout[w]
		w.carried = false
		w.thrown = velocity != Vector2.ZERO
		# a body joins on its next physics frame; velocity set before that is lost
		w.float_time = throw_float
		start_flight(w)
		w.dropped = velocity.normalized().dot(w.gravity_direction) > 0.99
		w.joined.connect(func() -> void: w.linear_velocity = velocity, CONNECT_ONE_SHOT)
	return true


## `by` and the words of `piece` they just let go of pass through each other until the word has come to rest (see
## rest_ticks) and is clear of them: before that it could only push them. Everything else collides with it as ever.
func let_through(piece: Array[Word], by: PixelCharacter) -> void:
	for w in piece:
		w.thrower = by
		w.unhindered = _weld(w, by, Vector2.ZERO, w.global_position)  # Box2D collides no two bodies that a joint joins
		w.unhindered.linear_hertz = 0.0001  # too soft to feel


func _collide_again(w: Word) -> void:
	if w.unhindered:
		w.unhindered.free()
	w.unhindered = null
	w.thrower = null


func _over(w: Word, by: PixelCharacter) -> bool:
	var gap := (_pos(w) - by.get_body_position()).abs() - (Vector2(Word.SIZE) + Vector2(by.body_size)) / 2.0
	return maxf(gap.x, gap.y) < -0.1


## From now on `w` is no ground until it has come to rest (see rest_ticks).
func start_flight(w: Word) -> void:
	w.flight = flight_max
	w.rested = 0


## `centre` if every offset's word rect is free there, else the nearest free shift of it within
## FREE_SEARCH, else `centre`. With `hands`, only spots within their reach (see _reaches), then those in the hands
## themselves, else Vector2.INF; they may overlap the hands (see let_through), but not with `apart`. It costs
## most where much is free but out of reach, as behind a thin wall: all 3200 shifts are probed.
func free_spot(offsets: Array, centre: Vector2, hands := Rect2(), crates: Array[Rect2i] = [],
		apart := false) -> Vector2:
	if _search.is_empty():
		for x in range(-FREE_SEARCH, FREE_SEARCH + 1):
			for y in range(-FREE_SEARCH, FREE_SEARCH + 1):
				if x * x + y * y <= FREE_SEARCH * FREE_SEARCH:
					_search.append(Vector2(x, y))
		_search.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length_squared() < b.length_squared())
	var starts := [[centre, FREE_SEARCH]]  # [where, how far around it]
	if hands.has_area():
		# in hand by each of its words: a long piece may only fit farther off, and a gap as wide as a word takes
		# it on whole cells only. 2 over a word's width: over the head, off centre in a gap
		for o: Vector2 in offsets:
			starts.append([(hands.get_center() - o).round(), Word.SIZE.x + 2])
	for start: Array in starts:
		var from: Vector2 = start[0]
		var free := {}
		var seen := {}
		var i := 0
		while i < _search.size() and _search[i].length() <= start[1]:
			var block := _search.slice(i, i + (PROBE_BLOCK if i else 1))  # the first alone: it is mostly free
			i += block.size()
			var spots := _free_of(offsets, from, block)
			for s in spots:
				free[s] = true
			for s in spots:
				if not hands.has_area() or (not (apart and _inside(hands, offsets, from + s))
						and _reaches(s, offsets, from, hands, crates, free, seen)):
					return from + s
	return Vector2.INF if hands.has_area() else centre


## The `shifts` of the piece from `from` that are free of terrain and grates, and of powder if `mask` has it. Word
## by word, so what stops one isn't probed for the next: the engine looks at every cell of a free box.
func _free_of(offsets: Array, from: Vector2, shifts: Array[Vector2], mask := BLOCKING) -> Array[Vector2]:
	for o: Vector2 in offsets:
		var centres := PackedVector2Array()
		for s in shifts:
			centres.append(from + s + o)
		var sizes := PackedVector2Array()
		sizes.resize(centres.size())
		sizes.fill(Vector2(Word.SIZE))
		var blocked := world.probe_boxes(centres, sizes, mask)
		var left: Array[Vector2] = []
		for i in shifts.size():
			if blocked[i] == 0:
				left.append(shifts[i])
		shifts = left
	return shifts


## The piece can get to `from` + `s` from a place against `hands`, cell by cell and never turning back. Loose
## powder doesn't stop it on the way. `free`: shifts known to fit; `seen`: those already answered.
func _reaches(s: Vector2, offsets: Array, from: Vector2, hands: Rect2, crates: Array[Rect2i], free: Dictionary,
		seen: Dictionary) -> bool:
	if seen.has(s):
		return seen[s]
	seen[s] = false
	if not free.has(s) and _free_of(offsets, from, [s], PixelWorld.RAY_SOLID).is_empty():
		return false
	var at := from + s
	var d := hands.get_center() - at
	# _clear_of comes last: it costs the most, and few spots get that far
	seen[s] = ((_against(hands, offsets, at)
			or (absf(d.x) >= 1.0 and _reaches(s + Vector2(signf(d.x), 0), offsets, from, hands, crates, free, seen))
			or (absf(d.y) >= 1.0 and _reaches(s + Vector2(0, signf(d.y)), offsets, from, hands, crates, free, seen)))
			and _clear_of(offsets, at, hands, crates))
	return seen[s]


## What a probe of the cells at `at` can't tell: no word is in a crate, or has its middle past a one-way grate
## that is closed to it from the hands' height.
func _clear_of(offsets: Array, at: Vector2, hands: Rect2, crates: Array[Rect2i]) -> bool:
	for o: Vector2 in offsets:
		var c := at + o
		var box := Rect2i(Vector2i((c - Vector2(Word.SIZE) / 2.0).round()), Word.SIZE)
		if crates.any(func(r: Rect2i) -> bool: return r.intersects(box)):
			return false
		if c.y < hands.get_center().y:  # one-way grates let through downward only
			var hit := world.raycast(Vector2(c.x, hands.get_center().y), c, PixelWorld.RAY_SOLID)
			# no material: a grate; no normal: the hands are inside it, on their way down
			if hit and hit.material == &"" and hit.normal != Vector2i.ZERO:
				return false
			# rock hides a grate behind it; the word is clear of rock, so what its lower half meets is a grate
			if hit and hit.material != &"" and world.raycast(c + Vector2(0, Word.SIZE.y / 2.0 - 0.1), c, PixelWorld.RAY_SOLID):
				return false
	return true


## A word of the piece at `at` overlaps `hands` or shares part of a side with them; a shared corner is not enough.
func _against(hands: Rect2, offsets: Array, at: Vector2) -> bool:
	const E := 0.1
	var gap := (hands.size + Vector2(Word.SIZE)) / 2.0  # between the centres, edge on edge
	for o: Vector2 in offsets:
		var d := (at + o - hands.get_center()).abs() - gap
		if maxf(d.x, d.y) < E and minf(d.x, d.y) < -E:
			return true
	return false


## A word of the piece at `at` overlaps `hands`.
func _inside(hands: Rect2, offsets: Array, at: Vector2) -> bool:
	return offsets.any(func(o: Vector2) -> bool:
		return hands.intersects(Rect2(at + o - Vector2(Word.SIZE) / 2.0, Word.SIZE).grow(-0.1)))


func _on_hit(other: Object, point: Vector2, normal: Vector2, speed: float, struck: Word) -> void:
	if other == null:
		word_hit_terrain.emit(struck, point, speed)
	if struck.thrown and not other is Word:
		_bounce(struck, normal, speed)
	if other is Word and other.thrown and speed >= knock_speed:
		_knocks.append([struck, other])


## A thrown word meeting a surface (`normal` points into it) at `speed`: a hard landing hops back up, a wall
## sends it back, a ceiling just stops it (Celeste's Theo).
func _bounce(w: Word, normal: Vector2, speed: float) -> void:
	var down := normal.dot(w.gravity_direction)
	var keep := 0.0
	if down > 0.7 and speed > bounce_speed and not w.dropped:
		keep = floor_bounce
	elif absf(down) < 0.3:
		keep = wall_bounce
	if keep > 0.0:
		w.linear_velocity -= normal * (w.linear_velocity.dot(normal) + speed * keep)
