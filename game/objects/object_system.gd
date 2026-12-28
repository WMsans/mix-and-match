class_name ObjectSystem
extends Node
## Runs the room objects on the world's body tick: doors and lifts slide, eased, along their axis,
## carrying what rides on them and pushing what is in their way; springs emit. The objects are the scenes in
## game/objects, placed in the rooms and taken over with `adopt`.

signal player_crushed

## How far a trackless door looks ahead for what stops it, in cells.
const SCAN := 540
## PixelWorld's largest query box side (MAX_QUERY_BOX in the engine).
const QUERY_MAX := 64
## The player's run speed factor while pushing a moving crate.
@export var push_scale := 0.65
## A thrown word hitting a WEAK crate this fast breaks it.
@export var break_speed := MatterSystem.IMPACT_SPEED
## A spring's cell, then its neighbours: where it places its cells.
const AROUND: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1),
		Vector2i(-1, 1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1)]

## Set before adding to the tree.
@export var world: PixelWorld
@export var words: WordSystem
@export var player: Player
## Only objects of this room run; &"" = every object runs (tests).
var current_room := &""
## The current room's cells: only crates whose centre is in it run (a crate can be shoved into another
## room); no area = every crate runs (tests).
var room_rect := Rect2i()

var _sliders: Array[ObjectSlider] = []
var _crates: Array[Crate] = []
var _all_crates: Array[Crate] = []
var _springs: Array[RoomSpring] = []
var _beacons: Array[RoomBeacon] = []
var _crushers: Array[Rect2i] = []
var _grates: Array[Rect2i] = []
## Crates a weak hit or a dash marked; they break on the next tick, off the engine's hit signal.
var _breaks: Array[Crate] = []
var _rules := ObjectRules.build(RuleTable.build([]))
## The side bodies stand on, as the player reads it from MatterRules.gravity: (0, 0) in zero G.
var _floor := Vector2i.ZERO
var _mat_ids := {}  # material name -> cell material id, as get_cells stores it


func _ready() -> void:
	world.bodies_stepped.connect(_tick)
	if words:
		words.objects = self


## Takes over an object placed in the tree as part of `room`, at its place in the world. Plain lights are
## left alone.
func adopt(node: RoomObject, room: StringName) -> void:
	if node is RoomDoor or node is RoomLift:
		_adopt_slider(node, room)
	elif node is RoomCrate:
		_adopt_crate(node, room)
	elif node is RoomSpring:
		_adopt_spring(node, room)
	elif node is RoomBeacon:
		node.room = room
		_beacons.append(node)
	elif node is RoomCrusher:
		_crushers.append(_rect_of(node))
	elif node is RoomGrate:
		_grates.append(_rect_of(node))
		world.add_static_box(_rect_of(node), Vector2i(0, 1) if node.drop else Vector2i.ZERO)


static func _rect_of(node: RoomObject) -> Rect2i:
	return Rect2i(Vector2i(node.global_position), node.size)


## Fills its rect with its material. `node` is a RoomDoor or a RoomLift.
func _adopt_slider(node: RoomObject, room: StringName) -> void:
	var s: ObjectSlider = node.slider
	s.rect = _rect_of(node)
	s.home = s.rect.position
	s.axis = node.axis
	s.bolted = node.bolted
	s.track = node.track
	s.room = room
	world.fill_rect(s.rect, s.material)
	if not _mat_ids.has(s.material):
		_mat_ids[s.material] = world.get_cells(Rect2i(s.rect.position, Vector2i.ONE)).decode_u16(0)
	_sliders.append(s)


func sliders() -> Array[ObjectSlider]:
	return _sliders


func _adopt_crate(node: RoomCrate, room: StringName) -> void:
	var c := node.body
	c.id = _all_crates.size()
	c.room = room
	c.holder = node
	c.hit.connect(_on_crate_hit.bind(c))
	_all_crates.append(c)
	_style(c)
	_crates.append(c)


## Every crate by id, the ones out of the world included.
func all_crates() -> Array[Crate]:
	return _all_crates


## The crates in the world.
func crates() -> Array[Crate]:
	return _crates


func _adopt_spring(node: RoomSpring, room: StringName) -> void:
	node.cell = Vector2i(node.global_position)
	node.room = room
	_springs.append(node)


func beacons() -> Array[RoomBeacon]:
	return _beacons


func crushers() -> Array[Rect2i]:
	return _crushers


func grates() -> Array[Rect2i]:
	return _grates


## Enters room `id` over `rect`: only its objects run, and its crates dissolve at once if the rules say so.
func enter_room(id: StringName, rect := Rect2i()) -> void:
	current_room = id
	room_rect = rect
	_run_crates()


## The nouns a refill condition can name that `box` touches.
func touched_nouns(box: Rect2) -> Array[StringName]:
	var out: Array[StringName] = []
	for c: Crate in _crates:
		if box.intersects(Rect2(c.rect())):
			out.append(&"CRATE")
			break
	for sp: RoomSpring in _springs:
		if box.intersects(Rect2(Vector2(sp.cell) - Vector2(4, 4), Vector2(8, 8))):
			out.append(&"SPRING")
			break
	return out


## Breaks `crate` on the next tick if CRATE IS WEAK (a thrown word or a dash hit it).
func break_crate(crate: Crate) -> void:
	if _rules.crate_weak and not crate in _breaks:
		_breaks.append(crate)


func apply(table: RuleTable) -> void:
	_rules = ObjectRules.build(table)
	var g := MatterRules.build(table).gravity
	_floor = Vector2i(0, g.y) if g.y != 0 else Vector2i(g.x, 0)


## Every body a door or lift can carry or push: the crates, the loose words in the tree and the player.
func bodies() -> Array[PixelRigidBody]:
	var out: Array[PixelRigidBody] = []
	for c: Crate in _crates:
		if c.is_inside_tree():
			out.append(c)
	for t in words.tiles():
		if t is Word and not t.carried and t.is_inside_tree():
			out.append(t)
	if player and player.is_inside_tree() and not player.creative:
		out.append(player)
	return out


func _tick() -> void:
	var delta := get_physics_process_delta_time()
	for s in _sliders:
		if s.gone or (current_room != &"" and not s.runs_in(current_room, room_rect)):
			continue
		if not _has_cells(s):
			s.gone = true
		elif not s.bolted and (s.kind == &"DOOR" or s.track != Vector2i.ZERO):  # a trackless lift has no travel
			_slide(s, delta)
	_run_crates()
	_displace_blocking_words()
	_run_springs(delta)
	for b in _beacons:
		if current_room == &"" or b.room == current_room:
			b.run(world, delta)
	_slow_pushing_player()


## Each spring of the current room places its owed whole cells while its cell is air: in its cell, and past
## one a tick in the air of its 8 neighbours (so a rate over 60/s gushes); its own matter, or the SPRING IS
## <matter> targets in turn. A blocked cell, or no air left around it, stops it, keeping at most one cell owed.
func _run_springs(delta: float) -> void:
	for sp: RoomSpring in _springs:
		if current_room != &"" and sp.room != current_room:
			continue
		sp.pending += sp.rate * delta
		if world.get_material_at(sp.cell) == &"air":
			for d in AROUND:  # ponytail: at most 9 cells a tick (540/s); throw particles if a spring needs more
				if sp.pending < 1.0:
					break
				if world.get_material_at(sp.cell + d) != &"air":
					continue
				var m := sp.emits
				if not _rules.spring_into.is_empty():
					m = _rules.spring_into[sp.turn % _rules.spring_into.size()]
					sp.turn += 1
				world.set_cell(sp.cell + d, m)
				sp.pending -= 1.0
		sp.pending = minf(sp.pending, 1.0)


## The rules' settings on `c`, as MatterSystem.apply sets them on words.
func _style(c: Crate) -> void:
	c.gravity_direction = Vector2(_rules.crate_direction).normalized()
	c.linear_damping = MatterRules.STILL_DAMPING if _rules.crate_direction == Vector2i.ZERO else 0.0
	c.body_collision = not _rules.crate_not_solid


## Every tick, for the crates in the current room: break the marked ones, then style, heat or dissolve each.
func _run_crates() -> void:
	for c in _breaks:
		if c in _crates:
			_break(c)
	_breaks.clear()
	var temperature := MatterRules.HOT_TEMP if _rules.crate_hot else MatterRules.COLD_TEMP
	for c: Crate in _crates.duplicate():
		if room_rect.has_area() and not room_rect.has_point(Vector2i(c.global_position.floor())):
			continue
		if not _rules.crate_into.is_empty():
			var rect := c.rect()
			remove_crate(c)
			_fill(rect, _rules.crate_into)
			continue
		_style(c)
		if _rules.crate_hot or _rules.crate_cold:
			world.set_temperature_rect(c.rect().grow(1), temperature)


## Takes a broken or dissolved crate out of the world. It is kept: a room restart puts it back.
func remove_crate(c: Crate) -> void:
	_crates.erase(c)
	c.holder.remove_child(c)


## Puts `c` at rest with its centre at `centre`, back in the world if it was taken out.
func put_crate(c: Crate, centre: Vector2) -> void:
	if not c in _crates:
		c.holder.add_child(c)
		c.paused = false
		_style(c)
		_crates.append(c)
	c.teleport(centre)
	c.linear_velocity = Vector2.ZERO


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for c in _all_crates:
			if not c.get_parent():
				c.free()  # out of the tree, so nothing else frees it


## Breaks into its HAS matter, or into a puff of its own colour.
func _break(c: Crate) -> void:
	var rect := c.rect()
	var matter := c.matter
	remove_crate(c)
	if not _rules.crate_leaves.is_empty():
		_fill(rect, _rules.crate_leaves)
		return
	for m: PixelMaterial in world.material_set.materials:
		if m.get_material_name() == matter:
			world.spawn_visual_particles(m.color, Vector2(rect.get_center()), Vector2(0, -80), 24, PI, 0.6)


## Fills `rect` with `matter`: one target is the whole rect, several are picked per cell by a hash of it.
func _fill(rect: Rect2i, matter: Array[StringName]) -> void:
	if matter.size() == 1:
		world.fill_rect(rect, matter[0])
		return
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			world.set_cell(Vector2i(x, y), matter[hash(Vector2i(x, y)) % matter.size()])


func _on_crate_hit(other: Object, _point: Vector2, _normal: Vector2, speed: float, c: Crate) -> void:
	if other is Word and other.thrown and speed >= break_speed:
		break_crate(c)


## Displaces loose words blocking a pushed or gravity-settling crate in the current room, to the nearest
## reachable free spot clear of crates, preferring up then away from the crate, never crossing walls or
## grates and never homing them.
func _displace_blocking_words() -> void:
	for c: Crate in _crates.duplicate():
		if not c.is_inside_tree():
			continue
		if room_rect.has_area() and not room_rect.has_point(Vector2i(c.global_position.floor())):
			continue
		var crate_rect := c.rect()
		var dirs: Array[Vector2i] = []
		var push := _push_dir(crate_rect)
		if push != Vector2i.ZERO:
			dirs.append(push)
		if _rules.crate_direction != Vector2i.ZERO and not _crate_resting(crate_rect):
			if not _rules.crate_direction in dirs:
				dirs.append(_rules.crate_direction)
		var crates: Array[Rect2i] = []
		for other: Crate in _crates:
			if other.is_inside_tree():
				crates.append(other.rect())
		for dir in dirs:
			var band := _band(crate_rect, dir, 2)
			var blocking: Array[Word] = []
			for t in words.tiles():
				if t is Word and _hits_band(t, band) and _loose_word(t):
					blocking.append(t)
			for w in blocking:
				if w.is_inside_tree() and _hits_band(w, band) and _loose_word(w):
					_displace_word(w, dir, crate_rect, crates)


## True when `w` overlaps the forward/settling `band`.
func _hits_band(w: Word, band: Rect2i) -> bool:
	return Rect2(band).intersects(w.rect())


## True when `t` is a loose Word, not carried, slotted, paused (mid-fade homing) or held in a fixed group.
func _loose_word(t: Node2D) -> bool:
	if not (t is Word):
		return false
	var w: Word = t
	if w.carried or not w.is_inside_tree() or w.slot != null or w.paused:
		return false
	return not words.is_fixed_group(words.group_of(w))


## The held walk direction that pushes `crate`, or ZERO when the player isn't walking into it.
func _push_dir(crate: Rect2i) -> Vector2i:
	if player == null or player.creative or _floor == Vector2i.ZERO:
		return Vector2i.ZERO
	var axis := Vector2(1, 0) if _floor.x == 0 else Vector2(0, 1)
	var held := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))
	var walk := signf(held.dot(axis))
	if walk == 0.0:
		return Vector2i.ZERO
	var box := _box(player)
	box.position += axis * walk
	return Vector2i(axis * walk) if box.intersects(Rect2(crate)) else Vector2i.ZERO


## `r` grown `width` cells out along every axis `d` points (a cardinal or diagonal band).
static func _band(r: Rect2i, d: Vector2i, width := 2) -> Rect2i:
	return r.grow_individual(width if d.x < 0 else 0, width if d.y < 0 else 0,
		width if d.x > 0 else 0, width if d.y > 0 else 0)


## Any solid cell (or static box) in `rect`.
func _has_solid(rect: Rect2i) -> bool:
	for y in range(rect.position.y, rect.end.y, QUERY_MAX):
		for x in range(rect.position.x, rect.end.x, QUERY_MAX):
			var size := Vector2i(mini(QUERY_MAX, rect.end.x - x), mini(QUERY_MAX, rect.end.y - y))
			if world.probe_boxes([Vector2(x, y) + Vector2(size) / 2.0], [Vector2(size)], PixelWorld.RAY_SOLID)[0] != 0:
				return true
	return false


## True when the crate is already resting on solid terrain along its crate direction.
func _crate_resting(crate: Rect2i) -> bool:
	if _rules.crate_direction == Vector2i.ZERO:
		return true
	return _has_solid(_band(crate, _rules.crate_direction, 1))


## Moves `w` and its loose snapped group clear of `crate`, or unlinks `w` and moves it alone when the
## group has no reachable room. Zeroes velocity; never homes.
func _displace_word(w: Word, dir: Vector2i, crate: Rect2i, crates: Array[Rect2i]) -> void:
	var group := words.group_of(w)
	if words.is_fixed_group(group):
		return
	var down := Vector2.ZERO
	if player != null and player.gravity_frame != Vector2.ZERO:
		down = player.gravity_frame
	elif _floor != Vector2i.ZERO:
		down = Vector2(_floor)
	var up := -down.normalized() if down != Vector2.ZERO else Vector2.ZERO
	var away := w.global_position - Vector2(crate.get_center())
	away = away.normalized() if away != Vector2.ZERO else Vector2(dir).normalized()
	var spot := _group_spot(w, group, up, away, crates)
	if not spot.is_finite() and group.size() > 1:
		words.unlink_all(w)
		group = {w: Vector2i.ZERO}
		spot = _group_spot(w, group, up, away, crates)
	if not spot.is_finite():
		return
	for t: Node2D in group:
		var word: Word = t
		word.teleport(spot + Vector2(group[t] * Word.SIZE))
		word.linear_velocity = Vector2.ZERO


## The nearest reachable free spot for `group` (anchored at `w`) clear of `crates`, preferring 24 cells up
## then 24 away, then ring starts out to 64 cells from the word; `Vector2.INF` when none fits.
func _group_spot(w: Word, group: Dictionary, up: Vector2, away: Vector2, crates: Array[Rect2i]) -> Vector2:
	var offsets: Array[Vector2] = []
	for t: Node2D in group:
		offsets.append(Vector2(group[t] * Word.SIZE))
	var current := w.global_position
	var hands := Rect2(current - Vector2(4, 4), Vector2(8, 8))
	var starts: Array[Vector2] = []
	for d: Vector2 in [up, away]:
		if d != Vector2.ZERO:
			var p: Vector2 = current + d * 24.0
			if not starts.any(func(s: Vector2) -> bool: return s.distance_to(p) < 0.5):
				starts.append(p)
	var dirs: Array[Vector2] = []
	for d: Vector2 in [up, away]:
		if d != Vector2.ZERO and not dirs.any(func(s: Vector2) -> bool: return s.distance_to(d) < 0.1):
			dirs.append(d)
	var base := up if up != Vector2.ZERO else away
	if base != Vector2.ZERO:
		for i in range(-3, 5):
			if i == 0:
				continue
			var d: Vector2 = base.rotated(i * PI / 4.0)
			if not dirs.any(func(s: Vector2) -> bool: return s.distance_to(d) < 0.1):
				dirs.append(d)
	for d: Vector2 in dirs:
		starts.append(current + d * 32.0)
	for start in starts:
		var spot := words.free_spot(offsets, start, hands, crates)
		if spot.is_finite() and spot.distance_to(current) > 0.5:
			return spot
	return Vector2.INF


## Walking into a crate that is moving slows the player to push_scale.
func _slow_pushing_player() -> void:
	if player == null:
		return
	player.run_scale = 1.0
	if player.creative:
		return
	if _floor == Vector2i.ZERO:
		return
	var axis := Vector2(1, 0) if _floor.x == 0 else Vector2(0, 1)
	var held := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))
	var walk := signf(held.dot(axis))
	if walk == 0.0:
		return
	var box := _box(player)
	box.position += axis * walk
	for c: Crate in _crates:
		if box.intersects(Rect2(c.rect())) and c.linear_velocity.length() > 1.0:
			player.run_scale = push_scale
			return


func _slide(s: ObjectSlider, delta: float) -> void:
	var dir := _rules.door_dir if s.kind == &"DOOR" else _rules.lift_dir
	var net := dir.x if s.axis == RoomObject.Axis.H else dir.y
	if net == 0 or s.speed * net < 0:
		s.speed = 0.0
		s.fraction = 0.0
		if net == 0:
			return
	if s.track != Vector2i.ZERO:
		s.target = s.track.y if net > 0 else s.track.x
	elif s.speed == 0.0:
		s.target = s.offset() + net * _clear_ahead(s, net)
	var left := (s.target - s.offset()) * net
	s.speed = ObjectSlider.next_speed(absf(s.speed), left - s.fraction, delta, s.top_speed, s.accel) * net
	s.fraction = minf(s.fraction + absf(s.speed) * delta, maxi(left, 0))
	var step := s.step(net)
	var grown := s.rect.grow_individual(1, 0, 1, 0) if s.axis == RoomObject.Axis.H else s.rect.grow_individual(0, 1, 0, 1)
	while s.fraction >= 1.0:
		if not _step(s, step, grown):
			s.speed = 0.0
			s.fraction = 0.0
			return
		grown.position += step
		s.fraction -= 1.0


## One cell step of `s` and the bodies it moves: those in the cells it steps into are pushed (and what
## they run into, down the chain), those
## resting on its top (the side away from the floor) ride along; either kind moves only where it fits
## among the cells. False, nothing moved, when a word in its way has no room (it never pins a word into
## terrain) or its cells can't move. A player with no room is crushed and the step goes on, unless it rides on top and a
## nudge sideways makes room.
func _step(s: ObjectSlider, step: Vector2i, grown: Rect2i) -> bool:
	var ahead := _side(s.rect, step)
	var top := _side(s.rect, -_floor) if _floor != Vector2i.ZERO else Rect2()
	var pushed: Array[PixelRigidBody] = []
	var rest: Array[PixelRigidBody] = []
	for b in bodies():
		var box := _box(b)
		if box.intersects(Rect2(s.rect)):
			continue  # already inside it: crushed, or stuck where it was placed
		if box.intersects(ahead) and not (b == player and _put_beside(s, step)):
			pushed.append(b)
		else:
			rest.append(b)
	# A chain: a pushed body pushes every body its moved box runs into, and so on.
	var i := 0
	while i < pushed.size():
		var moved := _box(pushed[i])
		moved.position += Vector2(step)
		for b in rest.duplicate():
			if moved.intersects(_box(b)):
				pushed.append(b)
				rest.erase(b)
		i += 1
	var riders: Array[PixelRigidBody] = []
	for b in rest:
		if top.has_area() and _box(b).intersects(top):
			riders.append(b)
	var blocked := _blocked(pushed, step)
	for j in pushed.size():
		if blocked[j] and pushed[j] == player and step == -_floor and _nudge(player, step):
			blocked[j] = 0
		if blocked[j] and pushed[j] != player:
			return false
	if not world.move_cells(grown, s.material, step):
		return false
	s.rect.position += step
	for j in pushed.size():
		if blocked[j]:
			player_crushed.emit()
		else:
			_carry(pushed[j], step, s.rect)
	blocked = _blocked(riders, step)  # after the cells moved: a rider going down fits where the top was
	for j in riders.size():
		if not blocked[j] and not (riders[j] == player and step == _floor and _stands(player.global_position)):
			_move(riders[j], riders[j].global_position + Vector2(step), step)
	return true


## A player whom `s` presses towards the floor they stand on is moved clear of it sideways, or it would take that footing
## from them: when less than a cell of them is in its way, or when they stand by less than half a cell on what is beside
## it, which on whole cells their box misses. False when there is no room, or when it's a crush.
func _put_beside(s: ObjectSlider, step: Vector2i) -> bool:
	if step != _floor or not _stands(player.global_position):
		return false
	var at := player.global_position
	var size := Vector2(player.body_size)
	var across := Vector2(step.y, step.x).abs()
	var off := (at - Rect2(s.rect).get_center()).dot(across)
	var over := (size + Vector2(s.rect.size)).dot(across) / 2.0 - absf(off)  # how much of the box is in the way
	var to := at + across * signf(off) * over
	if world.probe_boxes([to], [size], PixelWorld.RAY_SOLID)[0] != 0:
		return false
	if over >= 1.0:
		var there := Rect2(to - size / 2.0, size).grow(-1.0)
		if (_stands(_box(player).get_center()) or not _stands(to)
				or bodies().any(func(b: PixelRigidBody) -> bool: return b != player and there.intersects(_box(b)))):
			return false
	player.teleport(to)
	return true


## The player's box, centred at `at`, has solid cells right under it.
func _stands(at: Vector2) -> bool:
	return world.probe_boxes([at + Vector2(_floor)], [Vector2(player.body_size)], PixelWorld.RAY_SOLID)[0] != 0


## Puts `b` at `to`, one `step` on. What was found free is its box on whole cells: a player a fraction off them can
## have a column of the shaft's rim in the way, and then goes on to those cells.
func _move(b: PixelRigidBody, to: Vector2, step: Vector2i) -> void:
	if b == player and world.probe_boxes([to], [Vector2(player.body_size)], PixelWorld.RAY_SOLID)[0] != 0:
		var across := Vector2(step.y, step.x).abs()
		to += across * (_box(b).get_center() - b.global_position).dot(across)
	b.teleport(to)


## A rider with only part of its box over the slider's edge meets the rim of the shaft: moves it sideways, by
## less than its own width, to where `step` fits. False, not moved, when nothing does.
func _nudge(b: PixelRigidBody, step: Vector2i) -> bool:
	var box := _box(b)
	var across := Vector2(step.y, step.x).abs()
	var centres := PackedVector2Array()
	var ends := PackedVector2Array()
	var sizes := PackedVector2Array()
	for k in range(1, int(box.size.dot(across))):
		for side: int in [-k, k]:
			centres.append(box.get_center() + across * side)
			ends.append(box.get_center() + across * side + Vector2(step))
			sizes.append(box.size)
	var blocked := world.probe_boxes(centres, sizes, PixelWorld.RAY_SOLID)
	var stopped: PackedInt32Array = world.sweep_boxes(centres, ends, sizes, PixelWorld.RAY_SOLID)["stopped"]  # knows a one-way grate
	for i in blocked.size():
		if blocked[i] == 0 and stopped[i] == 0:
			# on the whole cells that were probed: a fraction off them it would be a column inside the rim
			b.teleport(b.global_position + across * (centres[i] - b.global_position).dot(across))
			return true
	return false


## Moves pushed body `b` by `step`, ahead of `rect` (the slider, already moved). The slider's collider
## lags its cells by a few ticks, so nothing in Box2D holds `b` up: speed toward the slider is dropped and
## a body that gravity sank into its leading side is set back flush, or it would end up inside it.
func _carry(b: PixelRigidBody, step: Vector2i, rect: Rect2i) -> void:
	var d := Vector2(step)
	var half := _box(b).size / 2.0
	var p := b.global_position + d
	if step.x != 0:
		p.x = minf(p.x, rect.position.x - half.x) if step.x < 0 else maxf(p.x, rect.end.x + half.x)
	else:
		p.y = minf(p.y, rect.position.y - half.y) if step.y < 0 else maxf(p.y, rect.end.y + half.y)
	_move(b, p, step)
	var toward := b.linear_velocity.dot(d)
	if toward < 0.0:
		b.linear_velocity -= d * toward


## 1 for each body whose box can't move by `step`: it would overlap solid cells, or a grate that stops a
## body moving that way (a sweep carries the direction a probe lacks). A box over the engine's query
## size is swept in pieces.
func _blocked(list: Array[PixelRigidBody], step: Vector2i) -> PackedByteArray:
	var centres := PackedVector2Array()
	var sizes := PackedVector2Array()
	var owners := PackedInt32Array()
	for i in list.size():
		var box := _box(list[i])
		for y in range(0, int(box.size.y), QUERY_MAX):
			for x in range(0, int(box.size.x), QUERY_MAX):
				var piece := Vector2(minf(QUERY_MAX, box.size.x - x), minf(QUERY_MAX, box.size.y - y))
				centres.append(box.position + Vector2(x, y) + piece / 2.0)
				sizes.append(piece)
				owners.append(i)
	var out := PackedByteArray()
	out.resize(list.size())
	if list.is_empty():
		return out
	var ends := PackedVector2Array()
	for c in centres:
		ends.append(c + Vector2(step))
	var stopped: PackedInt32Array = world.sweep_boxes(centres, ends, sizes, PixelWorld.RAY_SOLID)["stopped"]
	for k in owners.size():
		if stopped[k] != 0:
			out[owners[k]] = 1
	return out


## A body's box, snapped to whole cells: a body resting a hair into its floor still fits beside it.
static func _box(b: PixelRigidBody) -> Rect2:
	var size := Vector2(Word.SIZE if b is Word else b.body_size)
	return Rect2((b.global_position - size / 2.0).round(), size)


## The one-cell strip just outside `r` on its side `d` (a unit vector).
static func _side(r: Rect2i, d: Vector2i) -> Rect2:
	var at := r.position + Vector2i(r.size.x if d.x > 0 else mini(d.x, 0), r.size.y if d.y > 0 else mini(d.y, 0))
	return Rect2(at, Vector2i(r.size.x if d.x == 0 else 1, r.size.y if d.y == 0 else 1))


## Free cells ahead of the slider's leading edge toward `net`, up to SCAN: the first solid cell that isn't its own stops it.
func _clear_ahead(s: ObjectSlider, net: int) -> int:
	var along := s.step(net)
	var across := Vector2i(absi(along.y), absi(along.x))
	var h := s.axis == RoomObject.Axis.H
	var length := s.rect.size.x if h else s.rect.size.y
	var width := s.rect.size.y if h else s.rect.size.x
	# Sweep its own leading row: a sweep never tests where it starts, only each cell step on.
	var lead := s.rect.position + (along * (length - 1) if net > 0 else Vector2i.ZERO)
	var from := PackedVector2Array()
	var to := PackedVector2Array()
	var sizes := PackedVector2Array()
	for i in range(0, width, QUERY_MAX):  # in pieces the engine's queries accept
		var size := Vector2(along.abs() + across * mini(QUERY_MAX, width - i))
		var centre := Vector2(lead + across * i) + size / 2.0
		from.append(centre)
		to.append(centre + Vector2(along * SCAN))
		sizes.append(size)
	var ends: PackedVector2Array = world.sweep_boxes(from, to, sizes, PixelWorld.RAY_SOLID)["position"]
	var clear := SCAN
	for i in ends.size():
		clear = mini(clear, roundi(absf((ends[i] - from[i]).dot(Vector2(along)))))
	return clear


## Any of its material left in its rect.
func _has_cells(s: ObjectSlider) -> bool:
	var cells := world.get_cells(s.rect)
	var id: int = _mat_ids[s.material]
	for i in range(0, cells.size(), 8):
		if cells.decode_u16(i) == id:
			return true
	return false
