extends RefCounted
# A word the player let go of is no footing until it has come to rest: no jump or dash refill off it in mid-air. The
# arena is test_crates.gd's.

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/world_fixture.gd")
const Crates := preload("res://tests/test_crates.gd")

const X := 100.0
const FLOOR_Y := float(Crates.FLOOR_Y)
const ACTIONS: Array[StringName] = [&"jump", &"dash", &"grab", &"move_down", &"move_up", &"move_left", &"move_right"]

var tree: SceneTree
var _c: Crates
var _player: Player


## The player on the floor, or `drop` over it on a ledge that ends at x 90, with a piece of `words` words in hand.
func _setup(lines: Array[String], words := 1, drop := 0) -> Array[Word]:
	_c = Crates.new()
	_c.tree = tree
	_c._setup(func(img: Image) -> void:
		img.fill_rect(Rect2i(0, Crates.FLOOR_Y - drop, 90, drop), Fixture.ROCK), Vector2(X, FLOOR_Y - 8))
	_c._rules(lines)
	_player = _c.player
	_player.words = _c.words
	for i in words:
		Objects.add_word(_c.words, [&"DOOR", &"IS"][i % 2], Vector2(240 + 16 * i, 20), &"A")
	await Fixture.frames(tree, 2)
	_player.carried = _c.words.grab(_words()[0], true)
	assert(_player.carried.size() == words, "the piece is linked")
	_player.respawn(Vector2(84 if drop > 0 else X, FLOOR_Y - drop))  # it lays the piece out over the head as well
	await Fixture.frames(tree, 5)
	var out: Array[Word] = []
	out.assign(_words())
	return out


func _words() -> Array:
	return _c.words.tiles().filter(func(t: Node2D) -> bool: return t is Word)


func _clear() -> void:
	for a in ACTIONS:
		Input.action_release(a)
	for child in tree.root.get_children():
		child.free()


func _feet() -> float:
	return _player.position.y + _player.body_size.y / 2.0


## A jump held `hold` ticks, the word thrown down on tick `at`, then `button` pressed over and over; the highest rise
## before the player stands on the word at rest.
func _rise(word: Word, hold: int, at: int, button: StringName, every := 9) -> float:
	var from := _feet()
	var top := from
	for i in 90:
		if i == 0:
			Input.action_press(&"jump")
		elif i == hold:
			Input.action_release(&"jump")
		if i == at:
			Input.action_press(&"move_down")
			Input.action_press(&"grab")
		elif i == at + 2:
			Input.action_release(&"move_down")
			Input.action_release(&"grab")
			if button == &"dash":
				Input.action_press(&"move_up")
		if i > at + 2 and i > hold:
			if (i - at) % every == 0:
				Input.action_press(button)
			elif (i - at) % every == every - 2:
				Input.action_release(button)
		await Fixture.frames(tree, 1)
		if _player.is_on_floor() and _out(word) and word.linear_velocity.length() < 10.0 and i > at + 10:
			break
		top = minf(top, _feet())
	return from - top


func _out(w: Word) -> bool:
	return w.is_inside_tree() and not w.carried


func _no_higher(lines: Array[String], plain: float, words := 1, button := &"jump") -> bool:
	var bad := []
	for hold: int in [2, 9]:
		for at: int in [6, 13, 18, 21, 25]:
			for every: int in [9, 16]:
				var piece := await _setup(lines, words)
				var rise := await _rise(piece[0], hold, at, button, every)
				if rise > plain:
					bad.append([hold, at, every, snappedf(rise, 0.1)])
				_clear()
	if not bad.is_empty():
		print("%s, %d words: higher than %.0f: %s" % [lines, words, plain, bad])
	return bad.is_empty()


func test_no_jump_off_a_thrown_word() -> bool:
	return await _no_higher(["JUMP IS 1", "JUMP NEED GROUND"], 54.0)


func test_no_jump_up_off_a_thrown_word() -> bool:
	return await _no_higher(["JUMP IS 1", "JUMP IS UP", "JUMP NEED GROUND"], 102.0)


func test_no_third_jump_off_a_thrown_word() -> bool:
	return await _no_higher(["JUMP IS 2", "JUMP NEED GROUND"], 105.0)


func test_no_jump_off_a_thrown_piece() -> bool:
	return await _no_higher(["JUMP IS 1", "JUMP NEED GROUND"], 54.0, 2)


## One dash up is spent in the air anyway: the word gives no second one.
func test_no_second_dash_off_a_thrown_word() -> bool:
	var lines: Array[String] = ["JUMP IS 1", "JUMP NEED GROUND", "DASH IS DASH", "DASH IS 1", "DASH NEED GROUND"]
	var ok := true
	for at: int in [13, 18, 21]:
		var word: Word = (await _setup(lines))[0]
		var fired := 0
		var had := _player.dash_state.charges
		for i in 60:
			if i == 0:
				Input.action_press(&"jump")
				Input.action_press(&"move_up")
				Input.action_press(&"dash")
			elif i == 2:
				_free([&"jump", &"dash", &"move_up"])
			if i == at + 10:
				_press([&"move_down", &"grab"])
			elif i == at + 12:
				_free([&"move_down", &"grab"])
			await Fixture.frames(tree, 1)
			if _out(word) and word.flight > 0.0 and _feet() < FLOOR_Y - 1.0:  # they fall past it to the floor
				fired += maxi(_player.dash_state.charges - had, 0)
			had = _player.dash_state.charges
		ok = _c._expect(fired, 0, "dash refills in flight, thrown at %d" % at) and ok
		_clear()
	return ok


func _press(actions: Array) -> void:
	for a: StringName in actions:
		Input.action_press(a)


func _free(actions: Array) -> void:
	for a: StringName in actions:
		Input.action_release(a)


## Off a ledge without having jumped, the word thrown down at the floor below: it doesn't carry the player back up.
func test_a_thrown_word_carries_nobody_up() -> bool:
	var ok := true
	for drop: int in [18, 24, 32]:
		for at: int in range(8, 22, 2):
			await _setup(["JUMP IS 1", "JUMP IS DOWN", "JUMP NEED GROUND"], 1, drop)
			var top := _feet()
			for i in 60:
				if i == 0:
					_press([&"move_right"])
				if i == at:
					_free([&"move_right"])
					_press([&"move_down", &"grab"])
				elif i == at + 2:
					_free([&"move_down", &"grab"])
				await Fixture.frames(tree, 1)
				top = minf(top, _feet())
			ok = _c._expect(FLOOR_Y - drop - top < 1.0, true, "%d up over a ledge of %d, thrown at %d" % [FLOOR_Y - drop - top, drop, at]) and ok
			_clear()
	return ok


## Nor up, thrown up off the head on the way up.
func test_a_word_thrown_up_carries_nobody_up() -> bool:
	var ok := true
	for aim: Array in [[&"move_up"], [&"move_up", &"move_left"], [&"move_up", &"move_right"], [&"move_left"], [&"move_right"]]:
		for walk: StringName in [&"", &"move_right"]:
			for at: int in [3, 6, 9]:
				await _setup(["JUMP IS 1", "JUMP NEED GROUND"])
				var from := _feet()
				var top := from
				for i in 40:
					if i == 0:
						_press([&"jump"])
						if walk:
							_press([walk])
					if i == at:
						if walk:
							_free([walk])
						_press(aim + [&"grab"])
					elif i == at + 2:
						_free(aim + [&"grab"])
					await Fixture.frames(tree, 1)
					top = minf(top, _feet())
				ok = _c._expect(from - top < 54.0, true, "%.1f up, thrown %s at %d, walking %s" % [from - top, aim, at, walk]) and ok
				_clear()
	return ok


## A word thrown up off the head of a player who jumps under it touches the head, which is no rest.
func test_a_word_leaving_the_head_is_in_flight() -> bool:
	await _setup(["JUMP IS 1", "JUMP IS UP", "JUMP NEED GROUND"])
	var word: Word = _words()[0]
	_press([&"move_up", &"grab"])
	await Fixture.frames(tree, 2)
	_free([&"move_up", &"grab"])
	_press([&"jump"])
	await Fixture.frames(tree, 10)
	var ok := _c._expect(word.flight > 0.0, true, "in flight, at %s" % word.linear_velocity)
	_clear()
	return ok


## A word at rest is ground, for one thrown just before as well: a jump on the tick after landing on it goes off.
func test_a_word_at_rest_is_ground() -> bool:
	var ok := true
	for at: int in [6, 13, 20]:
		var word: Word = (await _setup(["JUMP IS 1", "JUMP NEED GROUND"]))[0]
		_press([&"jump"])
		await Fixture.frames(tree, at)
		_press([&"move_down", &"grab"])
		await Fixture.frames(tree, 2)
		_free([&"jump", &"move_down", &"grab"])
		await Fixture.frames(tree, 60)
		ok = _c._expect(word.flight, 0.0, "in flight after a second") and ok
		_player.teleport(word.global_position - Vector2(0, 40))
		_player.velocity = Vector2.ZERO
		for i in 40:
			await Fixture.frames(tree, 1)
			if _player.is_on_floor():
				break
		var from := _feet()
		_press([&"jump"])
		await Fixture.frames(tree, 20)
		ok = _c._expect(from - _feet() > 45.0, true, "jump off it, thrown at %d: %.1f" % [at, from - _feet()]) and ok
		_clear()
	return ok


## However a word is let go of, it is ground in the end, also where it never quite stops: afloat, on a pile, hanging.
func test_every_word_becomes_ground() -> bool:
	var ok := true
	for where: String in ["water", "pile", "float", "up"]:
		var lines: Array[String] = ["JUMP IS 1", "JUMP NEED GROUND"]
		if where == "float":
			lines.append("WORD IS FLOAT")
		elif where == "up":
			lines.append("WORD IS UP")
		var word: Word = (await _setup(lines))[0]
		word.gravity_direction = {"float": Vector2.ZERO, "up": Vector2.UP}.get(where, Vector2.DOWN)  # MatterSystem's job
		word.linear_damping = MatterRules.STILL_DAMPING if where == "float" else 0.0
		if where == "water":
			_c.world.fill_rect(Rect2i(70, Crates.FLOOR_Y - 40, 60, 40), &"water")
		elif where == "pile":
			for i in 3:
				Objects.add_word(_c.words, &"ICE", Vector2(X - 12 + 5 * i, FLOOR_Y - 16 * (i + 1)), &"A")
		_player.respawn(Vector2(X, FLOOR_Y - 60))
		await Fixture.frames(tree, 1)
		_press([&"move_down", &"grab"])
		await Fixture.frames(tree, 3)
		_free([&"move_down", &"grab"])
		ok = _c._expect(_player.carried.is_empty(), true, where + ": let go") and ok
		await Fixture.frames(tree, 125)
		ok = _c._expect(word.flight, 0.0, where + ": in flight after 2 s") and ok
		_clear()
	return ok


## Lying on a word that still flies is no rest, however hard it is pressed into it.
func test_a_word_on_a_flying_word_is_in_flight() -> bool:
	var ok := true
	for speed: float in [125.0, 300.0, 460.0]:
		await _setup(["JUMP IS 1", "JUMP NEED GROUND"])
		var lower := Objects.add_word(_c.words, &"ICE", Vector2(200, 200), &"A")
		var upper := Objects.add_word(_c.words, &"ICE", Vector2(200, 183), &"A")
		lower.gravity_direction = Vector2.ZERO
		lower.flight = 2.0
		upper.flight = 2.0
		var touching := 0
		for i in 20:
			lower.linear_velocity = Vector2(0, -speed)
			await Fixture.frames(tree, 1)
			touching += int(_c.world.body_contacts([upper])[0] & CharacterSystem.FLOOR != 0)
		ok = _c._expect(touching > 10, true, "%d fast: it lay on it for %d of 20 ticks" % [speed, touching]) and ok
		ok = _c._expect(upper.flight > 0.0, true, "%d fast: in flight on a flying word" % speed) and ok
		_clear()
	return ok


## Two words that land one on the other don't keep each other in flight.
func test_a_landed_pile_is_ground() -> bool:
	await _setup(["JUMP IS 1", "JUMP NEED GROUND"])
	var pile: Array[Word] = []
	for i in 2:
		pile.append(Objects.add_word(_c.words, &"ICE", Vector2(200 + 3 * i, FLOOR_Y - 40 - 17 * i), &"A"))
		pile[i].flight = 2.0
	await Fixture.frames(tree, 40)
	return (_c._expect(pile[0].global_position.y - pile[1].global_position.y > 15.0, true, "one on the other")
		and _c._expect(pile.map(func(w: Word) -> float: return w.flight), [0.0, 0.0], "in flight after 40 ticks"))


## On the floor, a crate or a word at rest, another word in flight takes nothing away.
func test_ground_under_the_thrower_stays() -> bool:
	var ok := true
	for on: String in ["floor", "crate", "word"]:
		var word: Word = (await _setup(["JUMP IS 1", "JUMP NEED GROUND"]))[0]
		if on == "crate":
			_c._crate(int(X) - 12, Crates.FLOOR_Y - 16, Vector2i(24, 16))
		elif on == "word":
			Objects.add_word(_c.words, &"ICE", Vector2(X - 8, FLOOR_Y - 16), &"A")
		if on != "floor":
			_player.respawn(Vector2(X, FLOOR_Y - 17))
		await Fixture.frames(tree, 20)
		_press([&"move_up", &"grab"])
		await Fixture.frames(tree, 2)
		_free([&"move_up", &"grab"])
		var ground := 0
		for i in 20:
			await Fixture.frames(tree, 1)
			ground += int(&"GROUND" in _player.touching() and word.flight > 0.0)
		ok = _c._expect(ground, 20, "ticks on the %s with the word in flight" % on) and ok
		_clear()
	return ok


## Under GRAVITY IS UP and LEFT too: thrown towards the floor there, the word refills nothing while it flies.
func test_turned_gravity() -> bool:
	var ok := true
	for g: Array in [["UP", Vector2.UP, Vector2(100, 28), &"move_up"], ["LEFT", Vector2.LEFT, Vector2(28, 100), &"move_left"]]:
		var refills := 0
		var met := 0
		for height: float in [20.0, 24.0, 28.0]:
			for speed: float in [0.0, 60.0, 120.0]:  # away from the floor
				var word: Word = (await _setup(["JUMP IS 1", "JUMP NEED GROUND"]))[0]
				_player.rules = Fixture.table(["GRAVITY IS " + g[0], "JUMP IS 1", "JUMP NEED GROUND"])
				word.gravity_direction = g[1]
				_c.world.fill_rect(Rect2i(0, 0, Crates.W, 20) if g[0] == "UP" else Rect2i(0, 0, 20, Crates.H), &"rock")
				_player.teleport(g[2] - g[1] * 60.0)
				await Fixture.frames(tree, 3)
				_player.teleport(g[2] - g[1] * height)
				_player.velocity = -g[1] * speed
				_player.jump_state.charges = 0
				_press([g[3], &"grab"])
				for i in 40:
					await Fixture.frames(tree, 1)
					if i == 2:
						_free([g[3], &"grab"])
					if (g[2] - _player.position).dot(g[1]) < 3.0:
						break  # landed beside it
					if _out(word) and word.flight > 0.0:
						met += int(_player.position.distance_to(word.global_position) < 16.0)
						refills += _player.jump_state.charges
				_clear()
		ok = _c._expect(refills, 0, "charges on a word in flight, GRAVITY IS " + g[0]) and ok
		ok = _c._expect(met > 0, true, "the player met the word, GRAVITY IS " + g[0]) and ok
	return ok


## A one-way grate is ground as well, whatever word is let go of on it.
func test_grate_beside_a_flying_word_is_ground() -> bool:
	var word: Word = (await _setup(["JUMP IS 1", "JUMP NEED GROUND"]))[0]
	_c.world.add_static_box(Rect2i(60, Crates.FLOOR_Y - 60, 100, 4), Vector2i.UP)
	_player.respawn(Vector2(X, FLOOR_Y - 60))
	await Fixture.frames(tree, 10)
	var ok := _c._expect(&"GROUND" in _player.touching(), true, "ground on the grate")
	_press([&"move_down", &"grab"])
	await Fixture.frames(tree, 2)
	_free([&"move_down", &"grab"])
	for i in 10:
		await Fixture.frames(tree, 1)
		ok = _c._expect(&"GROUND" in _player.touching(), true, "ground on the grate, %d ticks after" % i) and ok
	return _c._expect(_out(word), true, "let go") and ok


## Jumping up past a word at rest or a crate that lies beside: its top corner is brushed, not stood on.
func test_a_corner_passed_is_no_ground() -> bool:
	var ok := true
	for beside: String in ["word", "crate"]:
		for off: float in [11.5, 12.0, 13.0]:
			for every: int in [7, 9, 12]:
				await _setup(["JUMP IS 1", "JUMP NEED GROUND"])
				if beside == "word":
					Objects.add_word(_c.words, &"ICE", Vector2(X + off - 8, FLOOR_Y - 16), &"A")
				else:
					_c._crate(int(X + off - 8), Crates.FLOOR_Y - 16)
				await Fixture.frames(tree, 20)
				var from := _feet()
				var top := from
				for i in 34:
					if i % every == 0:
						_press([&"jump"])
						if i == 0:
							_press([&"move_right"])
					elif i % every == every - 2:
						_free([&"jump"])
					await Fixture.frames(tree, 1)
					if i > 8 and _player.velocity.y >= 0.0:
						break  # over: from here it may land on it
					top = minf(top, _feet())
				ok = _c._expect(from - top < 54.0, true, "%.1f up past a %s at %.1f" % [from - top, beside, off]) and ok
				_clear()
	return ok


## A word that rises, as under WORD IS UP, carries the player and can be jumped off.
func test_a_rising_word_is_ground() -> bool:
	await _setup(["JUMP IS 1", "JUMP NEED GROUND"])
	var word := Objects.add_word(_c.words, &"ICE", Vector2(X - 8, FLOOR_Y - 60), &"A")
	word.gravity_direction = Vector2.ZERO
	_player.respawn(Vector2(X, FLOOR_Y - 61))
	var ground := 0
	for i in 30:
		word.linear_velocity = Vector2(0, -125)
		await Fixture.frames(tree, 1)
		ground += int(&"GROUND" in _player.touching())
	return _c._expect(ground > 24, true, "ground on %d of 30 ticks" % ground)
