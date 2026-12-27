extends RefCounted
# A released word comes to rest on the player's side of a thin wall, floor, grate or crate, never beyond it.

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/world_fixture.gd")

const FLOOR_Y := 100
## A wall 4 thick at the player's right, from the top of the world to the floor.
const WALL := Rect2i(200, 0, 4, FLOOR_Y)
## A shelf 4 thick with 36 of air under it.
const SHELF := Rect2i(0, 60, 256, 4)
## How far the player's side stands from the wall.
const GAPS: Array[float] = [0.0, 0.4, 3.0, 6.0, 10.0]
## Every way to let go: the keys held with grab.
const WAYS: Array = [[&"move_down"], [], [&"move_right"], [&"move_down", &"move_right"], [&"move_up", &"move_right"],
		[&"move_up"], [&"move_down", &"move_left"]]

## Counts the searches for a spot.
class Counting extends WordSystem:
	var searches := 0

	func free_spot(offsets: Array, centre: Vector2, hands := Rect2(), crates: Array[Rect2i] = [],
			apart := false) -> Vector2:
		searches += 1
		return super(offsets, centre, hands, crates, apart)

var tree: SceneTree
var world: PixelWorld
var ws: WordSystem
var player: Player


## A 256x128 world with a rock floor from FLOOR_Y and `rocks`, a player and a WordSystem.
func _setup(rocks: Array[Rect2i] = []) -> void:
	var img := Fixture.image(256, 128)
	img.fill_rect(Rect2i(0, FLOOR_Y, 256, 128 - FLOOR_Y), Fixture.ROCK)
	for r in rocks:
		img.fill_rect(r, Fixture.ROCK)
	player = Fixture.player()
	player.position = Vector2(100, FLOOR_Y - 8)
	world = Fixture.make(tree, img, player)
	player.rules = Fixture.table(["GRAVITY IS DOWN"])
	ws = Counting.new()
	ws.world = world
	tree.root.add_child(ws)
	player.words = ws


## Loose words in a row or a column, linked, far from the wall: a piece to put in hand.
func _piece(texts: Array[StringName], step := Vector2(16, 0)) -> Array[Word]:
	var out: Array[Word] = []
	for i in texts.size():
		out.append(Objects.add_word(ws, texts[i], Vector2(20, 8) + step * i, &"r"))
	await Fixture.frames(tree, 2)
	return out


## The player stands with the feet at `feet` (facing right), `piece` in hand with its word `first` over the head,
## and lets go while holding `keys`.
func _let_go(piece: Array[Word], feet: Vector2, keys: Array, first := 0, facing := 1) -> void:
	if player.carried.is_empty():
		player.carried = ws.grab(piece[first], true)
	player.respawn(feet)
	player.facing = facing
	await Fixture.frames(tree, 1)
	for k: StringName in keys + [&"grab"]:
		Input.action_press(k)
	await Fixture.frames(tree, 2)
	for k: StringName in keys + [&"grab"]:
		Input.action_release(k)


func _out(w: Word) -> bool:
	return w.is_inside_tree() and not w.carried


## Lets go in every way at every gap from WALL; the ways a word ended up beyond it, [] when none did.
func _through_wall(piece: Array[Word], first := 0) -> Array:
	var bad := []
	for gap in GAPS:
		for keys: Array in WAYS:
			await _let_go(piece, Vector2(WALL.position.x - 4 - gap, FLOOR_Y), keys, first)
			for i in 2:
				if piece.any(func(w: Word) -> bool: return _out(w) and w.global_position.x > WALL.position.x):
					bad.append([gap, keys])
				await Fixture.frames(tree, 15)
			if not player.carried.is_empty():
				bad.append(["kept", gap, keys])  # there is always room on this side
	if not bad.is_empty():
		print("beyond the wall: ", bad)
	return bad


## The same over SHELF: standing on it and falling onto it, at its middle.
func _through_shelf(piece: Array[Word], first := 0) -> Array:
	var bad := []
	for height: float in [0.0, 1.0, 4.0, 9.0, 15.0]:
		for keys: Array in WAYS:
			await _let_go(piece, Vector2(100, SHELF.position.y - height), keys, first)
			for i in 2:
				if piece.any(func(w: Word) -> bool: return _out(w) and w.global_position.y > SHELF.position.y):
					bad.append([height, keys])
				await Fixture.frames(tree, 15)
	if not bad.is_empty():
		print("under the shelf: ", bad)
	return bad


func test_rock_wall() -> bool:
	_setup([WALL])
	return (await _through_wall(await _piece([&"UP"]))).is_empty()


func test_grate_wall() -> bool:
	_setup()
	world.add_static_box(WALL, Vector2i.ZERO)
	return (await _through_wall(await _piece([&"UP"]))).is_empty()


func test_rock_shelf() -> bool:
	_setup([SHELF])
	return (await _through_shelf(await _piece([&"UP"]))).is_empty()


func test_grate_shelf() -> bool:
	_setup()
	world.add_static_box(SHELF, Vector2i.ZERO)
	return (await _through_shelf(await _piece([&"UP"]))).is_empty()


## Rows held by either end and a column, at a wall and over a shelf of grate.
func test_pieces() -> bool:
	_setup()
	world.add_static_box(WALL, Vector2i.ZERO)
	var row := await _piece([&"JUMP", &"IS"])
	var ok := (await _through_wall(row, 0)).is_empty()
	ok = (await _through_wall(row, 1)).is_empty() and ok
	_clear()
	_setup()
	world.add_static_box(WALL, Vector2i.ZERO)
	ok = (await _through_wall(await _piece([&"JUMP", &"IS", &"2"]))).is_empty() and ok
	_clear()
	_setup()
	world.add_static_box(SHELF, Vector2i.ZERO)
	ok = (await _through_shelf(await _piece([&"JUMP", &"IS"]), 1)).is_empty() and ok
	_clear()
	_setup()
	world.add_static_box(SHELF, Vector2i.ZERO)
	return (await _through_shelf(await _piece([&"JUMP", &"IS"], Vector2(0, 16)))).is_empty() and ok


func _clear() -> void:
	for child: Node in tree.root.get_children():
		child.free()


## A `drop` grate over the head stops a word going up, and lets one thrown down fall through.
func test_one_way_grate() -> bool:
	_setup()
	world.add_static_box(SHELF, Vector2i(0, 1))
	var piece := await _piece([&"UP"])
	for head: float in [0.0, 2.0, 8.0, 13.0]:  # below the grate
		for keys: Array in [[&"move_up"], [], [&"move_up", &"move_right"], [&"move_down"]]:
			await _let_go(piece, Vector2(100, SHELF.end.y + head + 16), keys)
			for i in 25:
				if _out(piece[0]) and piece[0].global_position.y < SHELF.end.y:
					print("up through the grate: ", [head, keys])
					return false
				await Fixture.frames(tree, 1)
	await _let_go(piece, Vector2(100, SHELF.position.y - 4), [&"move_down"])
	await Fixture.frames(tree, 30)
	if not _out(piece[0]) or piece[0].global_position.y < SHELF.end.y:
		return false
	return await _one_way_beside_rock()


## The same with rock beside the player's head and the grate right above it: a step, and a shelf 1 thick.
func _one_way_beside_rock() -> bool:
	var bad := []
	for top: int in [84, 86, 90]:
		for height: int in [FLOOR_Y - top, 1]:
			for keys: Array in [[], [&"move_right"], [&"move_up"], [&"move_up", &"move_right"]]:
				_clear()
				_setup([Rect2i(104, top, 100, height)])
				world.add_static_box(Rect2i(0, 80, 256, 4), Vector2i(0, 1))
				var piece := await _piece([&"UP"])
				await _let_go(piece, Vector2(100, FLOOR_Y), keys)
				for i in 15:
					if _out(piece[0]) and piece[0].global_position.y < 82.0:
						bad.append([top, height, keys])
						break
					await Fixture.frames(tree, 1)
	if not bad.is_empty():
		print("up beside rock: ", bad)
	return bad.is_empty()


## A crate flush with the player is as good as a wall, unless words don't meet it.
func test_crate() -> bool:
	_setup()
	var objects := ObjectSystem.new()
	objects.world = world
	objects.words = ws
	tree.root.add_child(objects)
	player.objects = objects
	var crate := Objects.add_crate(objects, Rect2i(140, FLOOR_Y - 40, 6, 40), &"wood", &"r")
	var piece := await _piece([&"UP"])
	await Fixture.frames(tree, 20)
	for keys: Array in WAYS:
		await _let_go(piece, Vector2(crate.rect().position.x - 4, FLOOR_Y), keys)
		if not _out(piece[0]) or piece[0].global_position.x > crate.rect().position.x:
			print("into or past the crate: ", keys, piece[0].global_position)
			return false
		await Fixture.frames(tree, 20)
	return true


## Where nothing is in the way a word starts exactly where it always did.
func test_open_spots() -> bool:
	_setup()
	var piece := await _piece([&"UP"])
	var size := Vector2(8, 16)
	for c: Array in [[Vector2(12, 0)], [Vector2(-12, 0)], [Vector2(0, -16)], [Vector2(0, 16)], [Vector2(12, 16)], [Vector2(-12, 16)]]:
		var at := Vector2(100.3, 50.6)
		ws.grab(piece[0], false)
		if not ws.release(piece, at + c[0], Vector2.ZERO, Rect2(at - size / 2.0, size)) or piece[0].global_position != at + c[0]:
			return false
	return true


## A column on open floor has to be lifted by up to its height, and still starts beside the player on the facing side,
## not inside, where it would push. Not here: 3 words held by the top one thrown down-diagonally, 48 cells into the
## floor, farther than FREE_SEARCH.
func test_columns_start_beside() -> bool:
	var bad := []
	for held: Array in [[[&"JUMP", &"IS"], 0], [[&"JUMP", &"IS"], 1], [[&"JUMP", &"IS", &"2"], 0], [[&"JUMP", &"IS", &"2"], 1]]:
		var texts: Array[StringName] = []
		texts.assign(held[0])
		for facing: int in [1, -1]:
			for keys: Array in [[&"move_down"], [&"move_down", &"move_right" if facing > 0 else &"move_left"]]:
				if texts.size() == 3 and held[1] == 0 and keys.size() == 2:
					continue
				_clear()
				_setup()
				var piece := await _piece(texts, Vector2(0, 16))
				await _let_go(piece, Vector2(100, FLOOR_Y), keys, held[1], facing)
				var beside := piece.all(func(w: Word) -> bool: return _out(w) and (w.global_position.x - 100.0) * facing > 11.0)
				await Fixture.frames(tree, 10)
				# a throw's keys walk the player too, after the word
				if not beside or (keys.size() == 1 and absf(player.position.x - 100.0) > 0.5):
					bad.append([texts.size(), held[1], facing, keys, player.position.x])
	if not bad.is_empty():
		print("not beside: ", bad)
	return bad.is_empty()


## Down-right at the edge of a ledge still drops the word over the edge, past the lip under the player's toes.
func test_ledge() -> bool:
	_setup([Rect2i(0, 60, 104, 40)])
	var piece := await _piece([&"UP"])
	await _let_go(piece, Vector2(98, 60), [&"move_down", &"move_right"])
	await Fixture.frames(tree, 30)
	return _out(piece[0]) and piece[0].global_position.x > 104.0 and piece[0].global_position.y > 60.0


## In a tunnel as high as a word, or a shaft as wide, the word comes out beside the player's middle.
func test_tight_tunnel() -> bool:
	_setup([Rect2i(0, 20, 256, FLOOR_Y - 36)])
	var piece := await _piece([&"UP"], Vector2.ZERO)
	for x: float in [100.0, 101.5]:
		for keys: Array in WAYS:
			await _let_go(piece, Vector2(x, FLOOR_Y), keys)
			if not _out(piece[0]) or absf(piece[0].global_position.y - (FLOOR_Y - 8)) > 1.0:
				print("tunnel: ", keys)
				return false
			await Fixture.frames(tree, 5)
	_clear()
	_setup([Rect2i(60, 20, 40, 80), Rect2i(116, 20, 40, 80)])
	piece = await _piece([&"UP"], Vector2.ZERO)
	for x: float in [104.0, 107.3, 112.0]:
		await _let_go(piece, Vector2(x, FLOOR_Y), [&"move_up"])
		if not _out(piece[0]) or absf(piece[0].global_position.x - 108.0) > 1.0:
			print("shaft: ", x)
			return false
		await Fixture.frames(tree, 30)
	return true


## In a shaft too narrow for a word nothing is let go: it stays in hand, whole, and a death still sends it home.
func test_no_room_keeps_it() -> bool:
	_setup([Rect2i(60, 0, 41, 100), Rect2i(115, 0, 41, 100)])
	var piece := await _piece([&"JUMP", &"IS"])
	for keys: Array in WAYS:
		await _let_go(piece, Vector2(108, FLOOR_Y), keys)
		if player.carried != piece or player._layout.size() != 2:
			print("let go: ", keys)
			return false
	# down and grab seen on the same tick ask to set it down twice, and search once
	player.respawn(Vector2(108, FLOOR_Y))
	await Fixture.frames(tree, 5)
	ws.set(&"searches", 0)
	Input.action_press(&"grab")  # "just pressed" from the next tick
	await Fixture.frames(tree, 1)
	Input.action_press(&"move_down")
	await Fixture.frames(tree, 2)
	Input.action_release(&"grab")
	Input.action_release(&"move_down")
	if ws.get(&"searches") != 1:
		print("searches: ", ws.get(&"searches"))
		return false
	var held := player.carried
	player.carried = []
	return ws.release(held, player.position, Vector2.ZERO) and _out(piece[0]) and _out(piece[1])


## Sand is no wall: under a thin layer of it and in a falling column of it a word is let go.
func test_sand() -> bool:
	var ok := true
	for keys: Array in [[&"move_down"], [], [&"move_up"], [&"move_down", &"move_right"]]:
		for sand: Array in [[6, 0], [0, 12], [0, 30]]:  # a layer over the head, the width of a falling column
			for wait: int in ([1] if sand[0] else [25, 40, 55]):
				_setup()
				if sand[1]:
					world.fill_rect(Rect2i(100 - sand[1] / 2, 0, sand[1], 60), &"sand")
				var piece := await _piece([&"UP"])
				player.carried = ws.grab(piece[0], true)
				player.respawn(Vector2(100, FLOOR_Y))
				await Fixture.frames(tree, wait)
				if sand[0]:
					world.fill_rect(Rect2i(80, 84 - sand[0], 40, sand[0]), &"sand")
				for k: StringName in keys + [&"grab"]:
					Input.action_press(k)
				await Fixture.frames(tree, 2)
				for k: StringName in keys + [&"grab"]:
					Input.action_release(k)
				if not _out(piece[0]):
					print("kept in sand: ", [sand, wait, keys])
					ok = false
				_clear()
	return ok


## Sand held SOLID by a rule is a wall again, as it is for the player.
func test_solid_sand() -> bool:
	_setup()
	world.set_matter_rules(MatterRules.build(Fixture.table(["SAND IS SOLID"])).materials)
	world.fill_rect(WALL, &"sand")
	return (await _through_wall(await _piece([&"UP"]))).is_empty()


## How far the player rises above `feet`, where they let go of `piece` while holding `keys`.
func _lift(piece: Array[Word], feet: Vector2, keys: Array) -> float:
	await _let_go(piece, feet, keys)
	var rise := 0.0
	for i in 40:
		rise = maxf(rise, feet.y - player.position.y - player.body_size.y / 2.0)
		await Fixture.frames(tree, 1)
	return rise


## In the air, too near the floor for a word underfoot: thrown down, it goes beside the player and doesn't throw
## them up as it hops off the floor. (The player falls 3 before the word is let go.)
func test_throw_down_near_floor_lifts_nobody() -> bool:
	_setup([WALL])
	var piece := await _piece([&"UP"])
	var bad := []
	for gap: float in [0.0, 1.0, 6.0, 60.0]:
		for height: float in [5.0, 7.0, 9.0, 12.0, 15.0]:
			for keys: Array in [[&"move_down"], [&"move_down", &"move_right"], [&"move_down", &"move_left"]]:
				var rise := await _lift(piece, Vector2(WALL.position.x - 4 - gap, FLOOR_Y - height), keys)
				if rise > 0.0 or not player.carried.is_empty():
					bad.append([gap, height, keys, rise])
	if not bad.is_empty():
		print("lifted: ", bad)
	return bad.is_empty()


## Standing near a wall, down and towards it: the word goes behind the player, and isn't thrown at them.
func test_throw_down_at_wall_lifts_nobody() -> bool:
	_setup([WALL])
	var piece := await _piece([&"UP"])
	var bad := []
	for gap: float in [0.0, 0.5, 1.0, 2.0, 3.0]:
		var rise := await _lift(piece, Vector2(WALL.position.x - 4 - gap, FLOOR_Y), [&"move_down", &"move_right"])
		if rise > 1.0 or not player.carried.is_empty():
			bad.append([gap, rise])
	if not bad.is_empty():
		print("lifted at the wall: ", bad)
	return bad.is_empty()


## With room below, a word thrown down still starts right under the feet and flies down.
func test_throw_down_with_room() -> bool:
	_setup()
	var piece := await _piece([&"UP"])
	await _let_go(piece, Vector2(100, FLOOR_Y - 60), [&"move_down"])
	var d := piece[0].global_position - player.position
	await Fixture.frames(tree, 1)
	return _out(piece[0]) and absf(d.x) < 1.0 and d.y > 14.0 and piece[0].linear_velocity.y > 400.0
