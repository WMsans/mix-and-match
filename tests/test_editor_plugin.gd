extends RefCounted

const ROCK := Color8(128, 128, 128)


func expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func brush_script() -> Script:
	var script: Script = load("res://addons/mm_level_editor/brush.gd")
	if script == null:
		printerr("brush.gd missing or unreadable")
	return script


func tool_value(script: Script, name: String) -> int:
	var constants: Dictionary = script.get_script_constant_map()
	var tools: Dictionary = constants.get("Tool", {})
	if not tools.has(name):
		printerr("LevelBrush.Tool.%s missing" % name)
		return -1
	return int(tools[name])


func test_plugin_scripts_load() -> bool:
	var ok := true
	for path: String in ["res://addons/mm_level_editor/plugin.gd", "res://addons/mm_level_editor/brush.gd"]:
		var script: Script = load(path)
		if script == null:
			printerr("script missing or unreadable: " + path)
			ok = false
			continue
		if not script.can_instantiate():
			printerr("script cannot be instantiated: " + path)
			ok = false
	return ok


func test_brush_apply_rect() -> bool:
	var script := brush_script()
	if script == null:
		return false
	var tool := tool_value(script, "RECT")
	if tool < 0:
		return false
	var img := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	var r: Rect2i = script.call("apply", img, tool, Vector2i(2, 2), Vector2i(5, 4), 1, ROCK)
	var ok := expect(r, Rect2i(2, 2, 4, 3), "rect result")
	ok = ok and expect(img.get_pixel(2, 2).to_rgba32(), ROCK.to_rgba32(), "top-left painted")
	ok = ok and expect(img.get_pixel(5, 4).to_rgba32(), ROCK.to_rgba32(), "bottom-right painted")
	ok = ok and expect(img.get_pixel(1, 2).a, 0.0, "left of rect air")
	ok = ok and expect(img.get_pixel(2, 5).a, 0.0, "below rect air")
	return ok


func test_load_room_keeps_unsaved_matter() -> bool:
	var script: Script = load("res://addons/mm_level_editor/plugin.gd")
	if script == null:
		printerr("plugin.gd missing or unreadable")
		return false
	var packed := ResourceLoader.load("res://levels/rooms/C-01.tscn", "",
			ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if packed == null:
		printerr("C-01.tscn missing or unreadable")
		return false
	var room := packed.instantiate() as Room
	if room == null:
		printerr("C-01.tscn root is not a Room")
		return false
	script._load_room(room)
	var ok := expect(room.editor_matter != null, true, "initial matter loaded")
	if room.editor_matter != null:
		var painted := Color8(1, 2, 3)
		room.editor_matter.set_pixel(0, 0, painted)
		script._load_room(room)
		ok = ok and expect(room.editor_matter.get_pixel(0, 0).to_rgba32(),
				painted.to_rgba32(), "unsaved matter kept")
	room.free()
	return ok


func test_brush_apply_line_size() -> bool:
	var script := brush_script()
	if script == null:
		return false
	var tool := tool_value(script, "LINE")
	if tool < 0:
		return false
	var img := Image.create_empty(10, 10, false, Image.FORMAT_RGBA8)
	var r: Rect2i = script.call("apply", img, tool, Vector2i(0, 5), Vector2i(9, 5), 3, ROCK)
	var ok := expect(r, Rect2i(0, 4, 10, 3), "line result")
	for y in range(4, 7):
		ok = ok and expect(img.get_pixel(5, y).to_rgba32(), ROCK.to_rgba32(), "line row %d" % y)
	ok = ok and expect(img.get_pixel(5, 3).a, 0.0, "above line air")
	ok = ok and expect(img.get_pixel(5, 7).a, 0.0, "below line air")
	return ok
