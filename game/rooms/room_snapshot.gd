class_name RoomSnapshot
extends RefCounted
## One room as the player entered it: its cells, the words and crates in it, its doors and lifts, and
## the piece the player carried in. Restoring puts the room back without touching anything elsewhere.

## Where a carried-in piece re-forms before it goes back into the player's hands: far from every word.
const ASIDE := Vector2(-10000, -10000)

var room: StringName
var rect: Rect2i
var cells: PackedByteArray
var words := {}  # Word -> centre, or null: on its way home as the player entered, so it is at home
var flying: Array[Word] = []  # those of `words` in flight as the player entered: back in the air they are no ground
var crates := []  # [Crate, Rect2i]
var sliders := {}  # ObjectSlider -> [rect, speed, target]
var carried: Array[Word] = []
var respawn: Vector2

var layout := {}  # carried word -> centre offset from carried[0], as piece_layout gives it


static func capture(world: PixelWorld, map: RoomMap, p_room: StringName, p_words: WordSystem, objects: ObjectSystem,
		p_carried: Array[Word], p_respawn: Vector2, homing: Homing) -> RoomSnapshot:
	var s := RoomSnapshot.new()
	s.room = p_room
	s.rect = map.rect(p_room)
	s.cells = world.get_cells(s.rect)
	for t in p_words.tiles():
		if t is Word and not t.carried and t.is_inside_tree():
			if homing.is_homing(t):
				s.words[t] = null
			elif s._inside(t.global_position):
				s.words[t] = t.global_position
				if t.flight > 0.0:
					s.flying.append(t)
	for c in objects.crates():
		if s._inside(c.global_position):
			s.crates.append([c, c.rect()])
	for sl in objects.sliders():
		if sl.runs_in(p_room, s.rect) and not (sl.gone and sl.room != p_room):
			s.sliders[sl] = [sl.rect, sl.speed, sl.target]
	s.carried = p_carried.duplicate()
	if not s.carried.is_empty():
		s.layout = p_words.piece_layout(s.carried)
	s.respawn = p_respawn
	return s


## Words homing is fading are left to it.
func restore(world: PixelWorld, p_words: WordSystem, objects: ObjectSystem, player: Player, homing: Homing) -> void:
	# A slider's cells outside the room are not in `cells`: move them by hand.
	for sl: ObjectSlider in sliders:
		if not sl.gone and not rect.encloses(sl.rect):
			world.fill_rect(sl.rect, &"air")
	world.set_cells(rect, cells)
	for sl: ObjectSlider in sliders:
		for part in _outside(sliders[sl][0]):
			world.fill_rect(part, sl.material)
		sl.rect = sliders[sl][0]
		sl.speed = sliders[sl][1]
		sl.target = sliders[sl][2]
		sl.fraction = 0.0
		sl.gone = false
	for e: Array in crates:
		objects.put_crate(e[0], Vector2(e[1].position) + Vector2(e[1].size) / 2.0)
	# Whatever is in hand is set down first, so every word below is loose in the world. Held words count
	# as in the room wherever release puts them (at the edge, that can be the next room).
	var held := player.carried
	if not held.is_empty():
		player.carried = []
		p_words.release(held, player.position, Vector2.ZERO)
	var here := func(w: Variant) -> bool:
		return (is_instance_valid(w) and not homing.is_homing(w) and w.is_inside_tree()
			and (w in held or _inside(w.global_position)))
	var homed: Array[Word] = []
	for w in words:  # untyped: a freed key would error on a typed loop variable
		if here.call(w):
			if words[w] == null:
				homed.append(w)
			else:
				put(p_words, w, words[w])
				if w in flying:
					p_words.start_flight(w)
	for w in homed:  # last: they push aside whatever lies in their place
		homing.place(w)
	var back: Array[Word] = []
	for w in carried:
		if here.call(w):
			back.append(w)
	# Laid out apart from everything, the carried-in piece is re-linked exactly by the snap pass, which then
	# goes back into the hands whole; the pass re-forms the room's sentences now, not a tick later.
	for w in back:
		put(p_words, w, ASIDE + layout[w])
	p_words.snap_now()
	if not back.is_empty():
		# A word cut off from the piece (its neighbour has left the room) is set down instead.
		player.carried = p_words.grab(back[0], true)
		for w in back:
			if not w.carried:
				put(p_words, w, p_words.free_spot([Vector2.ZERO], respawn - Vector2(0, 24)))
				p_words.start_flight(w)
	player.respawn(respawn)


## From here on `w` was at home as the player entered, wherever it was before.
func set_home(w: Word) -> void:
	words[w] = null
	flying.erase(w)
	carried.erase(w)
	layout.erase(w)


## The parts of `r` outside the room; a slider moves along one axis, so it can stick out at two ends.
func _outside(r: Rect2i) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	var i := r.intersection(rect)
	if not i.has_area():
		return [r]
	for part: Rect2i in [Rect2i(r.position, Vector2i(r.size.x, i.position.y - r.position.y)),
			Rect2i(r.position.x, i.end.y, r.size.x, r.end.y - i.end.y),
			Rect2i(r.position, Vector2i(i.position.x - r.position.x, r.size.y)),
			Rect2i(i.end.x, r.position.y, r.end.x - i.end.x, r.size.y)]:
		if part.has_area():
			out.append(part)
	return out


func _inside(p: Vector2) -> bool:
	return rect.has_point(Vector2i(p.floor()))


## Unlinked and still at `centre`: the snap pass re-forms its sentences from there.
static func put(p_words: WordSystem, w: Word, centre: Vector2) -> void:
	p_words.unlink_all(w)
	w.teleport(centre)
	w.linear_velocity = Vector2.ZERO
	w.thrown = false
	w.flight = 0.0
	w.knocked_at = null
