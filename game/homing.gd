class_name Homing
extends Node
## Lost words go home: a loose word that sits in lava, deep liquid or buried, or leaves the world,
## fades out, reappears at its home and fades in. Words at home, in a slot or anchored are never lost.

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
var _class := {}  # material name -> PixelMaterial.CLASS_*
var _held := {}  # liquid material name -> true while a rule holds it SOLID


func _ready() -> void:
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


## True from `send_home` until the word is placed at home and unpaused.
func is_homing(word: Word) -> bool:
	return _fades.get(word, 2.0 * fade_time) < fade_time


func is_safe(word: Word) -> bool:
	return (word.carried or word.slot != null or words.is_fixed_group(words.group_of(word))
		or is_at_home(word))


func is_at_home(word: Word) -> bool:
	return word.global_position.distance_to(home_centre(word)) <= home_radius


## Every sentence there would be if every word were at home; their tiles are indices in `words.tiles()`.
func _home_sentences() -> Array[Sentence]:
	var tiles := words.tiles()
	var at := {}  # centre -> index
	var texts: Array[StringName] = []
	for i in tiles.size():
		at[Vector2i(home_centre(tiles[i]) if tiles[i] is Word else tiles[i].global_position)] = i
		texts.append(tiles[i].text)
	var right := PackedInt32Array()
	var down := PackedInt32Array()
	right.resize(tiles.size())
	right.fill(-1)
	down.resize(tiles.size())
	down.fill(-1)
	for centre: Vector2i in at:
		right[at[centre]] = at.get(centre + Vector2i(Word.SIZE.x, 0), -1)
		down[at[centre]] = at.get(centre + Vector2i(0, Word.SIZE.y), -1)
	return RuleParser.parse(texts, right, down)


func _slot_waits_for(word: Word) -> bool:
	return words.slots().any(func(s: WordSlot) -> bool: return Vector2i(s.global_position) == Vector2i(home_centre(word)))


## The words whose home is a slot of a live sentence about `subject`, read as if every word were at home.
func home_sentence_words(subject: StringName) -> Array[Word]:
	var tiles := words.tiles()
	var out: Array[Word] = []
	for s in _home_sentences():
		if s.live and s.subject == subject:
			for i in s.tiles:
				if tiles[i] is Word and _slot_waits_for(tiles[i]) and tiles[i] not in out:
					out.append(tiles[i])
	return out


## The words to send home when `subject` should go up, of those that aren't there: each that raises it at home, even one that raises
## it as much where it is (the player may need it at home), and each that holds it down where it is, even one that weighs more at home.
func words_raising(subject: StringName) -> Array[Word]:
	var tiles := words.tiles()
	var now := _pull(words.rules.active, subject)
	var home := _pull(RuleTable.build(_home_sentences()).active, subject)
	var out: Array[Word] = []
	for i in tiles.size():
		if tiles[i] is Word and not is_at_home(tiles[i]) and (now.get(i, 0) < 0 or home.get(i, 0) > 0):
			out.append(tiles[i])
	return out


## Tile index -> the `UP`s less the `DOWN`s it gives `subject` in `sentences`.
static func _pull(sentences: Array[Sentence], subject: StringName) -> Dictionary:
	var out := {}
	for s in sentences:
		if s.subject == subject and not s.negated and RuleTable.DIRS.has(s.value):
			for i in s.tiles:
				out[i] = out.get(i, 0) - int(RuleTable.DIRS[s.value].y)
	return out


## Loose `DOWN`s out of `JUMP`'s sentences, one for each `UP` that `going` takes out of them: they cancelled, and the `DOWN`
## alone would leave the player without a jump. First those whose home is no slot: no other sentence changes with them.
func jump_downs_for(going: Array[Word]) -> Array[Word]:
	var tiles := words.tiles()
	var downs: Array[Word] = []
	var owed := 0
	for s in words.rules.active:
		if s.subject != &"JUMP" or s.negated or s.value not in [&"UP", &"DOWN"]:
			continue
		var goes := Array(s.tiles).any(func(i: int) -> bool: return tiles[i] is Word and tiles[i] in going and not is_at_home(tiles[i]))
		if goes:
			owed += 1 if s.value == &"UP" else -1
		elif s.value == &"DOWN" and tiles[s.tiles[-1]] is Word:
			downs.append(tiles[s.tiles[-1]])
	var free := downs.filter(func(w: Word) -> bool: return not _slot_waits_for(w))
	free.append_array(downs.filter(_slot_waits_for))
	return free.slice(0, maxi(owed, 0))


## The word must be in the tree.
func send_home(word: Word) -> void:
	if is_homing(word):
		return
	words.unlink_all(word)
	word.paused = true
	_fades[word] = 0.0
	_lost.erase(word)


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


func _in_room(w: Word) -> bool:
	return room_rect.size == Vector2i.ZERO or room_rect.has_point(Vector2i(w.global_position.floor()))


func _step_fades(delta: float) -> void:
	for k in _fades.keys():  # untyped: a freed key would error on a typed loop variable
		if not is_instance_valid(k):
			_fades.erase(k)
			continue
		var w: Word = k
		if w.carried or not w.is_inside_tree():  # grabbed mid-fade: leave it alone
			w.modulate.a = 1.0
			w.paused = false
			_fades.erase(w)
			continue
		var before: float = _fades[w]
		var t := before + delta
		_fades[w] = t
		if before < fade_time and t >= fade_time:
			place(w)
		w.modulate.a = (1.0 - t / fade_time) if t < fade_time else minf((t - fade_time) / fade_time, 1.0)
		if t >= 2.0 * fade_time:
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
