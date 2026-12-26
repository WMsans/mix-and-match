extends RefCounted
## The cave wall behind the rooms.

const Fixture := preload("res://tests/level_fixture.gd")
const Level := preload("res://tools/level.gd")
const DIR := "user://lv/back"

var tree: SceneTree


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func test_neighbours_join() -> bool:
	var size := Vector2i(160, 120)
	var at := Vector2i(1600, 480)
	var both := TerrainBack.paint(Vector2i(320, 240), at)
	for x in 2:
		for y in 2:
			var offset := Vector2i(x, y) * size
			var one := TerrainBack.paint(size, at + offset)
			if not _expect(both.get_region(Rect2i(offset, size)).get_data() == one.get_data(), true, "part %s" % offset):
				return false
	return true


func test_darker_than_rock() -> bool:
	var rock := (load("res://game/materials/bedrock.tres") as PixelMaterial).texture.get_image()
	var darkest := 1.0
	for y in rock.get_height():
		for x in rock.get_width():
			darkest = minf(darkest, rock.get_pixel(x, y).get_luminance())
	var back := TerrainBack.paint(Vector2i(480, 270), Vector2i(3360, 1620))
	var brightest := 0.0
	var tones := {}
	for y in 270:
		for x in 480:
			var c := back.get_pixel(x, y)
			brightest = maxf(brightest, c.get_luminance())
			tones[c.to_rgba32()] = true
	return (_expect(brightest < darkest, true, "background %.3f, rock %.3f" % [brightest, darkest])
		and _expect(tones.size() > 6, true, "it has a pattern: %d tones" % tones.size()))


func test_follows_the_room() -> bool:
	Fixture.write_valid(DIR, 6, 96)
	var session := LevelSession.open(DIR)
	var run := func(line: String) -> String: return Level.run_command(session, line.split(" "), PackedStringArray())
	var file := func() -> Image: return Image.load_from_file(ProjectSettings.globalize_path(DIR + "/rooms/C.back.png"))
	run.call("new C 3 0 1 1")
	run.call("sketch C air rect 0 30 64 40")
	run.call("add C entrance 32 70 --name m")
	run.call("move-room C 4 0")
	var ok := _expect(session.commit(), "", "commit") and _expect(FileAccess.file_exists(DIR + "/rooms/C.back.png"), false, "none before roughen")
	run.call("roughen C")
	session.commit()
	var first: Image = file.call()
	ok = ok and _expect(first.get_data() == TerrainBack.paint(Vector2i(64, 96), Vector2i(256, 0)).get_data(), true, "at its place")
	run.call("move-room C 5 0")
	session.commit()
	ok = ok and _expect(file.call().get_data() == TerrainBack.paint(Vector2i(64, 96), Vector2i(320, 0)).get_data(), true, "moved")
	run.call("resize C 4 0 2 1")
	session.commit()
	return ok and _expect(file.call().get_size(), Vector2i(128, 96), "resized")


func test_game_draws_it_behind_the_rooms_that_have_one() -> bool:
	Fixture.write_valid(DIR)
	TerrainBack.paint(Vector2i(64, 32), Vector2i(128, 0)).save_png(DIR + "/rooms/B.back.png")
	var main: Node = load("res://game/main.tscn").instantiate()
	main.levels_dir = DIR
	tree.root.add_child(main)
	var backs := main.find_children("*", "Sprite2D", true, false).filter(func(s: Sprite2D) -> bool: return s.z_index == -1)
	var ok := _expect(backs.size(), 1, "only room B has a background")
	ok = ok and _expect([backs[0].global_position, backs[0].texture.get_size()], [Vector2(128, 0), Vector2(64, 32)], "behind room B")
	ok = ok and _expect(main.world.ambient >= 0.9, true, "readable without lights: %s" % main.world.ambient)
	main.free()
	return ok
