extends RefCounted

const Objects := preload("res://tests/object_fixture.gd")
const T := preload("res://tests/world_fixture.gd")

var tree: SceneTree


func _m(lines: Array[String]) -> MatterRules:
	return MatterRules.build(T.table(lines))


func test_net_examples() -> bool:
	var g := "GRAVITY IS DOWN"
	return (_m([g, "WATER IS UP"]).direction_of(&"water") == Vector2i.ZERO
		and _m([g, "WATER IS UP", "WATER IS UP"]).direction_of(&"water") == Vector2i(0, -1)
		and _m([g, "SAND IS LEFT"]).direction_of(&"sand") == Vector2i(-1, 1)
		and _m([g, g]).direction_of(&"sand") == Vector2i(0, 1)
		and _m([g, "WATER IS FLOAT"]).direction_of(&"water") == Vector2i.ZERO)


func test_no_gravity_still() -> bool:
	var m := _m([])
	return (m.direction_of(&"sand") == Vector2i.ZERO and m.direction_of(&"water") == Vector2i.ZERO
		and m.direction_of(&"steam") == Vector2i.ZERO and m.gravity == Vector2i.ZERO
		and m.materials[&"sand"].direction == Vector2i.ZERO)


func test_gases_opposite() -> bool:
	var m := _m(["GRAVITY IS LEFT"])
	return (m.direction_of(&"steam") == Vector2i(1, 0) and m.materials[&"fire"].direction == Vector2i(1, 0)
		and m.gravity == Vector2i(-1, 0) and not m.materials[&"smoke"].get("solid", false))


func test_solids_never_move() -> bool:
	var m := _m(["GRAVITY IS DOWN", "ICE IS LEFT"])
	return (m.direction_of(&"ice") == Vector2i.ZERO and not m.materials[&"ice"].has("direction")
		and not m.materials[&"rock"].has("direction") and m.direction_of(&"nothing") == Vector2i.ZERO)


func test_switches() -> bool:
	var m := _m(["SAND IS SOLID", "ROCK IS NOT SOLID", "ROCK IS WEAK"])
	var plain := _m([])
	return (m.materials[&"sand"].solid and not m.materials[&"sand"].not_solid
		and m.materials[&"rock"].not_solid and m.materials[&"rock"].weak
		and not plain.materials[&"rock"].weak and not plain.materials[&"sand"].solid)


func test_hot_cold() -> bool:
	var m := _m(["WOOD IS HOT", "WATER IS COLD"])
	var both := _m(["WATER IS HOT", "WATER IS COLD"])
	return (m.materials[&"wood"].hold_temperature == MatterRules.HOT_TEMP
		and m.materials[&"water"].hold_temperature == MatterRules.COLD_TEMP
		and not both.materials[&"water"].has("hold_temperature")
		and not m.materials[&"sand"].has("hold_temperature"))


func test_not_hot_unfixes_lava() -> bool:
	return (_m(["LAVA IS NOT HOT"]).materials[&"lava"].unfix
		and not _m(["WOOD IS NOT HOT"]).materials[&"wood"].unfix
		and not _m([]).materials[&"lava"].unfix)


func test_transform_and_protection() -> bool:
	var m := _m(["ROCK IS SAND"])
	var protected := _m(["ROCK IS SAND", "ROCK IS ROCK"])
	return (m.materials[&"rock"].into == [&"sand"] and protected.materials[&"rock"].into.is_empty()
		and _m(["ROCK IS ROCK"]).materials[&"rock"].into.is_empty())


func test_has() -> bool:
	var m := _m(["ICE HAS LAVA"])
	return m.materials[&"ice"].leaves == [&"lava"] and m.leaves_of(&"ice") == [&"lava"] and m.leaves_of(&"sand").is_empty()


func test_diggable() -> bool:
	var weak := _m(["ROCK IS WEAK", "SAND IS NOT WEAK"])
	var plain := _m([])
	return (plain.diggable(&"sand", true) and not plain.diggable(&"rock", false) and plain.diggable(&"ice", false)
		and weak.diggable(&"rock", false) and not weak.diggable(&"sand", true))


func test_word_direction() -> bool:
	var g := "GRAVITY IS DOWN"
	return (_m([g, "WORD IS FLOAT"]).word_direction == Vector2i.ZERO
		and _m([g, "WORD IS FLOAT", "WORD IS UP"]).word_direction == Vector2i(0, -1)
		and _m([g]).word_direction == Vector2i(0, 1)
		and _m([g, "WORD IS HOT", "WORD IS NOT SOLID"]).word_hot
		and _m(["WORD IS HOT", "WORD IS NOT SOLID"]).word_not_solid
		and not _m(["WORD IS HOT", "WORD IS COLD"]).word_hot and _m(["WORD IS COLD"]).word_cold)


# --- live: MatterSystem on a world with words ---------------------------------------------------

## 256x128 world, rock floor rows 100-127 plus optional `paint`, a WordSystem and a MatterSystem.
func _live(paint: Callable = Callable()) -> MatterSystem:
	var img := T.image(256, 128)
	img.fill_rect(Rect2i(0, 100, 256, 28), T.ROCK)
	if paint.is_valid():
		paint.call(img)
	var follow := Node2D.new()
	follow.position = Vector2(128, 64)
	var ws := WordSystem.new()
	ws.world = T.make(tree, img, follow)
	tree.root.add_child(ws)
	var ms := MatterSystem.new()
	ms.world = ws.world
	ms.words = ws
	tree.root.add_child(ms)
	ws.rules_changed.connect(ms.apply)
	return ms


func _count(world: PixelWorld, rect: Rect2i, mat: StringName) -> int:
	var n := 0
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if world.get_material_at(Vector2i(x, y)) == mat:
				n += 1
	return n


## Fixed words forming each line, from `top_left`, one line per 10 rows.
func _sentences(ws: WordSystem, lines: Array[String], top_left: Vector2) -> void:
	for i in lines.size():
		var at := top_left + Vector2(0, i * 10)
		for w in lines[i].split(" "):
			Objects.add_fixed(ws, StringName(w), at)
			at.x += 17


func test_system_applies_world_rules() -> bool:
	var ms := _live()
	_sentences(ms.words, ["GRAVITY IS DOWN", "SAND IS LEFT"], Vector2(10, 10))
	ms.world.fill_rect(Rect2i(200, 50, 2, 2), &"sand")
	await T.frames(tree, 60)
	var left := 0
	var right := 0
	for y in 100:
		for x in 256:
			if ms.world.get_material_at(Vector2i(x, y)) == &"sand":
				if x < 195:
					left += 1
				elif x > 205:
					right += 1
	return ms.matter.direction_of(&"sand") == Vector2i(-1, 1) and left == 4 and right == 0


func test_word_float_hangs() -> bool:
	var ms := _live()
	var w := Objects.add_word(ms.words, &"JUMP", Vector2(100, 30), &"r")
	ms.apply(T.table(["GRAVITY IS DOWN", "WORD IS FLOAT"]))
	await T.frames(tree, 5)
	var start := w.global_position
	await T.frames(tree, 60)
	return w.global_position.distance_to(start) < 2.0


func _throw(ms: MatterSystem, w: Word, velocity: Vector2) -> void:
	var at := w.global_position  # once grabbed it is out of the tree and has none
	ms.words.release(ms.words.grab(w, false), at, velocity)


func test_word_thrown_float_coasts() -> bool:
	var ms := _live()
	var w := Objects.add_word(ms.words, &"JUMP", Vector2(4, 30), &"r")
	ms.apply(T.table(["GRAVITY IS DOWN", "WORD IS FLOAT"]))
	await T.frames(tree, 5)
	var start := w.global_position
	_throw(ms, w, Vector2(T.THROW_SPEED, 0))
	await T.frames(tree, 400)
	var d := w.global_position.x - start.x
	return d >= 120.0 and d <= 160.0 and absf(w.global_position.y - start.y) < 2.0


func test_word_hot_lights_wood() -> bool:
	var ms := _live(func(img: Image) -> void: img.fill_rect(Rect2i(80, 100, 60, 10), T.WOOD))
	Objects.add_word(ms.words, &"JUMP", Vector2(100, 90), &"r")
	ms.apply(T.table(["GRAVITY IS DOWN", "WORD IS HOT"]))
	for i in 120:
		await tree.physics_frame
		if _count(ms.world, Rect2i(60, 60, 100, 60), &"fire") > 0:
			return true
	return false


func _wall(img: Image) -> void:
	img.fill_rect(Rect2i(90, 0, 30, 100), T.ROCK)


func test_thrown_word_crumbles_weak() -> bool:
	var ms := _live(_wall)
	var w := Objects.add_word(ms.words, &"JUMP", Vector2(20, 60), &"r")
	ms.apply(T.table(["ROCK IS WEAK"]))
	await T.frames(tree, 5)
	var zone := Rect2i(84, 40, 40, 40)
	var before := _count(ms.world, zone, &"rock")
	_throw(ms, w, Vector2(T.THROW_SPEED, 0))
	await T.frames(tree, 60)
	return before - _count(ms.world, zone, &"rock") > 20


## A word set down falls only a few cells: below the impact speed, WEAK rock stays.
func test_set_down_word_no_crumble() -> bool:
	var ms := _live()
	var w := Objects.add_word(ms.words, &"JUMP", Vector2(100, 88), &"r")
	ms.apply(T.table(["GRAVITY IS DOWN", "ROCK IS WEAK"]))
	await T.frames(tree, 5)
	var zone := Rect2i(0, 100, 256, 28)
	var before := _count(ms.world, zone, &"rock")
	_throw(ms, w, Vector2.ZERO)
	await T.frames(tree, 60)
	return w.global_position.y > 90 and _count(ms.world, zone, &"rock") == before


## The spec's impact is a thrown or falling word: one falling 40 cells onto WEAK rock crumbles it.
func test_falling_word_crumbles_weak() -> bool:
	var ms := _live()
	Objects.add_word(ms.words, &"JUMP", Vector2(100, 52), &"r")
	var zone := Rect2i(0, 100, 256, 28)
	var before := _count(ms.world, zone, &"rock")
	ms.apply(T.table(["GRAVITY IS DOWN", "ROCK IS WEAK"]))
	await T.frames(tree, 60)
	return before - _count(ms.world, zone, &"rock") > 20
