extends RefCounted
## `play` in tools/level.gd: every route in its own game process, and a report an agent can act on.

const Fixture := preload("res://tests/level_fixture.gd")
const Level := preload("res://tools/level.gd")
const DIR := "user://lv/play"


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


## Three 64x96 screens with a floor (feet y 92), gravity, a pool and a loose word; `routes` by path.
func _write(routes: Dictionary) -> void:
	Fixture.write_valid(DIR, 3, 96)
	for sub in DirAccess.get_directories_at(DIR + "/routes") if DirAccess.dir_exists_absolute(DIR + "/routes") else PackedStringArray():
		for file in DirAccess.get_files_at(DIR + "/routes/" + sub):
			DirAccess.remove_absolute(DIR + "/routes/" + sub + "/" + file)
	var session := LevelSession.open(DIR)
	for line: String in ["add A word 60 20 text=GRAVITY anchored=true", "add A word 76 20 text=IS anchored=true", "add A word 92 20 text=DOWN anchored=true",
			"add A word 60 40 text=LIFT anchored=true", "add A word 76 40 text=IS anchored=true", "add A word 92 40 text=UP anchored=true",
			"add A lift 100 88 size=Vector2i(20,4) track=Vector2i(-30,0)", "paint A water rect 60 60 30 10"]:
		var err := Level.run_command(session, line.split(" "), PackedStringArray())
		if err != "":
			printerr(line, ": ", err)
	session.commit()
	for path: String in routes:
		DirAccess.make_dir_recursive_absolute(DIR + "/routes/" + path.get_base_dir())
		FileAccess.open(DIR + "/routes/" + path, FileAccess.WRITE).store_string(routes[path])


func _play(args: Array) -> Array:
	var output: Array = []
	var all: Array = ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "res://tools/level.gd", "--",
			"--levels", ProjectSettings.globalize_path(DIR), "play"] + args
	var code := OS.execute(OS.get_executable_path(), all, output, true)
	return [code, String(output[0])]


const GOOD := "start A w\nbegin\nwait 30\nexpect room A\nexpect live GRAVITY IS DOWN"
const BAD := "start A w\nbegin\nwait 200\nexpect room B"


func test_reports_and_exit_codes() -> bool:
	_write({"A/good.txt": GOOD, "A/bad.txt": BAD, "B/typo.txt": "start B e\nbegin\nwlak 3\nexpect room B"})
	var out := _play(["all"])
	var ok := _expect(out[0], 1, "exit code with failures: %s" % out[1])
	for text: String in ["PASS A/good", "FAIL A/bad: line 4 'expect room B': the player is in room A", "tick 2", "feet (", "live: GRAVITY IS DOWN, LIFT IS UP",
			"last 3 seconds: (", "FAIL B/typo: line 3: unknown step 'wlak'"]:
		ok = _expect(out[1].contains(text), true, "'%s' in the report" % text) and ok
	ok = _expect(out[1].find("A/bad") < out[1].find("A/good") and out[1].find("A/good") < out[1].find("B/typo"), true, "in name order") and ok
	if not ok:
		printerr(out[1])
	return ok


func test_one_file_with_trace() -> bool:
	_write({"A/good.txt": "start A w\nbegin\nwalk right\nexpect room A"})
	var out := _play([ProjectSettings.globalize_path(DIR + "/routes/A/good.txt"), "--trace"])
	var ok := _expect(out[0], 0, "exit code") and _expect(out[1].contains("PASS A/good"), true, "passes")
	if not (ok and _expect(out[1].contains("room A") and out[1].contains("oo"), true, "the path on the map")):
		printerr(out[1])
		return false
	return true


func test_refusals() -> bool:
	_write({"A/good.txt": GOOD})
	var none := _play(["B"])
	return (_expect([none[0], none[1].contains("REFUSED play: no routes for 'B'")], [1, true], "a room without routes: %s" % none[1])
		and _expect(_play([])[0], 1, "nothing named") and _expect(_play(["A", "--fast"])[0], 1, "unknown option"))


func test_crash_and_hang_are_failures() -> bool:
	_write({"A/good.txt": GOOD})
	var routes := PackedStringArray([ProjectSettings.globalize_path(DIR + "/routes/A/good.txt")])
	var dir := ProjectSettings.globalize_path(DIR)
	var crash := PlayRoutes.new(dir)
	crash.child = "res://no_such_script.gd"
	var hang := PlayRoutes.new(dir)
	hang.time_limit = 0.0
	var a := crash.play(routes)[0]
	var b := hang.play(routes)[0]
	return (_expect([a.ok, String(a.text).begins_with("the game stopped without a result")], [false, true], "crash: %s" % a.text)
		and _expect([b.ok, b.text], [false, "the game hung and was stopped"], "hang"))


## Threads must not change what happens: loose words, water and a lift end the same every time.
func test_same_result_every_time() -> bool:
	_write({"A/busy.txt": "start A w\nbegin\nwait 40\nwalk 60\nwait 40\nwalk 105\nwait 90\nwalk 20\nwait 60\nexpect room A"})
	var file := ProjectSettings.globalize_path(DIR + "/routes/A/busy.txt")
	var results := PlayRoutes.new(ProjectSettings.globalize_path(DIR)).play(PackedStringArray([file, file, file, file]))
	var states := {}
	for r in results:
		states[r.get("state", r.text)] = true
	return _expect(states.size(), 1, "different end states: %s" % [states.keys()])


func test_shots_are_skipped_without_a_screen() -> bool:
	_write({"A/pic.txt": "start A w\nbegin\nshot here\nexpect room A"})
	var play := PlayRoutes.new(ProjectSettings.globalize_path(DIR))
	play.xvfb = "no-such-program"
	play.shots = ProjectSettings.globalize_path(DIR)
	var results := play.play(PackedStringArray([ProjectSettings.globalize_path(DIR + "/routes/A/pic.txt")]))
	return (_expect(results[0].ok, true, "the route is still played: %s" % results[0].text)
		and _expect(play.notes, PackedStringArray(["pictures skipped: 'no-such-program' is not installed"]), "and says so"))


func _playtest(route: String, script := "res://tools/playtest.gd") -> Array:
	var output: Array = []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--fixed-fps", "60", "--quit-after", "600", "--path",
			ProjectSettings.globalize_path("res://"), "-s", script, "--",
			"--levels", ProjectSettings.globalize_path(DIR), ProjectSettings.globalize_path(DIR + "/routes/" + route)], output, true)
	return [code, String(output[0])]


## The game a director plays from a route: its setup done, its steps not, and the save left alone.
func test_playtest_hands_over_at_begin() -> bool:
	# the step after `begin` would fail at once, were it played
	_write({"A/far.txt": "start A w\nadd 3 hands\nbegin\nexpect room B", "A/bad.txt": "start A w\nput A/Nope hands\nbegin\nexpect room A"})
	DirAccess.make_dir_recursive_absolute("user://save")
	FileAccess.open("user://save/sentinel", FileAccess.WRITE).store_string("mine")
	# the playtest itself, then a look at the game it made
	var spy := ProjectSettings.globalize_path(DIR + "/spy.gd")
	FileAccess.open(spy, FileAccess.WRITE).store_string(
			'extends "res://tools/playtest.gd"\nfunc _initialize() -> void:\n\tawait super()\n\tprint("save object: ", main._save)\n')
	var out := _playtest("A/far.txt", spy)
	var ok := _expect(out[0], 0, "exit code") and _expect(out[1].contains("room A, holding 3: the controls are yours"), true, "handed over")
	ok = ok and _expect(out[1].contains("save object: <null>"), true, "the game has no save to write to")
	ok = ok and _expect([Array(DirAccess.get_files_at("user://save")), DirAccess.get_directories_at("user://save").size()], [["sentinel"], 0], "the save")
	ok = ok and _expect(FileAccess.get_file_as_string("user://save/sentinel"), "mine", "the save's file")
	if not ok:
		printerr(out[1])
	DirAccess.remove_absolute("user://save/sentinel")
	var bad := _playtest("A/bad.txt")
	return ok and _expect([bad[0], bad[1].contains("REFUSED playtest: line 2: room A has no word 'Nope'")], [1, true], "a bad setup: %s" % bad[1])

