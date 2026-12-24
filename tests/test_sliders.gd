extends RefCounted
# Doors and lifts: blocks of cells that ObjectSystem slides, eased, along their axis.

const Fixture := preload("res://tests/world_fixture.gd")

const W := 320
const H := 256
const FLOOR_Y := 232

var tree: SceneTree
var world: PixelWorld
var objects: ObjectSystem


## W x H arena with a rock floor from FLOOR_Y down; `paint` draws more. Sets `world` and `objects`.
func _setup(paint: Callable = Callable()) -> void:
	var img := Fixture.image(W, H)
	img.fill_rect(Rect2i(0, FLOOR_Y, W, H - FLOOR_Y), Fixture.ROCK)
	if paint.is_valid():
		paint.call(img)
	var follow := Node2D.new()
	follow.position = Vector2(W / 2.0, H / 2.0)
	world = Fixture.make(tree, img, follow)
	var words := WordSystem.new()
	words.world = world
	tree.root.add_child(words)
	objects = ObjectSystem.new()
	objects.world = world
	objects.words = words
	tree.root.add_child(objects)


## The rules plus GRAVITY IS DOWN (none means zero G: water and sand would hang still).
func _rules(lines: Array[String]) -> void:
	var all := lines.duplicate()
	all.append("GRAVITY IS DOWN")
	var t := Fixture.table(all)
	world.set_matter_rules(MatterRules.build(t).materials.merged(ObjectRules.build(t).cell_rules()))
	objects.apply(t)


func _lift(pos: Vector2i, track := Vector2i(-120, 0), bolted := false, room := &"A") -> ObjectSlider:
	return objects.add_slider(&"LIFT", Rect2i(pos, Vector2i(32, 8)), RoomObject.Axis.V, bolted, track, room)


func _count(rect: Rect2i, mat: StringName) -> int:
	var n := 0
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if world.get_material_at(Vector2i(x, y)) == mat:
				n += 1
	return n


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func test_ease_profile() -> bool:
	var s := 0.0
	var rising := true
	for i in 60:
		var next := ObjectSlider.next_speed(s, 1000.0, 1.0 / 60.0)
		rising = rising and next >= s
		s = next
	return (rising and is_equal_approx(s, 135.0)
		and ObjectSlider.next_speed(135.0, 4.0, 1.0 / 60.0) <= sqrt(2160.0) + 0.01
		and ObjectSlider.next_speed(135.0, 0.0, 1.0 / 60.0) == 0.0)


func test_add_slider_fills_rect() -> bool:
	_setup()
	var lift := _lift(Vector2i(100, 200))
	return (_expect(_count(Rect2i(100, 200, 32, 8), &"lift"), 256, "lift cells")
		and _expect(objects.sliders(), [lift] as Array[ObjectSlider], "sliders")
		and _expect(lift.material, &"lift", "material") and _expect(lift.home, Vector2i(100, 200), "home"))


func test_lift_moves_to_track_end() -> bool:
	_setup()
	var lift := _lift(Vector2i(100, 200))
	_rules(["LIFT IS UP"])
	var max_step := 0
	var last := 0
	for i in 180:
		await tree.physics_frame
		max_step = maxi(max_step, absi(lift.offset() - last))
		last = lift.offset()
	return (_expect(lift.offset(), -120, "offset") and _expect(lift.speed, 0.0, "speed")
		and _expect(lift.rect, Rect2i(100, 80, 32, 8), "rect")
		and _expect(_count(Rect2i(100, 80, 32, 8), &"lift"), 256, "lift cells at the end")
		and _expect(_count(Rect2i(100, 88, 32, 120), &"lift"), 0, "no lift cells left behind")
		and _expect(max_step <= 3, true, "cells per tick %d" % max_step))


func test_lift_ignores_other_axis() -> bool:
	_setup()
	var lift := _lift(Vector2i(100, 200))
	_rules(["LIFT IS LEFT"])
	await Fixture.frames(tree, 60)
	return _expect(lift.offset(), 0, "offset") and _expect(lift.rect, Rect2i(100, 200, 32, 8), "rect")


func test_net_zero_stays() -> bool:
	_setup()
	var lift := _lift(Vector2i(100, 200))
	_rules(["LIFT IS UP"])
	await Fixture.frames(tree, 40)
	_rules(["LIFT IS UP", "LIFT IS DOWN"])
	var mid := lift.offset()
	await Fixture.frames(tree, 30)
	return (_expect(mid < 0 and mid > -120, true, "mid-way %d" % mid)
		and _expect(lift.offset(), mid, "offset") and _expect(lift.speed, 0.0, "speed"))


func test_bolted_never_moves() -> bool:
	_setup()
	var lift := _lift(Vector2i(100, 200), Vector2i(-120, 0), true)
	_rules(["LIFT IS UP"])
	await Fixture.frames(tree, 60)
	return _expect(lift.offset(), 0, "offset") and _expect(_count(lift.rect, &"lift"), 256, "cells")


func test_trackless_door_slides_until_blocked() -> bool:
	_setup(func(img: Image) -> void:
		img.fill_rect(Rect2i(140, FLOOR_Y - 64, 20, 64), Fixture.ROCK))  # wall, right face at x 160
	var door := objects.add_slider(&"DOOR", Rect2i(200, FLOOR_Y - 32, 8, 32), RoomObject.Axis.H, false, Vector2i.ZERO, &"A")
	_rules(["DOOR IS LEFT"])
	await Fixture.frames(tree, 120)
	return (_expect(door.offset(), -40, "offset") and _expect(door.rect.position.x, 160, "x")
		and _expect(_count(Rect2i(160, FLOOR_Y - 32, 8, 32), &"door"), 256, "door cells flush with the wall")
		and _expect(world.get_material_at(Vector2i(159, FLOOR_Y - 16)), &"rock", "wall intact"))


func test_wide_door_scans_its_whole_width() -> bool:
	# 100 wide: the scan runs in 64-wide pieces; the blocker is over the second piece only
	_setup(func(img: Image) -> void:
		img.fill_rect(Rect2i(140, 150, 10, 10), Fixture.ROCK))
	var door := objects.add_slider(&"DOOR", Rect2i(50, 200, 100, 8), RoomObject.Axis.V, false, Vector2i.ZERO, &"A")
	_rules(["DOOR IS UP"])
	await Fixture.frames(tree, 2)
	var planned := door.target  # move_cells would stop it at the rock anyway, but not eased
	await Fixture.frames(tree, 120)
	return _expect(planned, -40, "target") and _expect(door.offset(), -40, "offset")


func test_door_holds_water() -> bool:
	_setup(func(img: Image) -> void:
		img.fill_rect(Rect2i(32, FLOOR_Y - 80, 8, 80), Fixture.ROCK)  # left wall
		img.fill_rect(Rect2i(40, FLOOR_Y - 50, 60, 50), Fixture.WATER))
	var door := objects.add_slider(&"DOOR", Rect2i(100, FLOOR_Y - 64, 8, 64), RoomObject.Axis.V, false, Vector2i(-64, 0), &"A")
	var outside := Rect2i(108, 0, W - 108, FLOOR_Y)
	await Fixture.frames(tree, 120)
	var held := _count(outside, &"water")
	_rules(["DOOR IS UP"])
	await Fixture.frames(tree, 120)
	return (_expect(held, 0, "water outside while closed") and _expect(door.offset(), -64, "offset")
		and _expect(_count(outside, &"water") > 200, true, "water flowed out"))


func test_door_pushes_sand() -> bool:
	_setup(func(img: Image) -> void:
		img.fill_rect(Rect2i(160, FLOOR_Y - 10, 20, 10), Fixture.SAND))
	var door := objects.add_slider(&"DOOR", Rect2i(200, FLOOR_Y - 32, 8, 32), RoomObject.Axis.H, false, Vector2i(-60, 0), &"A")
	var all := Rect2i(0, 0, W, H)
	var sand := _count(all, &"sand")
	_rules(["DOOR IS LEFT"])
	await Fixture.frames(tree, 240)
	return (_expect(door.offset(), -60, "offset") and _expect(sand, 200, "sand before")
		and _expect(_count(all, &"sand"), sand, "sand after"))


func test_room_paused_slider_waits() -> bool:
	_setup()
	var lift := _lift(Vector2i(100, 200))
	objects.current_room = &"B"
	_rules(["LIFT IS UP"])
	await Fixture.frames(tree, 30)
	var paused := lift.offset()
	objects.current_room = &"A"
	await Fixture.frames(tree, 30)
	return _expect(paused, 0, "offset while paused") and _expect(lift.offset() < 0, true, "moves in its room")


func test_door_is_water_goes() -> bool:
	_setup()
	var door := objects.add_slider(&"DOOR", Rect2i(200, FLOOR_Y - 32, 8, 32), RoomObject.Axis.H, false, Vector2i.ZERO, &"A")
	_rules(["DOOR IS WATER", "DOOR IS LEFT"])
	await Fixture.frames(tree, 120)
	return (_expect(_count(Rect2i(0, 0, W, H), &"door"), 0, "door cells")
		and _expect(_count(Rect2i(0, 0, W, H), &"water") > 0, true, "water")
		and _expect(door.gone, true, "gone"))
