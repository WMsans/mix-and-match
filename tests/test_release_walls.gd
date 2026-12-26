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
	ws = WordSystem.new()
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


## The player stands with the feet at `feet` facing right, `piece` in hand with its word `first` over the head,
## and lets go while holding `keys`.
func _let_go(piece: Array[Word], feet: Vector2, keys: Array, first := 0) -> void:
	if player.carried.is_empty():
		player.carried = ws.grab(piece[first], true)
	player.respawn(feet)
	player.facing = 1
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
	return _out(piece[0]) and piece[0].global_position.y > SHELF.end.y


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
	var held := player.carried
	player.carried = []
	return ws.release(held, player.position, Vector2.ZERO) and _out(piece[0]) and _out(piece[1])
