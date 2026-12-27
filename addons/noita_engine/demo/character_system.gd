class_name CharacterSystem
extends Node

## Runs every registered character's grid behaviour once per tick, for all of them at once.
## It is a child of its PixelWorld and listens to `bodies_stepped`, which fires right after the
## Box2D step and before the cell proxies are placed: the correction is therefore what the
## proxies and the cell sim see this frame, and the body's node transform catches up after.
##
## Every step is one batched C++ query over all characters (plus at most one more when a
## character has to be dug out), so the number of calls does not grow with the character count.
## The behaviour itself lives here, not in C++.
##
## Each character is read in its own frame: its floor is the side `floor_dir` points to, its walls
## the two sides across it. With no floor_dir (no gravity) it has no floor, so no step-up or snap.

# Thresholds and limits, from the old C++ creature pass.
const SPLASH_SPEED := 60.0  # cells/s: entering liquid faster than this throws a splash
const KNOCK_SPEED := 2.0  # cells/tick: powder knocked out of the hitbox
const UNSTICK_UP := 64  # cells a buried character may rise
const UNSTICK_SIDE := 32  # cells it may then move sideways
const EDGE := 1.0 / 256.0  # a box edge on a cell boundary covers no extra cell (BOX_EDGE in the engine)

const BLOCKS := PixelWorld.RAY_SOLID | PixelWorld.RAY_POWDER
const SOLID := PixelWorld.RAY_SOLID
const FLOOR := PixelWorld.SIDE_FLOOR
const CEILING := PixelWorld.SIDE_CEILING
const LEFT := PixelWorld.SIDE_LEFT
const RIGHT := PixelWorld.SIDE_RIGHT
## World SIDE_* bit -> the direction it faces.
const SIDE_DIRS := {FLOOR: Vector2i(0, 1), CEILING: Vector2i(0, -1), LEFT: Vector2i(-1, 0), RIGHT: Vector2i(1, 0)}

## Time the last tick's handler took, in microseconds. The bench reports it.
var last_tick_usec := 0

var _world: PixelWorld
var _characters: Array[PixelCharacter] = []


## The system of `world`, created as its child on first use.
static func of(world: PixelWorld) -> CharacterSystem:
	for child: Node in world.get_children():
		if child is CharacterSystem:
			return child
	var system := CharacterSystem.new()
	system.name = "CharacterSystem"
	world.add_child(system)
	return system


## World SIDE_* bits -> the character's own: FLOOR is the side `floor_dir` points to, CEILING
## its opposite, LEFT and RIGHT the other two in screen order (left/right, or up/down for a floor
## on a side wall). A zero floor_dir reads as down.
static func local_sides(world_sides: int, floor_dir: Vector2i) -> int:
	var f := floor_dir if floor_dir != Vector2i.ZERO else Vector2i(0, 1)
	var out := 0
	for bit: int in SIDE_DIRS:
		if world_sides & bit:
			var d: Vector2i = SIDE_DIRS[bit]
			out |= FLOOR if d == f else CEILING if d == -f else LEFT if d.x + d.y < 0 else RIGHT
	return out


## The axis the character walks along, positive towards its RIGHT side.
static func _across(frame: Vector2i) -> Vector2:
	return Vector2(1, 0) if frame.x == 0 else Vector2(0, 1)


## The sweep_boxes `stopped` bit of an axis.
static func _stopped_bit(axis: Vector2) -> int:
	return PixelWorld.STOPPED_X if axis.x != 0.0 else PixelWorld.STOPPED_Y


## `p` moved towards `f` so the box of `size` lies flush against the cells `k` cells that way.
static func _snapped(p: Vector2, size: Vector2, f: Vector2i, k: int) -> Vector2:
	var axis := 0 if f.x != 0 else 1
	var half := size[axis] * 0.5
	if f[axis] > 0:
		p[axis] = floorf(p[axis] + half - EDGE) + k - half
	else:
		p[axis] = floorf(p[axis] - half + EDGE) + 1 - k + half
	return p


func add(character: PixelCharacter) -> void:
	if not _characters.has(character):
		_characters.append(character)


func remove(character: PixelCharacter) -> void:
	_characters.erase(character)


func _ready() -> void:
	_world = get_parent() as PixelWorld
	if _world:
		_world.bodies_stepped.connect(_on_bodies_stepped)


func _on_bodies_stepped() -> void:
	var start := Time.get_ticks_usec()
	for i in range(_characters.size() - 1, -1, -1):
		if not is_instance_valid(_characters[i]):
			_characters.remove_at(i)
	var count := _characters.size()
	if count == 0:
		last_tick_usec = Time.get_ticks_usec() - start
		return

	for character: PixelCharacter in _characters:
		if character.body_size != character._turned(character.hitbox_size):
			character._turn()  # a turn that had no room tries again

	var to_world := _world.get_global_transform().affine_inverse()
	var to_global := _world.get_global_transform()
	var sizes := PackedVector2Array()
	var prev := PackedVector2Array()
	var cur := PackedVector2Array()
	sizes.resize(count)
	prev.resize(count)
	cur.resize(count)
	for i: int in count:
		var character := _characters[i]
		sizes[i] = Vector2(character.body_size)
		# The batched queries take and return the same space, global, so these pass through.
		prev[i] = character.get_previous_position()
		cur[i] = character.get_body_position()
		if character.air_walking:
			# Level with the floor it left, to the cell: the solver's hair of sag would catch on a ledge ahead.
			var fall := Vector2(character._frame)
			var feet := prev[i].dot(fall) + absf(sizes[i].dot(fall)) / 2.0
			prev[i] += fall * (roundf(feet) - feet)
			cur[i] += fall * (prev[i] - cur[i]).dot(fall)

	# 1. From where each box started the tick to where Box2D moved it, x first then y, one
	#    cell per sub-step: nothing tunnels, and a blocked box ends flush against the cells.
	var swept: Dictionary = _world.sweep_boxes(prev, cur, sizes, BLOCKS)
	if swept.is_empty():
		last_tick_usec = Time.get_ticks_usec() - start
		return
	var pos: PackedVector2Array = swept.position
	var stopped: PackedInt32Array = swept.stopped
	var sides: PackedInt32Array = swept.sides

	# 2. Step up. A box stopped along its walking axis while it was walking probes every raise
	#    up to `step_height` (away from its floor), both where it stands and one cell ahead, and
	#    takes the lowest free pair; a second sweep covers the rest of the distance at that
	#    height. At most one step per tick, which is enough at walking speed.
	var cands := PackedVector2Array()
	var cand_sizes := PackedVector2Array()
	var cand_owner := PackedInt32Array()
	var cand_height := PackedInt32Array()
	var stepping := PackedInt32Array()
	stepping.resize(count)
	for i: int in count:
		var character := _characters[i]
		var walk := _across(character._frame)
		var d := (cur[i] - prev[i]).dot(walk)
		if stopped[i] & _stopped_bit(walk) == 0 or d == 0.0 or not character._was_on_floor:
			continue
		var ahead: Vector2 = pos[i] + walk * signf(d) * minf(1.0, absf(d))
		var up := -Vector2(character._frame)
		for k: int in range(1, character.step_height + 1):
			cands.append(pos[i] + up * k)
			cands.append(ahead + up * k)
			cand_sizes.append(sizes[i])
			cand_sizes.append(sizes[i])
			cand_owner.append(i)
			cand_owner.append(i)
			cand_height.append(k)
			cand_height.append(k)
	if not cands.is_empty():
		var free: PackedByteArray = _world.probe_boxes(cands, cand_sizes, BLOCKS)
		for c: int in range(0, free.size(), 2):
			if free[c] == 0 and free[c + 1] == 0 and stepping[cand_owner[c]] == 0:
				stepping[cand_owner[c]] = cand_height[c]
	var step_from := PackedVector2Array()
	var step_to := PackedVector2Array()
	var step_sizes := PackedVector2Array()
	var step_owner := PackedInt32Array()
	for i: int in count:
		if stepping[i] == 0:
			continue
		step_owner.append(i)
		var frame := _characters[i]._frame
		var raise := -Vector2(frame) * stepping[i]
		var to := cur[i]
		if frame.x != 0:
			# sweep_boxes moves x first, which on a side wall is the fall: this tick's drift towards
			# the wall would pull the raised box back into the step before it walks over it
			to.x = pos[i].x
		step_from.append(pos[i] + raise)
		step_to.append(to + raise)
		step_sizes.append(sizes[i])
	if not step_from.is_empty():
		var again: Dictionary = _world.sweep_boxes(step_from, step_to, step_sizes, BLOCKS)
		var again_pos: PackedVector2Array = again.position
		var again_stopped: PackedInt32Array = again.stopped
		var again_sides: PackedInt32Array = again.sides
		for j: int in step_owner.size():
			pos[step_owner[j]] = again_pos[j]
			stopped[step_owner[j]] = again_stopped[j]
			sides[step_owner[j]] = again_sides[j]

	# 3. Floor snap. A box that was on the floor, is not moving away from it and has no floor
	#    now follows the ground it passed over, one cell of walking at a time: while each cell
	#    drops at most step_height (ground it could walk back up) it lands on the floor at the end,
	#    so it walks down slopes and small steps at any speed. A deeper drop is a ledge: it leaves
	#    the floor. Without follow_slopes only the end is probed, step_height deep.
	var down := PackedVector2Array()
	var down_sizes := PackedVector2Array()
	var down_owner := PackedInt32Array()
	var down_cells := PackedInt32Array()  # cells walked, per owner
	var down_raise := PackedInt32Array()  # how far this tick's step-up lifted it off the floor it left
	for i: int in count:
		var f := _characters[i].floor_dir
		if not _characters[i]._was_on_floor or f == Vector2i.ZERO or (cur[i] - prev[i]).dot(Vector2(f)) < 0.0 \
				or sides[i] & SIDE_DIRS.find_key(f) != 0:
			continue
		var walk := _across(f)
		var moved := (pos[i] - prev[i]).dot(walk) if _characters[i].follow_slopes else 0.0
		var cells := maxi(ceili(absf(moved)), 1)
		var raised := maxi(roundi((prev[i] - pos[i]).dot(Vector2(f))), 0) if _characters[i].follow_slopes else 0
		# blocked k cells down is a drop of k - 1, so following a drop of step_height probes one more
		var reach := _characters[i].step_height + int(_characters[i].follow_slopes)
		down_owner.append(i)
		down_cells.append(cells)
		down_raise.append(raised)
		for c: int in range(1, cells + 1):
			var at: Vector2 = pos[i] - walk * signf(moved) * (cells - c)
			for k: int in range(1, raised + reach * c + 1):
				down.append(at + Vector2(f) * k)
				down_sizes.append(sizes[i])
	if not down.is_empty():
		var blocked: PackedByteArray = _world.probe_boxes(down, down_sizes, BLOCKS)
		var first := 0  # the current cell's first probe
		for j: int in down_owner.size():
			var i := down_owner[j]
			var reach := _characters[i].step_height + int(_characters[i].follow_slopes)
			var depth := down_raise[j]  # from the box's end height to the floor under the cell before
			var on_ground := true
			for c: int in range(1, down_cells[j] + 1):
				var probes := down_raise[j] + reach * c
				if on_ground:
					var k := 1
					while k <= depth + reach and blocked[first + k - 1] == 0:
						k += 1
					on_ground = k <= depth + reach
					depth = k - 1
				first += probes
			if on_ground:
				var f := _characters[i].floor_dir
				pos[i] = _snapped(pos[i], sizes[i], f, depth + 1)
				sides[i] = sides[i] | SIDE_DIRS.find_key(f)

	# 4. What is in each box now: solid cells mean it is buried, powder gets knocked out,
	#    liquid is measured for the submersion and the splash.
	var scanned: Dictionary = _world.scan_boxes(pos, sizes)
	if scanned.is_empty():
		last_tick_usec = Time.get_ticks_usec() - start
		return
	var solids: PackedInt32Array = scanned.solid
	var powders: PackedInt32Array = scanned.powder
	var liquids: PackedInt32Array = scanned.liquid
	var materials: PackedStringArray = scanned.liquid_material

	# 5. Unstick. A box overlapping solid cells (matter turned solid around it, or it was shoved in) goes to the
	#    nearest free spot of its last clear place's ways out (see 9): that place itself, the same on whole cells (a
	#    gate closing beside it takes no more than a fraction of a cell), then away from the floor, then to either
	#    side. Those ways were open then, so it never passes through a wall. With no spot free it stays put: every
	#    sweep out of solid cells is blocked, until they go or something places it elsewhere.
	var buried := PackedInt32Array()
	for i: int in count:
		if solids[i] > 0:
			buried.append(i)
	if not buried.is_empty():
		var spots := PackedVector2Array()
		var spot_sizes := PackedVector2Array()
		var spot_owner := PackedInt32Array()
		for i: int in buried:
			var character := _characters[i]
			var from := character._clear_at
			var ends := character._ways_out
			if from == Vector2.INF:  # placed in solid cells: no earlier place, so the nearest free one above it
				from = pos[i]
				ends = PackedVector2Array([pos[i] - Vector2(character._frame) * UNSTICK_UP])
			for at: Vector2 in [from, (from - sizes[i] / 2.0).round() + sizes[i] / 2.0]:
				spots.append(at)
				spot_sizes.append(sizes[i])
				spot_owner.append(i)
			for ways: PackedVector2Array in [ends.slice(0, 1), ends.slice(1)]:
				for k: int in range(1, UNSTICK_UP + 1):
					for end: Vector2 in ways:
						if k <= roundi(from.distance_to(end)):
							spots.append(from + from.direction_to(end) * k)
							spot_sizes.append(sizes[i])
							spot_owner.append(i)
		var spot_blocked: PackedByteArray = _world.probe_boxes(spots, spot_sizes, SOLID)
		var freed := {}
		for c: int in spots.size():
			var i := spot_owner[c]
			if spot_blocked[c] != 0 or freed.has(i):
				continue
			pos[i] = spots[c]
			freed[i] = true
		if not freed.is_empty():
			scanned = _world.scan_boxes(pos, sizes)  # measure again where they ended up
			solids = scanned.solid
			powders = scanned.powder
			liquids = scanned.liquid
			materials = scanned.liquid_material

	# 6. Powder inside a box is knocked out as particles, top row first, thrown away from the
	#    centre; a box entering liquid faster than SPLASH_SPEED throws a few cells up.
	var knock_at := PackedVector2Array()
	var knock_sizes := PackedVector2Array()
	var knock_vels := PackedVector2Array()
	var knock_max := PackedInt32Array()
	var splash_at := PackedVector2Array()
	var splash_sizes := PackedVector2Array()
	var splash_vels := PackedVector2Array()
	var splash_max := PackedInt32Array()
	for i: int in count:
		if powders[i] > 0:
			knock_at.append(pos[i])
			knock_sizes.append(sizes[i])
			knock_vels.append(Vector2(KNOCK_SPEED, -KNOCK_SPEED))
			knock_max.append(int(sizes[i].x * sizes[i].y))
		var speed := to_world.basis_xform(_characters[i].linear_velocity).length()
		if liquids[i] > 0 and speed > SPLASH_SPEED and not StringName(materials[i]) in _characters[i].calm_liquids:
			splash_at.append(pos[i])
			splash_sizes.append(sizes[i])
			splash_vels.append(Vector2(signf(cur[i].x - prev[i].x) * 1.5, -3.0))
			splash_max.append(mini(3, int(speed / SPLASH_SPEED)))
	if not knock_at.is_empty():
		_world.displace_cells(knock_at, knock_sizes, PixelWorld.RAY_POWDER, knock_vels, knock_max, true, 0.5)
	if not splash_at.is_empty():
		_world.displace_cells(splash_at, splash_sizes, PixelWorld.RAY_LIQUID, splash_vels, splash_max, false, -0.5)

	# 7. Standing on a crate or another character is floor too, from the Box2D contacts.
	#    Sides so far are the world's; the write-back reads them in each character's frame.
	var contacts: PackedInt32Array = _world.body_contacts(_characters)

	# 8. Write back: the corrected position, the velocity components the cells stopped, and
	#    what was found, ready for the queries game code uses.
	for i: int in count:
		var character := _characters[i]
		# Exact: a sub-cell correction must still land, or the box keeps a hair of itself in the
		# floor row and the unstick below lifts it a whole cell next tick.
		if pos[i].x != cur[i].x or pos[i].y != cur[i].y:
			character.teleport(pos[i])
		elif character.air_walking:
			# `cur` was levelled, so the body is not there but where the solver moved it, unswept. If cells are in
			# that way it goes to `pos`, or if it isn't sagging but jumping, up to them: a jump from a stand would
			# leave its head up to 5 cells inside a low roof.
			var from := character.get_previous_position()
			var to := character.get_body_position()
			var way: Dictionary = _world.sweep_boxes([from], [to], [sizes[i]], BLOCKS)
			if way.stopped[0] != 0:
				var jumping := (to - from).dot(Vector2(character._frame)) < -0.5
				character.teleport(way.position[0] if jumping else pos[i])
				if jumping:
					sides[i] = way.sides[0]
		var frame := character._frame
		var local := local_sides(sides[i], frame)
		var body := local_sides(contacts[i], frame) if i < contacts.size() else 0
		var against_floor := (local | body) & FLOOR != 0
		var floor_ := against_floor and character.floor_dir != Vector2i.ZERO  # no gravity, no floor
		var ceiling := local & CEILING != 0
		var walk := _across(frame)
		var toward := Vector2(frame)
		var walled := stopped[i] & _stopped_bit(walk) != 0
		var v := to_world.basis_xform(character.linear_velocity)
		if walled:
			v -= walk * v.dot(walk)
		var fall := v.dot(toward)
		if (against_floor and fall > 0.0) or (ceiling and fall < 0.0):
			v -= toward * fall
		character.linear_velocity = to_global.basis_xform(v)
		character._wall = int(signf((cur[i] - prev[i]).dot(walk))) if walled else 0
		character._floor = floor_
		character._ceiling = ceiling
		character._was_on_floor = floor_
		var cells: float = sizes[i].x * sizes[i].y
		character._submerged = float(liquids[i]) / cells if cells > 0.0 else 0.0
		character._liquid = StringName(materials[i])

	# 9. The ways out for step 5, while they can be seen: how far each clear box could go away from its floor and to
	#    either side with no solid cell or grate in the way. Only its leading row or column is swept: the rest follows.
	var way_from := PackedVector2Array()
	var way_to := PackedVector2Array()
	var way_sizes := PackedVector2Array()
	var way_owner := PackedInt32Array()
	for i: int in count:
		if solids[i] > 0:
			continue
		_characters[i]._clear_at = pos[i]
		_characters[i]._ways_out.clear()
		var up := -Vector2(_characters[i]._frame)
		var side := _across(_characters[i]._frame)
		for way: Vector2 in [up * UNSTICK_UP, -side * UNSTICK_SIDE, side * UNSTICK_SIDE]:
			var axis := way.normalized().abs()
			var lead := pos[i] + way.normalized() * (sizes[i].dot(axis) - 1.0) / 2.0
			way_from.append(lead)
			way_to.append(lead + way)
			way_sizes.append(sizes[i] - axis * (sizes[i].dot(axis) - 1.0))
			way_owner.append(i)
	if not way_from.is_empty():
		var ends: PackedVector2Array = _world.sweep_boxes(way_from, way_to, way_sizes, SOLID).position
		for w: int in ends.size():
			_characters[way_owner[w]]._ways_out.append(pos[way_owner[w]] + ends[w] - way_from[w])
	last_tick_usec = Time.get_ticks_usec() - start
