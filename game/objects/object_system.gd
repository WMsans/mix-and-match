class_name ObjectSystem
extends Node
## Runs the room objects on the world's body tick: doors and lifts slide, eased, along their axis,
## carrying what rides on them and pushing what is in their way; springs emit. Grates and crushers are
## placed and drawn here.

signal player_crushed

## How far a trackless door looks ahead for what stops it, in cells.
const SCAN := 540
## PixelWorld's largest query box side (MAX_QUERY_BOX in the engine).
const QUERY_MAX := 64
## The player's run speed factor while pushing a moving crate.
const PUSH_SCALE := 0.65
## A spring's cell, then its neighbours: where it places its cells.
const AROUND: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1),
		Vector2i(-1, 1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1)]

## Set before adding to the tree.
var world: PixelWorld
var words: WordSystem
var player: Player
## Only objects of this room run; &"" = every object runs (tests).
var current_room := &""
## The current room's cells: only crates whose centre is in it run (a crate can be shoved into another
## room); no area = every crate runs (tests).
var room_rect := Rect2i()

var _sliders: Array[ObjectSlider] = []
var _crates: Array[Crate] = []
var _springs: Array[Spring] = []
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


## Fills `rect` (world cells) with the kind's material.
func add_slider(kind: StringName, rect: Rect2i, axis: RoomObject.Axis, bolted: bool, track: Vector2i, room: StringName) -> ObjectSlider:
	var s := ObjectSlider.new()
	s.kind = kind
	s.material = StringName(String(kind).to_lower())
	s.rect = rect
	s.home = rect.position
	s.axis = axis
	s.bolted = bolted
	s.track = track
	s.room = room
	world.fill_rect(rect, s.material)
	if not _mat_ids.has(s.material):
		_mat_ids[s.material] = world.get_cells(Rect2i(rect.position, Vector2i.ONE)).decode_u16(0)
	_sliders.append(s)
	return s


func sliders() -> Array[ObjectSlider]:
	return _sliders


## Crates added so far (not counting re-creations); the next one's id.
var crates_built := 0


## A crate of `matter` filling `rect` (world cells), a child of this node. `id` is given only when
## re-creating a crate that was freed.
func add_crate(rect: Rect2i, matter: StringName, room: StringName, id := -1) -> Crate:
	var c := Crate.new(matter, rect.size, room)
	if id < 0:
		id = crates_built
		crates_built += 1
	c.id = id
	c.position = Vector2(rect.position) + Vector2(rect.size) / 2.0
	_style(c)
	add_child(c)
	c.hit.connect(_on_crate_hit.bind(c))
	_crates.append(c)
	return c


func crates() -> Array[Crate]:
	return _crates


## A spring at `cell` (world) emitting `rate` cells/s of `emits`.
func add_spring(cell: Vector2i, emits: StringName, rate: float, room: StringName) -> Spring:
	var sp := Spring.new()
	sp.cell = cell
	sp.emits = emits
	sp.rate = rate
	sp.room = room
	_springs.append(sp)
	return sp


## A crusher over `rect` (world cells), drawn as a row of teeth along its bottom.
func add_crusher(rect: Rect2i, _room: StringName) -> void:
	_crushers.append(rect)
	_drawn(rect, func(n: Node2D) -> void:
		n.draw_rect(Rect2(Vector2.ZERO, rect.size), Color(0.35, 0.35, 0.4))
		for x in range(0, rect.size.x, 4):
			n.draw_colored_polygon(PackedVector2Array([Vector2(x, rect.size.y - 3), Vector2(x + 4, rect.size.y - 3),
					Vector2(x + 2, rect.size.y)]), Color(0.85, 0.85, 0.9)))


func crushers() -> Array[Rect2i]:
	return _crushers


func grates() -> Array[Rect2i]:
	return _grates


## A grate over `rect` (world cells): bodies meet it, matter passes; a `drop` grate lets bodies fall through.
func add_grate(rect: Rect2i, drop: bool, _room: StringName) -> void:
	_grates.append(rect)
	world.add_static_box(rect, Vector2i(0, 1) if drop else Vector2i.ZERO)
	_drawn(rect, func(n: Node2D) -> void:
		var c := Color(0.75, 0.75, 0.8)
		n.draw_rect(Rect2(Vector2.ZERO, rect.size), c, false, 1.0)
		n.draw_multiline(RoomGrate.hatch(rect.size), c))


## A Node2D child at `rect`'s top-left drawn by `paint(node)`.
func _drawn(rect: Rect2i, paint: Callable) -> void:
	var n := Node2D.new()
	n.position = Vector2(rect.position)
	n.draw.connect(paint.bind(n))
	add_child(n)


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
	for sp: Spring in _springs:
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
	if player and player.is_inside_tree():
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
	_run_springs(delta)
	_slow_pushing_player()


## Each spring of the current room places its owed whole cells while its cell is air: in its cell, and past
## one a tick in the air of its 8 neighbours (so a rate over 60/s gushes); its own matter, or the SPRING IS
## <matter> targets in turn. A blocked cell, or no air left around it, stops it, keeping at most one cell owed.
func _run_springs(delta: float) -> void:
	for sp: Spring in _springs:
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
	for c in _breaks:  # untyped: a crate freed since it was marked would error on a typed loop variable
		if is_instance_valid(c) and c in _crates:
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


func remove_crate(c: Crate) -> void:
	_crates.erase(c)
	c.free()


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
	if other is Word and other.thrown and speed >= MatterSystem.IMPACT_SPEED:
		break_crate(c)


## Walking into a crate that is moving slows the player to PUSH_SCALE.
func _slow_pushing_player() -> void:
	if player == null:
		return
	player.run_scale = 1.0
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
			player.run_scale = PUSH_SCALE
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
	s.speed = ObjectSlider.next_speed(absf(s.speed), left - s.fraction, delta) * net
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
		if box.intersects(ahead):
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
		if not blocked[j]:
			riders[j].teleport(riders[j].global_position + Vector2(step))
	return true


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
			b.teleport(b.global_position + across * (centres[i] - box.get_center()).dot(across))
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
	b.teleport(p)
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
