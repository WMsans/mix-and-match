class_name PlayRoutes
extends RefCounted
## Plays route files, each in its own game process, a few at a time.

const TAIL := 180  # ticks of movement shown for a failure: 3 seconds

var levels_dir: String  # an absolute path
var child := "res://tools/play_child.gd"
## Wall-clock seconds one route may take before its process is stopped.
var time_limit := 120.0
## Folder for `shot` steps' pictures; "" = none are taken.
var shots := ""
var xvfb := "xvfb-run"
## Things to tell besides the results.
var notes := PackedStringArray()


func _init(dir: String) -> void:
	levels_dir = dir


## The routes `what` names: "all", a room id or a file; by name.
func find(what: String) -> PackedStringArray:
	if what.ends_with(".txt"):
		return PackedStringArray([ProjectSettings.globalize_path(what)]) if FileAccess.file_exists(what) else PackedStringArray()
	var out := PackedStringArray()
	var routes := levels_dir.path_join("routes")
	if DirAccess.dir_exists_absolute(routes):
		for room in DirAccess.get_directories_at(routes):
			if what in ["all", room]:
				for file in DirAccess.get_files_at(routes.path_join(room)):
					if file.ends_with(".txt"):
						out.append(routes.path_join(room).path_join(file))
	out.sort()
	return out


static func title(file: String) -> String:
	return file.get_base_dir().get_file() + "/" + file.get_file().get_basename()


## One result per file, in order: RouteRunner.run's, plus `source`. Script errors while playing are failures.
func play(files: PackedStringArray) -> Array[Dictionary]:
	var pictures := shots != ""
	if pictures and OS.execute("which", [xvfb]) != 0:
		notes.append("pictures skipped: '%s' is not installed" % xvfb)
		pictures = false
	var results: Array[Dictionary] = []
	results.resize(files.size())
	var work := OS.get_user_data_dir().path_join("play-%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(work)
	var at_once := clampi(OS.get_processor_count() / 2, 1, 4)
	var running := {}  # index -> [pid, started, slot]
	var next := 0
	while next < files.size() or not running.is_empty():
		while next < files.size() and running.size() < at_once:
			var source := FileAccess.get_file_as_string(files[next])
			var route := Route.parse(source)
			if route.errors.is_empty():
				var slot := 0  # not the index: a slow route may still be on screen 0 when the ninth starts
				while running.values().any(func(r: Array) -> bool: return r[2] == slot):
					slot += 1
				running[next] = [_start(files[next], work.path_join(str(next)), slot, pictures), Time.get_ticks_msec(), slot]
			else:
				results[next] = {ok = false, step = 0, tick = 0, text = "; ".join(route.errors), path = PackedVector2Array(), source = source}
			next += 1
		for i: int in running.keys():
			var over := Time.get_ticks_msec() - int(running[i][1]) > time_limit * 1000.0
			if OS.is_process_running(running[i][0]) and not over:
				continue
			if over and OS.is_process_running(running[i][0]):
				OS.kill(running[i][0])
				results[i] = {ok = false, step = 0, tick = 0, text = "the game hung and was stopped", path = PackedVector2Array()}
			else:
				results[i] = _read(work.path_join(str(i)))
			results[i].source = FileAccess.get_file_as_string(files[i])
			running.erase(i)
		OS.delay_msec(10)
	for file in DirAccess.get_files_at(work):
		DirAccess.remove_absolute(work.path_join(file))
	DirAccess.remove_absolute(work)
	return results


func _start(file: String, out: String, slot: int, pictures: bool) -> int:
	var args := ["--fixed-fps", "60", "--path", ProjectSettings.globalize_path("res://"), "--log-file", out + ".log", "-s", child,
			"--", levels_dir, file, out]
	if not pictures:
		return OS.create_process(OS.get_executable_path(), ["--headless"] + args)
	args.append(shots.path_join(title(file).replace("/", "-") + "-"))
	# A screen number of its own: `xvfb-run -a` picks the same one twice when two start together.
	var screen := 100 + (OS.get_process_id() % 4000) * 8 + slot
	return OS.create_process(xvfb, ["-n", str(screen), OS.get_executable_path()] + args)


func _read(out: String) -> Dictionary:
	var log := FileAccess.get_file_as_string(out + ".log")
	var error := ""
	for line in log.split("\n"):
		if line.contains("SCRIPT ERROR") and error == "":
			error = line.strip_edges()
	var file := FileAccess.open(out, FileAccess.READ)
	if file == null:
		var why := error if error else "\n".join(log.strip_edges().split("\n").slice(-3))
		return {ok = false, step = 0, tick = 0, text = "the game stopped without a result: " + why, path = PackedVector2Array()}
	var result: Dictionary = file.get_var()
	if result.ok and error:
		result.ok = false
		result.text = error
	return result


## The report lines for one result; with a `session`, also the room maps with the path on them.
func report(file: String, r: Dictionary, session: LevelSession = null) -> PackedStringArray:
	var out := PackedStringArray()
	if r.ok:
		out.append("PASS %s (%.1f s)" % [title(file), r.tick / 60.0])
	else:
		var where := ""
		if r.step > 0:
			where = "line %d '%s': " % [r.step, String(r.source).split("\n")[r.step - 1].get_slice("#", 0).strip_edges()]
		out.append("FAIL %s: %s%s" % [title(file), where, r.text])
		if r.tick > 0:
			var origin := _origin(session, r.room)
			out.append("  tick %d, room %s, feet %s" % [r.tick, r.room, _cell(r.at - origin)])
			out.append("  live: " + ", ".join(r.live))
			var tail := PackedStringArray()
			for i in range(maxi(r.path.size() - TAIL, 0), r.path.size(), 15):
				tail.append(_cell(r.path[i] - origin))
			out.append("  last 3 seconds: " + " ".join(tail))
	return out


static func _cell(p: Vector2) -> String:
	return "(%d,%d)" % [roundi(p.x), roundi(p.y)]


func _origin(session: LevelSession, id: StringName) -> Vector2:
	var room := session.room(id) if session else null
	return Vector2(room.screens.position * session.world.screen_size) if room else Vector2.ZERO


## Each room the path went through as a character map, `o` where the player's feet were.
func trace(path: PackedVector2Array, session: LevelSession) -> PackedStringArray:
	const SCALE := 8
	var out := PackedStringArray()
	for id in session.room_ids():
		var room := session.room(StringName(id))
		var size := room.screens.size * session.world.screen_size
		var area := Rect2(_origin(session, StringName(id)), size)
		var lines := PackedStringArray()
		for p in path:
			var feet := p - Vector2(0, 1)  # the cell stood in, not the floor
			if not area.has_point(feet):
				continue
			if lines.is_empty():
				lines = Mockup.room_map(room, session.matter(StringName(id)), session.world.palette, Rect2i(Vector2i.ZERO, size), SCALE)
			var at := Vector2i((feet - area.position) / SCALE)
			lines[at.y][at.x] = "o"
		if not lines.is_empty():
			out.append("room %s (%d cells per char, o = the player):" % [id, SCALE])
			out.append_array(lines)
	return out
