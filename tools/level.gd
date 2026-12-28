extends SceneTree
## Agent command line for levels:
##   godot --headless --path . -s res://tools/level.gd -- [--levels <dir>] <command> [args...]
## Run with no command to print this help. Default levels dir is res://levels.
## Read commands:
##   world
##   room <id> [--scale N] [--sketch]
##   cells <id> <x> <y> <w> <h> [--sketch]
##   render <id> <out.png> [--scale N] [--sketch]
## Matter:
##   paint <id> <material|air> rect <x> <y> <w> <h>
##   paint <id> <material|air> line <x1> <y1> <x2> <y2> <width>
##   paint <id> <material|air> circle <x> <y> <r>
##   paint <id> <material|air> poly <x1> <y1> <x2> <y2> <x3> <y3> ...
##   paint <id> <material|air> blob <x1> <y1> <x2> <y2> <x3> <y3> ...   (smooth curve through the points)
##   paint <id> <material|air> fill <x> <y>
##   sketch <id> <material|smooth|air> <any paint shape>   (smooth: bedrock, edge kept as drawn)
##   stamp <id> <x> <y> <file> [--scale N]
##   roughen <id> [--force]   (sketch -> natural rock in the room's PNG; lists ISSUEs, exit code 2)
##   roughen <id> --area <x> <y> <w> <h> [--amount 0..1] [--seed n] [--force]   (redo one part; 0 = as sketched)
##   roughen <id> --check   (list the room's issues, change nothing)
## Nodes (kinds: entrance word slot door lift crate spring light skylight crusher grate beacon):
##   add <id> <kind> <x> <y> [field=value ...] [--name N]
##   set <id> <node> field=value ...
##   move <id> <node> <x> <y>
##   rename <id> <node> <new>
##   remove <id> <node>
## Rooms:
##   new <id> sx sy sw sh
##   move-room <id> sx sy
##   resize <id> sx sy sw sh [--force]
##   delete <id>
## Batch:
##   batch <file>
## Playtest:
##   play <route file | room id | all> [--trace] [--shots <dir>]   (routes: <levels dir>/routes/<room id>/<name>.txt)
##   play help   (the steps of a route)
##   (to play a route's setup yourself, windowed: -s res://tools/playtest.gd -- <route file>)

const MATERIAL_SET := "res://game/materials/material_set.tres"
const CheckLevels := preload("res://tools/check_levels.gd")
const READ_COMMANDS := ["world", "room", "cells", "render"]

const HELP := """Agent command line for levels:
  godot --headless --path . -s res://tools/level.gd -- [--levels <dir>] <command> [args...]
Default levels dir is res://levels. Run with no command to print this help.
Read commands:
  world
  room <id> [--scale N] [--sketch]
  cells <id> <x> <y> <w> <h> [--sketch]
  render <id> <out.png> [--scale N] [--sketch]
Matter:
  paint <id> <material|air> rect <x> <y> <w> <h>
  paint <id> <material|air> line <x1> <y1> <x2> <y2> <width>
  paint <id> <material|air> circle <x> <y> <r>
  paint <id> <material|air> poly <x1> <y1> <x2> <y2> <x3> <y3> ...
  paint <id> <material|air> blob <x1> <y1> <x2> <y2> <x3> <y3> ...   (smooth curve through the points)
  paint <id> <material|air> fill <x> <y>
  sketch <id> <material|smooth|air> <any paint shape>   (smooth: bedrock, edge kept as drawn)
  stamp <id> <x> <y> <file> [--scale N]
  roughen <id> [--force]   (sketch -> natural rock in the room's PNG; lists ISSUEs, exit code 2)
  roughen <id> --area <x> <y> <w> <h> [--amount 0..1] [--seed n] [--force]   (redo one part; 0 = as sketched)
  roughen <id> --check   (list the room's issues, change nothing)
Nodes (kinds: entrance word slot door lift crate spring light skylight crusher grate beacon):
  add <id> <kind> <x> <y> [field=value ...] [--name N]
  set <id> <node> field=value ...
  move <id> <node> <x> <y>
  rename <id> <node> <new>
  remove <id> <node>
Rooms:
  new <id> sx sy sw sh
  move-room <id> sx sy
  resize <id> sx sy sw sh [--force]
  delete <id>
Batch:
  batch <file>
Playtest:
  play <route file | room id | all> [--trace] [--shots <dir>]   (routes: <levels dir>/routes/<room id>/<name>.txt)
  play help   (the steps of a route)
  (to play a route's setup yourself, windowed: -s res://tools/playtest.gd -- <route file>)
"""


static func run_command(session: LevelSession, args: PackedStringArray, out: PackedStringArray) -> String:
	if args.is_empty():
		return "no command"
	var cmd := args[0]
	var rest := args.slice(1)
	match cmd:
		"world":
			return _cmd_world(session, out)
		"room":
			return _cmd_room(session, rest, out)
		"cells":
			return _cmd_cells(session, rest, out)
		"render":
			return _cmd_render(session, rest, out)
		"paint":
			return _cmd_paint(session, rest)
		"sketch":
			return _cmd_sketch(session, rest)
		"roughen":
			return _cmd_roughen(session, rest)
		"stamp":
			return _cmd_stamp(session, rest)
		"add":
			return _cmd_add(session, rest)
		"set":
			return _cmd_set(session, rest)
		"move":
			return _cmd_move(session, rest)
		"rename":
			return _cmd_rename(session, rest)
		"remove":
			return _cmd_remove(session, rest)
		"new":
			return _cmd_new(session, rest)
		"move-room":
			return _cmd_move_room(session, rest)
		"resize":
			return _cmd_resize(session, rest)
		"delete":
			return _cmd_delete(session, rest)
		"batch":
			return _cmd_batch(session, rest, out)
		_:
			return "unknown command '%s'" % cmd


static func _cmd_world(session: LevelSession, out: PackedStringArray) -> String:
	var screens := {}
	for id: String in session.room_ids():
		var room := session.room(StringName(id))
		if room != null:
			screens[StringName(id)] = room.screens
	out.append("world:")
	out.append_array(Mockup.world_map(session.world, screens))
	out.append("palette:")
	out.append_array(Mockup.legend(session.world.palette))
	out.append("start: %s %s" % [session.world.start_room, session.world.start_entrance])
	var result := _load_result(session.dir)
	for text in result.errors:
		out.append("ERROR " + text)
	for text in result.warnings:
		out.append("WARN " + text)
	if result.ok():
		out.append("OK")
	return ""


static func _cmd_room(session: LevelSession, args: PackedStringArray, out: PackedStringArray) -> String:
	if args.size() < 1:
		return "room: expected <id> [--scale N]"
	var id := args[0]
	var scale := 8
	var sketch := false
	var i := 1
	while i < args.size():
		if args[i] == "--scale":
			if i + 1 >= args.size():
				return "room: missing scale"
			scale = args[i + 1].to_int()
			i += 2
		elif args[i] == "--sketch":
			sketch = true
			i += 1
		else:
			return "room: unknown argument '%s'" % args[i]
	if scale <= 0:
		return "room: scale must be positive"
	var room := session.room(StringName(id))
	if room == null:
		return "no room '%s'" % id
	var img := session.sketch(StringName(id)) if sketch else session.matter(StringName(id))
	if img == null:
		return "room '%s' has no %s" % [id, "sketch" if sketch else "matter PNG"]
	var screens := room.screens
	out.append("room %s screens (%d,%d,%d,%d) size %dx%d cells" % [id,
			screens.position.x, screens.position.y, screens.size.x, screens.size.y,
			img.get_width(), img.get_height()])
	out.append("nodes:")
	for child in room.get_children():
		if _is_format_node(child):
			out.append(_node_line(child))
	out.append("map (%d cells per char):" % scale)
	out.append_array(Mockup.room_map(room, img, _shown_palette(session, sketch),
			Rect2i(Vector2i.ZERO, img.get_size()), scale))
	out.append("legend:")
	out.append_array(Mockup.legend(_shown_palette(session, sketch)))
	return ""


static func _cmd_cells(session: LevelSession, args: PackedStringArray, out: PackedStringArray) -> String:
	var sketch := args.size() == 6 and args[5] == "--sketch"
	if args.size() != 5 and not sketch:
		return "cells: expected <id> <x> <y> <w> <h> [--sketch]"
	var id := args[0]
	var x := args[1].to_int()
	var y := args[2].to_int()
	var w := args[3].to_int()
	var h := args[4].to_int()
	var room := session.room(StringName(id))
	if room == null:
		return "no room '%s'" % id
	if w <= 0 or h <= 0 or w > 200 or h > 200:
		return "area larger than 200x200"
	var img := session.sketch(StringName(id)) if sketch else session.matter(StringName(id))
	if img == null:
		return "room '%s' has no %s" % [id, "sketch" if sketch else "matter PNG"]
	out.append("cells %s (%d,%d) %dx%d:" % [id, x, y, w, h])
	out.append_array(Mockup.room_map(room, img, _shown_palette(session, sketch), Rect2i(x, y, w, h), 1))
	out.append("legend:")
	out.append_array(Mockup.legend(_shown_palette(session, sketch)))
	return ""


static func _cmd_render(session: LevelSession, args: PackedStringArray, out: PackedStringArray) -> String:
	if args.size() < 2:
		return "render: expected <id> <out.png> [--scale N]"
	var id := args[0]
	var path := args[1]
	var scale := 2
	var sketch := false
	var i := 2
	while i < args.size():
		if args[i] == "--scale":
			if i + 1 >= args.size():
				return "render: missing scale"
			scale = args[i + 1].to_int()
			i += 2
		elif args[i] == "--sketch":
			sketch = true
			i += 1
		else:
			return "render: unknown argument '%s'" % args[i]
	if scale <= 0:
		return "render: scale must be positive"
	var room := session.room(StringName(id))
	if room == null:
		return "no room '%s'" % id
	var img := session.sketch(StringName(id)) if sketch else session.matter(StringName(id))
	if img == null:
		return "room '%s' has no %s" % [id, "sketch" if sketch else "matter PNG"]
	var preview := Mockup.preview(room, img, scale)
	var err := preview.save_png(ProjectSettings.globalize_path(path))
	if err != OK:
		return "render: could not write '%s'" % path
	out.append("legend:")
	for kind: String in Mockup.KIND_COLORS:
		out.append("%s %s" % [kind, (Mockup.KIND_COLORS[kind] as Color).to_html(false)])
	return ""


## The palette for maps; a sketch's also names `smooth`.
static func _shown_palette(session: LevelSession, sketch: bool) -> Dictionary:
	var palette: Dictionary = session.world.palette.duplicate()
	if sketch:
		palette[LevelSession.SMOOTH] = &"smooth"
	return palette


static func _cmd_paint(session: LevelSession, args: PackedStringArray) -> String:
	if args.size() < 3:
		return "paint: expected <id> <material> <shape> ..."
	var id := args[0]
	var material := args[1]
	var room := session.room(StringName(id))
	if room == null:
		return "no room '%s'" % id
	var img := session.matter(StringName(id))
	if img == null:
		return "room '%s' has no matter PNG" % id
	var found: Variant = _material_color(session.world, material)
	if typeof(found) == TYPE_NIL:
		return "unknown material '%s'" % material
	var color: Color = found
	var err := _paint_shape(img, color, args.slice(2), "paint")
	if err == "":
		session.mark_changed(StringName(id))
	return err


static func _cmd_sketch(session: LevelSession, args: PackedStringArray) -> String:
	if args.size() < 3:
		return "sketch: expected <id> <material|smooth|air> <shape> ..."
	var id := StringName(args[0])
	if session.room(id) == null:
		return "no room '%s'" % id
	var color: Variant = LevelSession.SMOOTH if args[1] == "smooth" else _material_color(session.world, args[1])
	if typeof(color) == TYPE_NIL:
		return "unknown material '%s'" % args[1]
	var is_new := session.sketch(id) == null
	var err := _paint_shape(session.sketch(id, true), color, args.slice(2), "sketch")
	if err == "":
		session.mark_sketch_changed(id)
	elif is_new:
		session.drop_sketch(id)
	return err


## What is wrong afterwards is in session.issues, printed when the whole command or batch is done.
static func _cmd_roughen(session: LevelSession, args: PackedStringArray) -> String:
	if args.is_empty():
		return "roughen: expected <id> [--force | --check]"
	var id := StringName(args[0])
	if args.size() == 2 and args[1] == "--check":
		return session.check(id)
	var force := false
	var area := Rect2i()
	var amount := 1.0
	var seed := -1
	var has_area := false
	var tuned := false
	var i := 1
	while i < args.size():
		match args[i]:
			"--force":
				force = true
			"--area":
				var n := args.slice(i + 1, i + 5)
				if n.size() != 4 or not Array(n).all(func(t: String) -> bool: return t.is_valid_int()):
					return "roughen: --area needs x y w h"
				area = Rect2i(n[0].to_int(), n[1].to_int(), n[2].to_int(), n[3].to_int())
				has_area = true
				i += 4
			"--amount":
				if i + 1 >= args.size() or not args[i + 1].is_valid_float() or absf(args[i + 1].to_float() - 0.5) > 0.5:
					return "roughen: --amount is 0 to 1"
				amount = args[i + 1].to_float()
				tuned = true
				i += 1
			"--seed":
				if i + 1 >= args.size() or not args[i + 1].is_valid_int() or args[i + 1].to_int() < 0:
					return "roughen: --seed is a whole number"
				seed = args[i + 1].to_int()
				tuned = true
				i += 1
			_:
				return "roughen: unknown argument '%s'" % args[i]
		i += 1
	if tuned and not has_area:
		return "roughen: --amount and --seed need --area"
	if has_area and (area.size.x <= 0 or area.size.y <= 0):
		return "area is outside the room"
	return session.roughen(id, force, area, amount, seed)


## Paints `args` = [shape, numbers...]; `cmd` names the command in errors.
static func _paint_shape(img: Image, color: Color, args: PackedStringArray, cmd: String) -> String:
	var shape := args[0]
	var coords := args.slice(1)
	var painted := Rect2i()
	match shape:
		"rect":
			if coords.size() != 4:
				return cmd + ": rect needs x y w h"
			painted = MatterPaint.rect(img, Rect2i(coords[0].to_int(), coords[1].to_int(),
					coords[2].to_int(), coords[3].to_int()), color)
		"line":
			if coords.size() != 5:
				return cmd + ": line needs x1 y1 x2 y2 width"
			painted = MatterPaint.line(img, Vector2i(coords[0].to_int(), coords[1].to_int()),
					Vector2i(coords[2].to_int(), coords[3].to_int()), coords[4].to_int(), color)
		"circle":
			if coords.size() != 3:
				return cmd + ": circle needs x y r"
			painted = MatterPaint.circle(img, Vector2i(coords[0].to_int(), coords[1].to_int()),
					coords[2].to_int(), color)
		"poly", "blob":
			if coords.size() < 6 or coords.size() % 2 != 0:
				return "%s: %s needs at least 3 x y pairs" % [cmd, shape]
			var points := PackedVector2Array()
			for i in range(0, coords.size(), 2):
				points.append(Vector2(coords[i].to_float(), coords[i + 1].to_float()))
			painted = MatterPaint.poly(img, points, color) if shape == "poly" else MatterPaint.blob(img, points, color)
		"fill":
			if coords.size() != 2:
				return cmd + ": fill needs x y"
			var start := Vector2i(coords[0].to_int(), coords[1].to_int())
			if start.x < 0 or start.y < 0 or start.x >= img.get_width() or start.y >= img.get_height():
				return "shape is outside the room"
			painted = MatterPaint.fill(img, start, color)
		_:
			return "%s: unknown shape '%s'" % [cmd, shape]
	if painted.size == Vector2i.ZERO:
		return "shape is outside the room"
	return ""


static func _cmd_stamp(session: LevelSession, args: PackedStringArray) -> String:
	if args.size() < 4:
		return "stamp: expected <id> <x> <y> <file> [--scale N]"
	var id := args[0]
	var at := Vector2i(args[1].to_int(), args[2].to_int())
	var path := args[3]
	var scale := 1
	var i := 4
	while i < args.size():
		if args[i] == "--scale":
			if i + 1 >= args.size():
				return "stamp: missing scale"
			scale = args[i + 1].to_int()
			i += 2
		else:
			return "stamp: unknown argument '%s'" % args[i]
	if scale <= 0:
		return "stamp: scale must be positive"
	var room := session.room(StringName(id))
	if room == null:
		return "no room '%s'" % id
	var img := session.matter(StringName(id))
	if img == null:
		return "room '%s' has no matter PNG" % id
	if not FileAccess.file_exists(path):
		return "stamp: could not read '%s'" % path
	var text := FileAccess.get_file_as_string(path).replace("\r\n", "\n").replace("\r", "\n")
	var lines := PackedStringArray()
	for entry in text.split("\n"):
		lines.append(entry)
	while not lines.is_empty() and lines[lines.size() - 1] == "":
		lines.remove_at(lines.size() - 1)
	var err := Mockup.stamp(img, session.world.palette, lines, at, scale)
	if err != "":
		return err
	session.mark_changed(StringName(id))
	return ""


static func _cmd_add(session: LevelSession, args: PackedStringArray) -> String:
	if args.size() < 4:
		return "add: expected <id> <kind> <x> <y> [field=value ...] [--name N]"
	var id := args[0]
	var kind := args[1]
	var x := args[2].to_int()
	var y := args[3].to_int()
	var room := session.room(StringName(id))
	if room == null:
		return "no room '%s'" % id
	var node := _new_object(kind)
	if node == null:
		return "unknown kind '%s'" % kind
	var node_name := ""
	var raw_fields := PackedStringArray()
	var i := 4
	while i < args.size():
		var token := args[i]
		if token == "--name":
			if i + 1 >= args.size():
				node.free()
				return "add: missing name"
			node_name = args[i + 1]
			i += 2
		elif token.begins_with("--"):
			node.free()
			return "add: unknown option '%s'" % token
		else:
			raw_fields.append(token)
			i += 1
	var parsed: Array = []
	var err := _parse_assignments(node, kind, raw_fields, parsed)
	if err != "":
		node.free()
		return err
	var bounds := Rect2i(Vector2i.ZERO, room.screens.size * session.world.screen_size)
	if not bounds.has_point(Vector2i(x, y)):
		node.free()
		return "position (%d,%d) outside the room" % [x, y]
	(node as Node2D).position = Vector2(x, y)
	for item: Array in parsed:
		node.set(item[0], item[1])
	node.name = node_name if node_name != "" else kind.capitalize()
	room.add_child(node, true)
	node.owner = room
	session.mark_changed(StringName(id))
	return ""


static func _cmd_set(session: LevelSession, args: PackedStringArray) -> String:
	if args.size() < 3:
		return "set: expected <id> <node> field=value ..."
	var id := args[0]
	var node_name := args[1]
	var room := session.room(StringName(id))
	if room == null:
		return "no room '%s'" % id
	var node := _find_node(room, node_name)
	if node == null:
		return "no node '%s'" % node_name
	var parsed: Array = []
	var err := _parse_assignments(node, _kind_of(node), args.slice(2), parsed)
	if err != "":
		return err
	for item: Array in parsed:
		node.set(item[0], item[1])
	session.mark_changed(StringName(id))
	return ""


static func _cmd_move(session: LevelSession, args: PackedStringArray) -> String:
	if args.size() != 4:
		return "move: expected <id> <node> <x> <y>"
	var id := args[0]
	var room := session.room(StringName(id))
	if room == null:
		return "no room '%s'" % id
	var node := _find_node(room, args[1])
	if node == null:
		return "no node '%s'" % args[1]
	var x := args[2].to_int()
	var y := args[3].to_int()
	var bounds := Rect2i(Vector2i.ZERO, room.screens.size * session.world.screen_size)
	if not bounds.has_point(Vector2i(x, y)):
		return "position (%d,%d) outside the room" % [x, y]
	(node as Node2D).position = Vector2(x, y)
	session.mark_changed(StringName(id))
	return ""


static func _cmd_rename(session: LevelSession, args: PackedStringArray) -> String:
	if args.size() != 3:
		return "rename: expected <id> <node> <new>"
	var id := args[0]
	var room := session.room(StringName(id))
	if room == null:
		return "no room '%s'" % id
	var node := _find_node(room, args[1])
	if node == null:
		return "no node '%s'" % args[1]
	if args[2].is_empty():
		return "rename: empty name"
	node.name = args[2]
	session.mark_changed(StringName(id))
	return ""


static func _cmd_remove(session: LevelSession, args: PackedStringArray) -> String:
	if args.size() != 2:
		return "remove: expected <id> <node>"
	var id := args[0]
	var room := session.room(StringName(id))
	if room == null:
		return "no room '%s'" % id
	var node := _find_node(room, args[1])
	if node == null:
		return "no node '%s'" % args[1]
	room.remove_child(node)
	node.free()
	session.mark_changed(StringName(id))
	return ""


static func _cmd_new(session: LevelSession, args: PackedStringArray) -> String:
	if args.size() != 5:
		return "new: expected <id> sx sy sw sh"
	return session.new_room(StringName(args[0]), Rect2i(args[1].to_int(), args[2].to_int(),
			args[3].to_int(), args[4].to_int()))


static func _cmd_move_room(session: LevelSession, args: PackedStringArray) -> String:
	if args.size() != 3:
		return "move-room: expected <id> sx sy"
	var id := args[0]
	if session.room(StringName(id)) == null:
		return "no room '%s'" % id
	return session.move_room(StringName(id), Vector2i(args[1].to_int(), args[2].to_int()))


static func _cmd_resize(session: LevelSession, args: PackedStringArray) -> String:
	if args.size() < 5:
		return "resize: expected <id> sx sy sw sh [--force]"
	var id := args[0]
	if session.room(StringName(id)) == null:
		return "no room '%s'" % id
	var force := false
	for i in range(5, args.size()):
		if args[i] == "--force":
			force = true
		else:
			return "resize: unknown argument '%s'" % args[i]
	return session.resize_room(StringName(id), Rect2i(args[1].to_int(), args[2].to_int(),
			args[3].to_int(), args[4].to_int()), force)


static func _cmd_delete(session: LevelSession, args: PackedStringArray) -> String:
	if args.size() != 1:
		return "delete: expected <id>"
	var id := args[0]
	if session.room(StringName(id)) == null:
		return "no room '%s'" % id
	return session.delete_room(StringName(id))


static func _cmd_batch(session: LevelSession, args: PackedStringArray, out: PackedStringArray) -> String:
	if args.size() != 1:
		return "batch: expected <file>"
	var path := args[0]
	if not FileAccess.file_exists(path):
		return "batch: could not read '%s'" % path
	var text := FileAccess.get_file_as_string(path)
	var lines := text.split("\n")
	for i in lines.size():
		var line := lines[i].strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		var tokens := PackedStringArray()
		for part in line.replace("\t", " ").split(" ", false):
			tokens.append(part)
		if tokens.is_empty():
			continue
		var cmd := tokens[0]
		if cmd == "batch":
			return "line %d: batch: nested batch not allowed" % (i + 1)
		if READ_COMMANDS.has(cmd):
			return "line %d: batch: read command '%s' not allowed" % [i + 1, cmd]
		var err := run_command(session, tokens, out)
		if err != "":
			return "line %d: %s" % [i + 1, err]
	return ""


## Plays routes and prints the report as it goes; the exit code.
static func _play(session: LevelSession, args: PackedStringArray) -> int:
	if args == PackedStringArray(["help"]):
		print(Route.HELP)
		return 0
	var player := PlayRoutes.new(ProjectSettings.globalize_path(session.dir))
	var trace := false
	var refused := "" if not args.is_empty() else "expected <route file | room id | all>"
	var i := 1
	while i < args.size():
		if args[i] == "--trace":
			trace = true
		elif args[i] == "--shots" and i + 1 < args.size():
			player.shots = ProjectSettings.globalize_path(args[i + 1])
			DirAccess.make_dir_recursive_absolute(player.shots)
			i += 1
		else:
			refused = "unknown argument '%s'" % args[i]
		i += 1
	var files := player.find(args[0]) if refused == "" else PackedStringArray()
	if refused == "" and files.is_empty():
		refused = "no routes for '%s'" % args[0]
	if refused != "":
		print("REFUSED play: " + refused)
		return 1
	var results := player.play(files)
	var failed := 0
	for k in files.size():
		failed += int(not results[k].ok)
		print("\n".join(player.report(files[k], results[k], session)))
		if trace:
			print("\n".join(player.trace(results[k].path, session)))
	for note in player.notes:
		print("NOTE " + note)
	print("%d routes, %d failed" % [files.size(), failed])
	return 1 if failed else 0


static func _exported_props(node: Node) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for prop: Dictionary in node.get_property_list():
		var usage: int = int(prop.usage)
		if (usage & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0 and (usage & PROPERTY_USAGE_EDITOR) != 0:
			result.append(prop)
	return result


static func _node_line(node: Node) -> String:
	var pos := Vector2i((node as Node2D).position)
	var line := "  %s %s (%d,%d)" % [node.name, _kind_of(node), pos.x, pos.y]
	for prop: Dictionary in _exported_props(node):
		line += " %s=%s" % [prop.name, var_to_str(node.get(prop.name))]
	return line


static func _parse_assignments(node: Node, kind: String, tokens: PackedStringArray,
		out: Array) -> String:
	for token in tokens:
		var eq := token.find("=")
		if eq <= 0:
			return "expected field=value, got '%s'" % token
		var field := token.substr(0, eq)
		var raw := token.substr(eq + 1)
		var prop: Dictionary = _find_export(node, field)
		if prop.is_empty():
			return "unknown field '%s' on %s" % [field, kind]
		var value: Variant = _parse_value(raw)
		var expected: int = int(prop.type)
		var actual := typeof(value)
		if expected == TYPE_STRING_NAME and actual != TYPE_STRING_NAME:  # text=1 is the word 1
			value = StringName(value if actual == TYPE_STRING else raw)
			actual = TYPE_STRING_NAME
		if actual != expected:
			return "field '%s' wants %s" % [field, type_string(expected)]
		out.append([prop.name, value])
	return ""


static func _find_export(node: Node, field: String) -> Dictionary:
	for prop: Dictionary in _exported_props(node):
		if prop.name == field:
			return prop
	return {}


static func _parse_value(raw: String) -> Variant:
	var value: Variant = str_to_var(raw)
	if value == null and raw != "null":
		return raw
	return value


static func _find_node(room: Room, node_name: String) -> Node:
	for child in room.get_children():
		if String(child.name) == node_name and _is_format_node(child):
			return child
	return null


static func _is_format_node(node: Node) -> bool:
	return node is RoomEntrance or node is RoomWord or node is RoomSlot or node is RoomObject


static func _kind_of(node: Node) -> String:
	if node is RoomEntrance:
		return "entrance"
	if node is RoomWord:
		return "word"
	if node is RoomSlot:
		return "slot"
	if node is RoomDoor:
		return "door"
	if node is RoomLift:
		return "lift"
	if node is RoomCrate:
		return "crate"
	if node is RoomSpring:
		return "spring"
	if node is RoomCrusher:
		return "crusher"
	if node is RoomGrate:
		return "grate"
	if node is RoomBeacon:
		return "beacon"
	if node is RoomSkylight:
		return "skylight"
	if node is RoomLight:
		return "light"
	return ""


## An instance of the scene of `kind`, null for an unknown kind.
static func _new_object(kind: String) -> Node:
	for folder: String in ["objects", "words"]:
		var path := "res://game/%s/%s/%s.tscn" % [folder, kind, kind]
		if ResourceLoader.exists(path):
			return (load(path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	return null


static func _material_color(world: WorldData, material: String) -> Variant:
	if material == "air":
		return Color(0, 0, 0, 0)
	for color: Color in world.palette:
		if String(world.palette[color]) == material:
			return color
	return null


static func _load_result(dir: String) -> LevelLoader.Result:
	var set: PixelMaterialSet = load(MATERIAL_SET)
	var names := PackedStringArray()
	if set != null:
		names = CheckLevels.material_names(set)
	return LevelLoader.load_levels(dir, names)


func _initialize() -> void:
	var argv := OS.get_cmdline_user_args()
	var dir := "res://levels"
	var i := 0
	while i < argv.size() and argv[i] == "--levels":
		if i + 1 >= argv.size():
			print("REFUSED --levels: missing directory")
			quit(1)
			return
		dir = argv[i + 1]
		i += 2
	if i >= argv.size():
		print(HELP)
		quit(0)
		return
	var command_args := argv.slice(i)
	var command_line := " ".join(command_args)
	var session := LevelSession.open(dir)
	if session == null:
		print("REFUSED world: world.tres missing or unreadable")
		quit(1)
		return
	if command_args[0] == "play":
		quit(_play(session, command_args.slice(1)))
		return
	var out := PackedStringArray()
	var err := run_command(session, command_args, out)
	out.append_array(session.issues)
	for line in out:
		print(line)
	if err != "":
		print("REFUSED " + err)
		quit(1)
		return
	if READ_COMMANDS.has(command_args[0]) or "--check" in command_args:
		quit(0 if session.issues.is_empty() else 2)
		return
	var commit_err := session.commit()
	if commit_err != "":
		print("REFUSED " + commit_err)
		quit(1)
		return
	print("changed: " + command_line)
	var result := _load_result(dir)
	for text in result.errors:
		print("ERROR " + text)
	for text in result.warnings:
		print("WARN " + text)
	var clean := result.ok() and session.issues.is_empty()
	if clean:
		print("OK")
	quit(0 if clean else 2)
