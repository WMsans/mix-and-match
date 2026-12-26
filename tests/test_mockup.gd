extends RefCounted

const Objects := preload("res://tests/object_fixture.gd")
const ROCK := Color8(128, 128, 128)
const BEDROCK := Color8(32, 32, 32)
const SAND := Color8(224, 192, 96)
const WATER := Color8(48, 96, 224)
const WOOD := Color8(160, 96, 48)
const ICE := Color8(180, 220, 240)
const LAVA := Color8(240, 80, 32)


func palette() -> Dictionary:
	return {
		BEDROCK: &"bedrock",
		ROCK: &"rock",
		SAND: &"sand",
		WATER: &"water",
		WOOD: &"wood",
		ICE: &"ice",
		LAVA: &"lava",
	}


func blank(w: int, h: int) -> Image:
	return Image.create_empty(w, h, false, Image.FORMAT_RGBA8)


func expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func test_letters_collision() -> bool:
	var letters := Mockup.letters(palette())
	var got := ""
	for material: StringName in [&"bedrock", &"rock", &"sand", &"water", &"wood", &"ice", &"lava"]:
		got += String(letters.get(material, "?"))
	return expect(got, "brswoil", "letters")


func test_legend() -> bool:
	var legend := Mockup.legend(palette())
	var joined := "\n".join(legend)
	if not expect(legend.size(), 7, "legend line count"):
		return false
	var ok := true
	for entry: String in ["b bedrock", "r rock", "o wood"]:
		ok = ok and expect(joined.contains(entry), true, "legend has " + entry)
	return ok


func test_pure_and_mixed_blocks() -> bool:
	var img := blank(24, 8)
	img.fill_rect(Rect2i(0, 0, 8, 8), ROCK)
	img.fill_rect(Rect2i(8, 7, 8, 1), ROCK)
	img.fill_rect(Rect2i(16, 0, 8, 8), ROCK)
	img.set_pixel(16, 0, Color(0, 0, 0, 0))
	var room := Room.new()
	var map := Mockup.room_map(room, img, palette(), Rect2i(0, 0, 24, 8), 8)
	room.free()
	return expect(map, PackedStringArray(["r,R"]), "block characters")


func test_markers() -> bool:
	var img := blank(64, 32)
	img.fill(ROCK)
	var room := Room.new()
	var entrance: RoomEntrance = Objects.make("entrance")
	entrance.name = "w"
	entrance.position = Vector2(4, 15)
	room.add_child(entrance)
	var word: RoomWord = Objects.make("word")
	word.name = "Word"
	word.text = &"JUMP"
	word.position = Vector2(8, 0)
	room.add_child(word)
	var map := Mockup.room_map(room, img, palette(), Rect2i(0, 0, 64, 32), 8)
	room.free()
	if not expect(map.size(), 4, "map rows"):
		return false
	if not expect(map[1][0], "@", "entrance marker"):
		return false
	return expect(map[0].substr(1, 2), "==", "word marker")


func test_object_markers() -> bool:
	var img := blank(64, 32)
	img.fill(ROCK)
	var room := Room.new()
	var slot: RoomSlot = Objects.make("slot")
	slot.name = "Slot"
	slot.position = Vector2(0, 0)
	room.add_child(slot)
	var door: RoomDoor = Objects.make("door")
	door.name = "Door"
	door.position = Vector2(16, 0)
	door.size = Vector2i(8, 8)
	room.add_child(door)
	var lift: RoomLift = Objects.make("lift")
	lift.name = "Lift"
	lift.position = Vector2(24, 0)
	lift.size = Vector2i(8, 8)
	room.add_child(lift)
	var crate: RoomCrate = Objects.make("crate")
	crate.name = "Crate"
	crate.position = Vector2(32, 0)
	crate.size = Vector2i(8, 8)
	room.add_child(crate)
	var spring: RoomSpring = Objects.make("spring")
	spring.name = "Spring"
	spring.position = Vector2(40, 2)
	room.add_child(spring)
	var light: RoomLight = Objects.make("light")
	light.name = "Light"
	light.position = Vector2(48, 2)
	room.add_child(light)
	var map := Mockup.room_map(room, img, palette(), Rect2i(0, 0, 64, 32), 8)
	room.free()
	return expect(map[0], "__|~%^*r", "object markers")


func test_world_map() -> bool:
	var world := WorldData.new()
	world.grid_size = Vector2i(3, 1)
	var map := Mockup.world_map(world, {&"A": Rect2i(0, 0, 2, 1), &"B": Rect2i(2, 0, 1, 1)})
	if not expect(map, PackedStringArray(["A    A    B    "]), "world map"):
		return false
	world.grid_size = Vector2i(4, 1)
	map = Mockup.world_map(world, {&"A": Rect2i(0, 0, 2, 1), &"B": Rect2i(2, 0, 1, 1)})
	if not expect(map, PackedStringArray(["A    A    B      .  "]), "empty screen"):
		return false
	world.grid_size = Vector2i(1, 1)
	return expect(Mockup.world_map(world, {&"LONGNAME": Rect2i(0, 0, 1, 1)}),
			PackedStringArray(["LONG "]), "truncated id")


func test_stamp_scale() -> bool:
	var img := blank(8, 8)
	img.fill_rect(Rect2i(0, 2, 2, 2), WATER)
	var err := Mockup.stamp(img, palette(), PackedStringArray(["r.", " R"]), Vector2i.ZERO, 2)
	if not expect(err, "", "stamp error"):
		return false
	var ok := true
	for y in range(0, 2):
		for x in range(0, 2):
			ok = ok and expect(img.get_pixel(x, y).to_rgba32(), ROCK.to_rgba32(), "rock top-left %d,%d" % [x, y])
	ok = ok and expect(img.get_pixel(2, 0).a, 0.0, "air top-right")
	for y in range(2, 4):
		for x in range(0, 2):
			ok = ok and expect(img.get_pixel(x, y).to_rgba32(), WATER.to_rgba32(), "space untouched %d,%d" % [x, y])
	for y in range(2, 4):
		for x in range(2, 4):
			ok = ok and expect(img.get_pixel(x, y).to_rgba32(), ROCK.to_rgba32(), "rock bottom-right %d,%d" % [x, y])
	ok = ok and expect(img.get_pixel(4, 0).a, 0.0, "outside stamp untouched")
	return ok


func test_stamp_unknown_char() -> bool:
	var img := blank(8, 8)
	var err := Mockup.stamp(img, palette(), PackedStringArray(["rx"]), Vector2i.ZERO, 1)
	if not expect(err, "line 1 col 2: unknown character 'x'", "unknown char error"):
		return false
	return expect(img.get_pixel(0, 0).a, 0.0, "image unchanged")


func test_stamp_outside_refused() -> bool:
	var img := blank(8, 8)
	img.set_pixel(0, 0, SAND)
	var err := Mockup.stamp(img, palette(), PackedStringArray(["rr"]), Vector2i(7, 7), 1)
	if not expect(err, "stamp leaves the room", "outside error"):
		return false
	var ok := true
	ok = ok and expect(img.get_pixel(7, 7).a, 0.0, "outside not painted")
	ok = ok and expect(img.get_pixel(0, 0).to_rgba32(), SAND.to_rgba32(), "existing pixel unchanged")
	return ok


func test_preview_size() -> bool:
	var img := blank(64, 32)
	img.set_pixel(5, 5, ROCK)
	var room := Room.new()
	var out := Mockup.preview(room, img, 2)
	room.free()
	if not expect(out.get_size(), Vector2i(128, 64), "preview size"):
		return false
	if not expect(out.get_pixel(10, 10).to_rgba32(), ROCK.to_rgba32(), "scaled matter"):
		return false
	return expect(out.get_pixel(4, 4).to_rgba32(), Color(0.08, 0.08, 0.1).to_rgba32(), "air colour")
