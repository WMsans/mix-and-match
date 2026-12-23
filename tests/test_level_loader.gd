extends RefCounted


func test_room_round_trip() -> bool:
	var room := RoomData.new()
	room.id = &"C-07"
	room.screens = Rect2i(9, 3, 1, 1)
	var entrance := RoomEntrance.new()
	entrance.id = &"west"
	entrance.pos = Vector2i(4, 200)
	room.entrances.append(entrance)
	var word := RoomWord.new()
	word.text = &"JUMP"
	word.pos = Vector2i(100, 50)
	word.anchored = true
	room.words.append(word)
	var slot := RoomSlot.new()
	slot.pos = Vector2i(300, 60)
	room.slots.append(slot)
	var door := RoomDoor.new()
	door.rect = Rect2i(10, 20, 4, 40)
	door.axis = RoomObject.Axis.H
	door.bolted = true
	var lift := RoomLift.new()
	lift.rect = Rect2i(30, 40, 16, 4)
	lift.bolted = true
	lift.track = Vector2i(30, 120)
	var crate := RoomCrate.new()
	crate.rect = Rect2i(50, 60, 8, 8)
	crate.material = &"stone"
	var spring := RoomSpring.new()
	spring.pos = Vector2i(70, 80)
	spring.emits = &"lava"
	var light := RoomLight.new()
	light.pos = Vector2i(90, 100)
	light.color = Color(1, 0.5, 0.25)
	light.radius = 48.0
	room.objects.append_array([door, lift, crate, spring, light])

	DirAccess.make_dir_recursive_absolute("user://rt")
	var path := "user://rt/C-07.tres"
	DirAccess.remove_absolute(path)
	if ResourceSaver.save(room, path) != OK:
		printerr("save failed")
		return false
	if not FileAccess.get_file_as_string(path).contains('text = &"JUMP"'):
		printerr("file is not readable text")
		return false

	var got := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as RoomData
	if got == null or got.id != &"C-07" or got.screens != Rect2i(9, 3, 1, 1):
		printerr("room fields differ")
		return false
	if got.entrances.size() != 1 or got.entrances[0].id != &"west" or got.entrances[0].pos != Vector2i(4, 200):
		printerr("entrance differs")
		return false
	if got.words.size() != 1 or got.words[0].text != &"JUMP" or got.words[0].pos != Vector2i(100, 50) or not got.words[0].anchored:
		printerr("word differs")
		return false
	if got.slots.size() != 1 or got.slots[0].pos != Vector2i(300, 60):
		printerr("slot differs")
		return false
	if got.objects.size() != 5:
		printerr("object count differs")
		return false
	var d := got.objects[0] as RoomDoor
	var l := got.objects[1] as RoomLift
	var c := got.objects[2] as RoomCrate
	var s := got.objects[3] as RoomSpring
	var li := got.objects[4] as RoomLight
	if d == null or d.rect != Rect2i(10, 20, 4, 40) or d.axis != RoomObject.Axis.H or not d.bolted:
		printerr("door differs")
		return false
	if l == null or l.rect != Rect2i(30, 40, 16, 4) or l.axis != RoomObject.Axis.V or not l.bolted or l.track != Vector2i(30, 120):
		printerr("lift differs")
		return false
	if c == null or c.rect != Rect2i(50, 60, 8, 8) or c.material != &"stone":
		printerr("crate differs")
		return false
	if s == null or s.pos != Vector2i(70, 80) or s.emits != &"lava":
		printerr("spring differs")
		return false
	if li == null or li.pos != Vector2i(90, 100) or li.color != Color(1, 0.5, 0.25) or li.radius != 48.0:
		printerr("light differs")
		return false
	return true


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
	var room := RoomData.new()
	room.screens = Rect2i(9, 3, 1, 1)
	return got.room_origin(room) == Vector2i(4320, 810)


const Fixture := preload("res://tests/level_fixture.gd")
const MATERIALS := ["rock", "bedrock", "sand", "water"]


func _load(dir: String) -> LevelLoader.Result:
	return LevelLoader.load_levels(dir, PackedStringArray(MATERIALS))


func test_loads_valid_world() -> bool:
	Fixture.write_valid("user://lv/ok")
	var r := _load("user://lv/ok")
	if not r.ok():
		printerr(r.errors)
		return false
	if r.rooms.size() != 2 or r.rooms[0].id != &"A":
		printerr("rooms ", r.rooms.size(), " ", r.rooms[0].id if r.rooms.size() else "")
		return false
	if r.image.get_size() != Vector2i(192, 32):
		printerr("image size ", r.image.get_size())
		return false
	var b := r.find_room(&"B")
	return b != null and b.entrances[0].id == &"e" and r.find_room(&"nope") == null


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
	if _load("user://lv/ok").find_room(&"A").words[0].text != &"JUMP":
		return false
	var path := Fixture.room_tres("user://lv/ok", &"A")
	var room := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as RoomData
	room.words[0].text = &"UP"
	if ResourceSaver.save(room, path) != OK:
		return false
	return _load("user://lv/ok").find_room(&"A").words[0].text == &"UP"


func test_dir_path_forms() -> bool:
	Fixture.write_valid("user://lv/ok")
	for dir: String in ["user://lv/ok", "user://lv/ok/", ProjectSettings.globalize_path("user://lv/ok")]:
		var r := _load(dir)
		if not r.ok() or r.rooms.size() != 2 or r.image == null:
			printerr("dir form failed: ", dir, " ", r.errors)
			return false
	return true
