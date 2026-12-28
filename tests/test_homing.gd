extends RefCounted
# Lost words (in lava, deep water, buried, out of the world) fade out and come back at their home.

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/world_fixture.gd")

const W := 320
const H := 256
const FLOOR_Y := 232
## Home of the test words: resting on the floor, top-left.
const HOME := Vector2(40, FLOOR_Y - 16)
const HOME_CENTRE := Vector2(48, FLOOR_Y - 8)

var tree: SceneTree
var world: PixelWorld
var words: WordSystem
var homing: Homing


## W x H arena with a rock floor from FLOOR_Y down; `paint` draws more onto the image.
func _setup(paint: Callable = Callable()) -> void:
	var img := Fixture.image(W, H)
	img.fill_rect(Rect2i(0, FLOOR_Y, W, H - FLOOR_Y), Fixture.ROCK)
	if paint.is_valid():
		paint.call(img)
	world = Fixture.make(tree, img, Node2D.new())
	words = WordSystem.new()
	words.world = world
	tree.root.add_child(words)
	homing = Homing.new()
	homing.world = world
	homing.words = words
	homing.world_rect = Rect2i(0, 0, W, H)
	tree.root.add_child(homing)


## A word at `top_left` whose home is HOME.
func _word(text: StringName, top_left: Vector2) -> Word:
	var w := Objects.add_word(words, text, top_left, &"A")
	w.home_pos = Vector2i(HOME)
	return w


func _home(w: Word) -> bool:
	return w.global_position.distance_to(HOME_CENTRE) < 3.0


## A rock-walled pool of `material`, `depth` deep, x 100..180 on the floor.
func _pool(img: Image, material: Color, depth: int) -> void:
	img.fill_rect(Rect2i(96, FLOOR_Y - depth - 40, 4, depth + 40), Fixture.ROCK)
	img.fill_rect(Rect2i(180, FLOOR_Y - depth - 40, 4, depth + 40), Fixture.ROCK)
	img.fill_rect(Rect2i(100, FLOOR_Y - depth, 80, depth), material)


func test_lava_homes_now() -> bool:
	_setup(func(img: Image) -> void: _pool(img, Fixture.LAVA, 32))
	var w := _word(&"UP", Vector2(130, FLOOR_Y - 32 - 16))
	await Fixture.frames(tree, 30)
	return _home(w)


func test_deep_water_homes_after_two_seconds() -> bool:
	_setup(func(img: Image) -> void: _pool(img, Fixture.WATER, 56))
	var w := _word(&"UP", Vector2(130, FLOOR_Y - 16))
	await Fixture.frames(tree, 90)  # 1.5 s
	var early := _home(w)
	await Fixture.frames(tree, 66)  # 2.6 s
	return not early and _home(w)


func test_shallow_water_stays() -> bool:
	_setup(func(img: Image) -> void: _pool(img, Fixture.WATER, 16))
	var w := _word(&"UP", Vector2(130, FLOOR_Y - 16))
	await Fixture.frames(tree, 240)
	return not _home(w) and w.global_position.distance_to(Vector2(138, FLOOR_Y - 8)) < 6.0


func test_buried_homes() -> bool:
	_setup(func(img: Image) -> void: img.fill_rect(Rect2i(100, FLOOR_Y - 40, 80, 40), Fixture.SAND))
	var w := _word(&"UP", Vector2(130, FLOOR_Y - 16))
	await Fixture.frames(tree, 30)
	var early := _home(w)
	await Fixture.frames(tree, 150)  # 3 s
	return not early and _home(w)


func test_out_of_world_homes() -> bool:
	_setup()
	homing.world_rect = Rect2i(0, 0, 200, H)
	var w := _word(&"UP", Vector2(250, 100))
	await Fixture.frames(tree, 30)
	return _home(w)


func test_home_reforms_sentence() -> bool:
	_setup()
	Objects.add_fixed(words, &"LIFT", Vector2(40, 60))
	Objects.add_fixed(words, &"IS", Vector2(56, 60))
	Objects.add_slot(words, Vector2(72, 60))
	var up := Objects.add_word(words, &"UP", Vector2(250, 200), &"A")
	up.home_pos = Vector2i(72, 60)
	await Fixture.frames(tree, 5)
	var before := words.rules.describe().has("LIFT IS UP")
	homing.send_home(up)
	await Fixture.frames(tree, 36)
	return not before and words.rules.describe().has("LIFT IS UP")


func test_occupied_home_displaces_other() -> bool:
	_setup()
	var other := Objects.add_word(words, &"ROCK", HOME, &"A")
	await Fixture.frames(tree, 30)
	var w := _word(&"UP", Vector2(250, FLOOR_Y - 16))
	await Fixture.frames(tree, 30)
	homing.send_home(w)
	await Fixture.frames(tree, 36)
	return (_home(w) and other.global_position.distance_to(HOME_CENTRE) >= 16.0
		and not Rect2(w.global_position - Vector2(Word.SIZE) / 2, Word.SIZE).intersects(
			Rect2(other.global_position - Vector2(Word.SIZE) / 2, Word.SIZE)))


func test_home_under_lava_stays() -> bool:
	_setup(func(img: Image) -> void:
		img.fill_rect(Rect2i(16, FLOOR_Y - 40, 4, 40), Fixture.ROCK)
		img.fill_rect(Rect2i(80, FLOOR_Y - 40, 4, 40), Fixture.ROCK)
		img.fill_rect(Rect2i(20, FLOOR_Y - 32, 60, 32), Fixture.LAVA))
	var w := _word(&"UP", Vector2(250, FLOOR_Y - 16))
	await Fixture.frames(tree, 10)
	homing.send_home(w)
	await Fixture.frames(tree, 36)
	var arrived := _home(w)
	await Fixture.frames(tree, 180)
	return arrived and _home(w)


func test_slotted_and_anchored_safe() -> bool:
	_setup(func(img: Image) -> void: _pool(img, Fixture.WATER, 64))
	var slot := Objects.add_slot(words, Vector2(120, FLOOR_Y - 16))
	var slotted := _word(&"UP", Vector2(121, FLOOR_Y - 15))
	Objects.add_fixed(words, &"LIFT", Vector2(150, FLOOR_Y - 16))
	var linked := _word(&"IS", Vector2(166, FLOOR_Y - 16))
	await Fixture.frames(tree, 30)
	if slot.occupant != slotted or not linked.links[Word.LEFT] is FixedWord:
		return false
	await Fixture.frames(tree, 240)
	return slot.occupant == slotted and not _home(slotted) and not _home(linked) and linked.links[Word.LEFT] is FixedWord


func test_is_homing_during_fade() -> bool:
	_setup()
	var w := _word(&"UP", Vector2(250, FLOOR_Y - 16))
	await Fixture.frames(tree, 10)
	var before := homing.is_homing(w)
	homing.send_home(w)
	var at_start := homing.is_homing(w)
	await Fixture.frames(tree, 6)
	var mid := homing.is_homing(w)
	await Fixture.frames(tree, 14)
	return not before and at_start and mid and not homing.is_homing(w) and _home(w) and not w.paused


func test_grabbed_mid_fade_is_left_alone() -> bool:
	_setup()
	var w := _word(&"UP", Vector2(250, FLOOR_Y - 16))
	await Fixture.frames(tree, 10)
	homing.send_home(w)
	await Fixture.frames(tree, 3)
	words.grab(w, false)
	await Fixture.frames(tree, 30)
	var ok := not homing.is_homing(w) and w.modulate.a == 1.0 and not w.paused and w.carried
	return ok


func test_out_of_world_homes_with_room_rect() -> bool:
	_setup()
	homing.world_rect = Rect2i(0, 0, 200, H)
	homing.room_rect = Rect2i(0, 0, 200, H)
	var w := _word(&"UP", Vector2(250, 100))
	await Fixture.frames(tree, 30)
	return _home(w)


func test_freed_mid_fade_leaves_others_homing() -> bool:
	_setup()
	var gone := _word(&"UP", Vector2(250, FLOOR_Y - 16))
	var other := _word(&"IS", Vector2(280, FLOOR_Y - 16))
	await Fixture.frames(tree, 10)
	homing.send_home(gone)
	homing.send_home(other)
	await Fixture.frames(tree, 3)
	words.tiles().erase(gone)
	words.remove_child(gone)
	gone.free()
	await Fixture.frames(tree, 30)
	return _home(other) and not other.paused and other.modulate.a == 1.0 and not homing.is_homing(other)


func test_buildup_shimmer_progress_and_reset() -> bool:
	_setup(func(img: Image) -> void: _pool(img, Fixture.WATER, 56))
	var w := _word(&"UP", Vector2(130, FLOOR_Y - 16))
	await Fixture.frames(tree, 60)
	var drowning: bool = homing.drown_progress(w) > 0.4 and w.modulate != Color.WHITE
	w.teleport(Vector2(40, FLOOR_Y - 16))
	w.linear_velocity = Vector2.ZERO
	await Fixture.frames(tree, 1)
	return drowning and homing.drown_progress(w) == 0.0 and w.modulate == Color.WHITE


func test_send_home_spawns_trail_and_arrival_flash() -> bool:
	_setup()
	var w := _word(&"UP", Vector2(250, FLOOR_Y - 16))
	await Fixture.frames(tree, 10)
	homing.send_home(w)
	var trailing: bool = homing.active_trails() == 1
	await Fixture.frames(tree, 14)
	var flashing: bool = homing.active_flashes() >= 1 and _home(w)
	await Fixture.frames(tree, 40)
	return trailing and flashing and homing.active_trails() == 0 and homing.active_flashes() == 0 \
		and w.modulate == Color.WHITE


func test_grabbed_mid_fade_clears_vfx() -> bool:
	_setup(func(img: Image) -> void: _pool(img, Fixture.WATER, 56))
	var drowning := _word(&"UP", Vector2(130, FLOOR_Y - 16))
	await Fixture.frames(tree, 60)
	var shimmering: bool = homing.drown_progress(drowning) > 0.0 and drowning.modulate != Color.WHITE
	words.grab(drowning, false)
	await Fixture.frames(tree, 1)
	var cleared_drown: bool = homing.active_trails() == 0 and drowning.modulate == Color.WHITE
	var w := _word(&"IS", Vector2(250, FLOOR_Y - 16))
	await Fixture.frames(tree, 2)
	homing.send_home(w)
	await Fixture.frames(tree, 3)
	var trail: bool = homing.active_trails() == 1
	words.grab(w, false)
	await Fixture.frames(tree, 1)
	var cleared: bool = homing.active_trails() == 0 and w.modulate == Color.WHITE
	await Fixture.frames(tree, 30)
	return shimmering and cleared_drown and trail and cleared and homing.active_flashes() == 0


## VFX calls made before `_ready` are guarded and do not error.
func test_vfx_calls_before_ready_are_safe() -> bool:
	_setup()
	var w := _word(&"UP", Vector2(250, FLOOR_Y - 16))
	await Fixture.frames(tree, 10)
	var bare := Homing.new()
	bare.world = world
	bare.words = words
	bare.send_home(w)
	var homing_before := bare._fades.has(w)
	w.carried = true
	bare._step_fades(0.1)
	var cleared := not bare._fades.has(w)
	w.carried = false
	bare.place(w)
	bare.free()
	return homing_before and cleared and not w.paused and w.global_position.distance_to(HOME_CENTRE) < 3.0
