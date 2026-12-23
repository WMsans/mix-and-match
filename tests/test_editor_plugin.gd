extends RefCounted

var tree: SceneTree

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


func test_mouse_cell_uses_editor_canvas_transform() -> bool:
	var script: Script = load("res://addons/mm_level_editor/plugin.gd")
	if script == null:
		printerr("plugin.gd missing or unreadable")
		return false
	var packed := ResourceLoader.load("res://levels/rooms/C-01.tscn", "",
			ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var room := packed.instantiate() as Room
	tree.root.add_child(room)
	var viewport := room.get_viewport()
	viewport.global_canvas_transform = Transform2D(Vector2(2, 0), Vector2(0, 2), Vector2(10, 20))
	var cell: Vector2i = script.call("_mouse_cell", room, Vector2(16.5, 28.5))
	viewport.global_canvas_transform = Transform2D.IDENTITY
	room.free()
	return expect(cell, Vector2i(3, 4), "mouse cell with pan/zoom")


func test_world_view_loads() -> bool:
	var script: Script = load("res://addons/mm_level_editor/world_view.gd")
	if script == null:
		printerr("world_view.gd missing or unreadable")
		return false
	if not script.can_instantiate():
		printerr("world_view.gd cannot be instantiated")
		return false
	return true


func test_world_view_fills_host() -> bool:
	var host := Control.new()
	host.size = Vector2(400, 300)
	tree.root.add_child(host)
	var view := WorldView.new()
	host.add_child(view)
	await tree.process_frame
	return expect(view.size, Vector2(400, 300), "world view fills host")


func test_world_view_refresh_runs_check() -> bool:
	var view := WorldView.new()
	tree.root.add_child(view)
	await tree.process_frame
	view._item_list.add_item("stale: previous result")
	view.refresh()
	for index in view._item_list.item_count:
		if view._item_list.get_item_text(index).begins_with("stale"):
			printerr("check list kept stale entry after refresh")
			return false
	return true


func test_hit_modes() -> bool:
	var script: Script = load("res://addons/mm_level_editor/world_view.gd")
	if script == null:
		printerr("world_view.gd missing or unreadable")
		return false
	var screens := Rect2i(1, 1, 2, 1)
	var cell := Vector2(48, 27)
	var ok := expect(script.call("hit", screens, cell, Vector2(96, 40.5)), "move", "centre")
	ok = ok and expect(script.call("hit", screens, cell, Vector2(49, 40)), "left", "left edge")
	ok = ok and expect(script.call("hit", screens, cell, Vector2(143, 54)), "bottom_right",
			"bottom-right corner")
	return ok


func test_drag_rect_min_size() -> bool:
	var script: Script = load("res://addons/mm_level_editor/world_view.gd")
	if script == null:
		printerr("world_view.gd missing or unreadable")
		return false
	var result: Variant = script.call("drag_rect", Rect2i(4, 3, 2, 1), "right", Vector2i(-5, 0))
	return expect(result, Rect2i(4, 3, 1, 1), "right resize clamped to width 1")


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
