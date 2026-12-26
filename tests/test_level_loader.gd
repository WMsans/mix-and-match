extends RefCounted

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/level_fixture.gd")


func test_room_round_trip() -> bool:
	var room := Room.new()
	room.name = "C-07"
	room.screens = Rect2i(9, 3, 1, 1)
	var entrance: RoomEntrance = Objects.make("entrance")
	entrance.name = "west"
	entrance.position = Vector2(4, 200)
	room.add_child(entrance)
	var word: RoomWord = Objects.make("word")
	word.name = "Word"
	word.text = &"JUMP"
	word.position = Vector2(100, 50)
	word.anchored = true
	room.add_child(word)
	var slot: RoomSlot = Objects.make("slot")
	slot.name = "Slot"
	slot.position = Vector2(300, 60)
	room.add_child(slot)
	var door: RoomDoor = Objects.make("door")
	door.name = "Door"
	door.position = Vector2(10, 20)
	door.size = Vector2i(4, 40)
	door.axis = RoomObject.Axis.H
	door.bolted = true
	room.add_child(door)
	var lift: RoomLift = Objects.make("lift")
	lift.name = "Lift"
	lift.position = Vector2(30, 40)
	lift.size = Vector2i(16, 4)
	lift.bolted = true
	lift.track = Vector2i(30, 120)
	room.add_child(lift)
	var crate: RoomCrate = Objects.make("crate")
	crate.name = "Crate"
	crate.position = Vector2(50, 60)
	crate.size = Vector2i(8, 8)
	crate.matter = &"stone"
	room.add_child(crate)
	var spring: RoomSpring = Objects.make("spring")
	spring.name = "Spring"
	spring.position = Vector2(70, 80)
	spring.emits = &"lava"
	room.add_child(spring)
	var light: RoomLight = Objects.make("light")
	light.name = "Light"
	light.position = Vector2(90, 100)
	light.color = Color(1, 0.5, 0.25)
	light.radius = 48.0
	room.add_child(light)

	DirAccess.make_dir_recursive_absolute("user://rt/rooms")
	var path := Fixture.room_tscn("user://rt", "C-07")
	DirAccess.remove_absolute(path)
	Fixture.save_room("user://rt", room)
	room.free()
	if not FileAccess.get_file_as_string(path).contains('text = &"JUMP"'):
		printerr("file is not readable text")
		return false

	var packed := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if packed == null:
		printerr("scene did not load")
		return false
	var got := packed.instantiate() as Room
	if got == null:
		printerr("root is not a Room")
		return false
	var ok := true
	if got.name != "C-07" or got.screens != Rect2i(9, 3, 1, 1):
		printerr("room fields differ")
		ok = false
	var e := got.get_node_or_null("west") as RoomEntrance
	if e == null or e.position != Vector2(4, 200):
		printerr("entrance differs")
		ok = false
	var w := got.get_node_or_null("Word") as RoomWord
	if w == null or w.text != &"JUMP" or w.position != Vector2(100, 50) or not w.anchored:
		printerr("word differs")
		ok = false
	var s := got.get_node_or_null("Slot") as RoomSlot
	if s == null or s.position != Vector2(300, 60):
		printerr("slot differs")
		ok = false
	var d := got.get_node_or_null("Door") as RoomDoor
	if d == null or d.position != Vector2(10, 20) or d.size != Vector2i(4, 40) \
			or d.axis != RoomObject.Axis.H or not d.bolted:
		printerr("door differs")
		ok = false
	var l := got.get_node_or_null("Lift") as RoomLift
	if l == null or l.position != Vector2(30, 40) or l.size != Vector2i(16, 4) \
			or l.axis != RoomObject.Axis.V or not l.bolted or l.track != Vector2i(30, 120):
		printerr("lift differs")
		ok = false
	var c := got.get_node_or_null("Crate") as RoomCrate
	if c == null or c.position != Vector2(50, 60) or c.size != Vector2i(8, 8) or c.matter != &"stone":
		printerr("crate differs")
		ok = false
	var sp := got.get_node_or_null("Spring") as RoomSpring
	if sp == null or sp.position != Vector2(70, 80) or sp.emits != &"lava":
		printerr("spring differs")
		ok = false
	var li := got.get_node_or_null("Light") as RoomLight
	if li == null or li.position != Vector2(90, 100) or li.color != Color(1, 0.5, 0.25) or li.radius != 48.0:
		printerr("light differs")
		ok = false
	got.free()
	return ok


func test_world_round_trip() -> bool:
	var world := WorldData.new()
	world.palette = {Color8(255, 0, 0): &"fire", Color8(0, 0, 255): &"water"}
	world.start_room = &"C-07"
	world.start_entrance = &"west"
	DirAccess.make_dir_recursive_absolute("user://rt")
	var path := "user://rt/world.tres"
	DirAccess.remove_absolute(path)
	if ResourceSaver.save(world, path) != OK:
		return false
	var got := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as WorldData
	if got == null or got.palette != world.palette or got.start_room != &"C-07" or got.start_entrance != &"west":
		printerr("world differs")
		return false
	if got.world_size() != Vector2i(6720, 3240):
		printerr("world_size ", got.world_size())
		return false
	var room := Room.new()
	room.screens = Rect2i(9, 3, 1, 1)
	var ok := got.room_origin(room) == Vector2i(4320, 810)
	room.free()
	return ok


const MATERIALS := ["rock", "bedrock", "sand", "water"]


func _load(dir: String) -> LevelLoader.Result:
	return LevelLoader.load_levels(dir, PackedStringArray(MATERIALS))


func test_loads_valid_world() -> bool:
	Fixture.write_valid("user://lv/ok")
	var r := _load("user://lv/ok")
	if not r.ok():
		printerr(r.errors)
		return false
	if r.rooms.size() != 2 or r.rooms[0].room_id() != &"A":
		printerr("rooms ", r.rooms.size(), " ", r.rooms[0].room_id() if r.rooms.size() else "")
		return false
	if r.image.get_size() != Vector2i(192, 32):
		printerr("image size ", r.image.get_size())
		return false
	var b := r.find_room(&"B")
	return b != null and b.entrance(&"e") != null and r.find_room(&"nope") == null


func test_image_composition() -> bool:
	Fixture.write_valid("user://lv/ok")
	var r := _load("user://lv/ok")
	if r.image == null:
		return false
	if r.image.get_pixel(130, 30) != Color8(128, 128, 128):
		printerr("B floor ", r.image.get_pixel(130, 30))
		return false
	return r.image.get_pixel(64, 10).a == 0.0


func test_uncovered_screens_are_bedrock() -> bool:
	Fixture.write_valid("user://lv/ok")
	var world := ResourceLoader.load("user://lv/ok/world.tres", "", ResourceLoader.CACHE_MODE_IGNORE) as WorldData
	world.grid_size = Vector2i(4, 1)
	if ResourceSaver.save(world, "user://lv/ok/world.tres") != OK:
		return false
	var r := _load("user://lv/ok")
	return r.ok() and r.image.get_size() == Vector2i(256, 32) and r.image.get_pixel(200, 10) == Color8(32, 32, 32)


func test_reload_sees_resave() -> bool:
	Fixture.write_valid("user://lv/ok")
	if _load("user://lv/ok").find_room(&"A").get_node("Word").text != &"JUMP":
		return false
	Fixture.edit_room("user://lv/ok", "A", func(r: Room) -> void: r.get_node("Word").text = &"UP")
	return _load("user://lv/ok").find_room(&"A").get_node("Word").text == &"UP"


func test_dir_path_forms() -> bool:
	Fixture.write_valid("user://lv/ok")
	for dir: String in ["user://lv/ok", "user://lv/ok/", ProjectSettings.globalize_path("user://lv/ok")]:
		var r := _load(dir)
		if not r.ok() or r.rooms.size() != 2 or r.image == null:
			printerr("dir form failed: ", dir, " ", r.errors)
			return false
	return true


func _edit(test: String, edit: Callable) -> LevelLoader.Result:
	var dir := "user://lv/" + test
	Fixture.write_valid(dir)
	Fixture.edit_room(dir, "B", edit)
	return _load(dir)


func _has_error(r: LevelLoader.Result, text: String) -> bool:
	if not r.errors.has(text):
		printerr("missing: ", text, " got: ", r.errors)
		return false
	return true


func test_crusher_and_grate_load() -> bool:
	var r := _edit("crusher_grate_ok", func(room: Room) -> void:
		var crusher: RoomCrusher = Objects.make("crusher")
		crusher.name = "Crusher"
		crusher.position = Vector2(10, 4)
		crusher.size = Vector2i(32, 8)
		var grate: RoomGrate = Objects.make("grate")
		grate.name = "Grate"
		grate.position = Vector2(10, 20)
		grate.size = Vector2i(16, 4)
		grate.drop = true
		room.add_child(crusher)
		room.add_child(grate))
	if not r.ok():
		printerr(r.errors)
		return false
	var b := r.find_room(&"B")
	var c := b.get_node("Crusher") as RoomCrusher
	var g := b.get_node("Grate") as RoomGrate
	return c.size == Vector2i(32, 8) and g.size == Vector2i(16, 4) and g.drop


func test_crusher_outside_room_errors() -> bool:
	var r := _edit("crusher_outside", func(room: Room) -> void:
		var crusher: RoomCrusher = Objects.make("crusher")
		crusher.name = "Crusher"
		crusher.position = Vector2(50, 4)
		crusher.size = Vector2i(32, 8)
		room.add_child(crusher))
	return _has_error(r, "B: crusher at (50,4,32,8) outside the room")


func test_grate_zero_size_errors() -> bool:
	var r := _edit("grate_zero", func(room: Room) -> void:
		var grate: RoomGrate = Objects.make("grate")
		grate.name = "Grate"
		grate.position = Vector2(10, 4)
		grate.size = Vector2i.ZERO  # the script's default but not the scene's: the save must keep it
		room.add_child(grate))
	return _has_error(r, "B: grate at (10,4,0,0) has no size")


func test_spring_rate_must_be_positive() -> bool:
	var r := _edit("spring_rate", func(room: Room) -> void:
		var spring: RoomSpring = Objects.make("spring")
		spring.name = "Spring"
		spring.position = Vector2(10, 5)
		spring.rate = 0.0
		room.add_child(spring))
	return _has_error(r, "B: spring rate 0.0 must be positive")


func test_old_spring_defaults_to_60() -> bool:
	var dir := "user://lv/old_spring"
	Fixture.write_valid(dir)
	var path := Fixture.room_tscn(dir, "B")
	var text := FileAccess.get_file_as_string(path)
	text += '\n[node name="Spring" parent="." instance=ExtResource("old_spring")]\nposition = Vector2(10, 5)\nemits = &"water"\n'
	var first := text.find("[node name=")
	text = text.insert(first, '[ext_resource type="PackedScene" path="res://game/objects/spring/spring.tscn" id="old_spring"]\n\n')
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	var r := _load(dir)
	if not r.ok():
		printerr(r.errors)
		return false
	var spring := r.find_room(&"B").get_node_or_null("Spring") as RoomSpring
	return spring != null and spring.rate == 60.0 and spring.emits == &"water"


func test_old_door_has_no_track() -> bool:
	var dir := "user://lv/old_door"
	Fixture.write_valid(dir)
	var path := Fixture.room_tscn(dir, "B")
	var text := FileAccess.get_file_as_string(path)
	text += '\n[node name="Door" parent="." instance=ExtResource("old_door")]\nposition = Vector2(10, 5)\nsize = Vector2i(4, 20)\n'
	var first := text.find("[node name=")
	text = text.insert(first, '[ext_resource type="PackedScene" path="res://game/objects/door/door.tscn" id="old_door"]\n\n')
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	var r := _load(dir)
	if not r.ok():
		printerr(r.errors)
		return false
	var door := r.find_room(&"B").get_node_or_null("Door") as RoomDoor
	return door != null and door.track == Vector2i.ZERO
