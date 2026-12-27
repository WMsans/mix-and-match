extends RefCounted
## Scripted routes: what they accept, and that they play with real input only.

const Fixture := preload("res://tests/level_fixture.gd")
const Level := preload("res://tools/level.gd")
const DIR := "user://lv/routes"

var tree: SceneTree


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


const EVERY_STEP := """
# comments and blank lines are fine
start A w
put A/Word A/Slot
put B/Word hands
add 3 hands
add COYOTE A/Slot
set A/Lift 10 20
begin deaths=1
walk 40   # so are trailing ones
walk left
jump
jump right
jump left short
jump 60
leap 30 80
dash up-right
duck 10
climb up 20
look down 30
grab
grab JUMP
grab JUMP alone
throw up-left
setdown
restart
restart long
keys left+jump 12
wait 5
until ground
until live JUMP IS 1
until gone JUMP IS 1
until home A/Word
until still A/Lift
until room B
expect room B
expect near 20 28
expect near 20 28 4
expect live GRAVITY IS DOWN
expect gone JUMP IS 2
expect slot A/Word A/Slot
expect home A/Word
expect word A/Word 10 20
expect word A/Word 10 20 4
expect hands JUMP IS
expect hands empty
expect object A/Lift 10 20
expect cell 4 30 rock
expect lit A/Beacon
expect dark A/Beacon
expect deaths 0
never room C
never area A 0 0 10 10
shot end
"""


func test_every_step_parses() -> bool:
	var r := Route.parse(EVERY_STEP)
	return (_expect(r.errors, PackedStringArray(), "errors") and _expect(r.deaths, 1, "allowed deaths")
		and _expect([r.setup.size(), r.steps.size()], [6, 45], "steps"))


func test_mistakes_are_named_by_line() -> bool:
	var ok := true
	for pair: Array in [
			["start A w\nbegin\nwlak 40\nexpect room A", "line 3: unknown step 'wlak'"],
			["start A w\nbegin\nwalk up-ish\nexpect room A", "line 3: walk: expected <x> | left | right"],
			["start A w\nbegin\nput A/x hands\nexpect room A", "line 3: 'put' is setup: it goes before 'begin'"],
			["start A w\nwalk 4\nbegin\nexpect room A", "line 2: 'walk' goes after 'begin'"],
			["start A w\nbegin\nwalk 40", "the route checks nothing: add an 'expect' or a 'never'"],
			["start A w\nexpect room A", "line 2: 'expect' goes after 'begin'"],
			["begin\nexpect room A", "the route has no 'start <room> <entrance>'"],
			["start A w", "the route has no 'begin'"],
			["start A w\nbegin\nkeys left+fly 3\nexpect room A", "line 3: keys: expected <key+key> <ticks>"],
			["", "the route has no 'start <room> <entrance>'"]]:
		var errors := Route.parse(pair[0]).errors
		ok = _expect(errors.has(pair[1]), true, "'%s' in %s" % [pair[1], errors]) and ok
	return ok


## A: two 64-wide screens with a floor (feet y 92); B: one more, reached through the open edge at x 128.
## A 30-high wall stands at x 100 unless `open`; a pool of lava lies at x 40..52 when `lava`.
## The loose word 1 lies at x 20, for routes that use it.
func _play(route: String, open := false, lava := false) -> Dictionary:
	Fixture.write_valid(DIR, 3, 96)
	var session := LevelSession.open(DIR)
	session.world.palette[Color8(217, 64, 13)] = &"lava"
	ResourceSaver.save(session.world, DIR + "/world.tres")
	var lines: Array[String] = ["paint B air rect 0 0 20 92", "add A word 60 20 text=GRAVITY anchored=true", "add A word 76 20 text=IS anchored=true",
			"add A word 92 20 text=DOWN anchored=true", "add A word 60 40 text=JUMP anchored=true", "add A word 76 40 text=IS anchored=true",
			"add A slot 92 40 --name Slot", "add A word 20 76 text=1 --name One", "remove A Word", "remove B Word"]
	if not route.contains("One") and not route.contains("grab 1"):
		lines.append("remove A One")  # a loose word is solid: it would stand in the way
	if not open:
		lines.append("paint A rock rect 110 30 6 62")
	if lava:
		lines.append("paint A lava rect 40 92 12 2")
	for line in lines:
		var err := Level.run_command(session, line.split(" "), PackedStringArray())
		if err != "":
			printerr(line, ": ", err)
	session.commit()
	var main: Node = load("res://game/main.tscn").instantiate()
	main.levels_dir = DIR
	tree.root.add_child(main)
	# as play_child and playtest have it: the game has ticked, so the world's start room is already entered
	await tree.physics_frame
	await tree.process_frame
	var parsed := Route.parse(route)
	if not parsed.errors.is_empty():
		printerr(parsed.errors)
	var out: Dictionary = await RouteRunner.new().run(main, parsed)
	main.free()
	for action: String in ["move_left", "move_right", "jump", "move_up", "move_down", "dash", "grab", "reload", "look"]:
		if Input.is_action_pressed(action):
			printerr("still held: " + action)
			return {}
	return out


func test_a_route_passes() -> bool:
	var out := await _play("start A w\nbegin\nwalk 60\nexpect near 60 92 3\nexpect room A\nexpect live GRAVITY IS DOWN\nwalk 140\nexpect room B\nexpect deaths 0", true)
	return (_expect([out.ok, out.text], [true, ""], "passes") and _expect(out.path.size() > 30, true, "it took %d ticks" % out.path.size()))


func test_a_wrong_check_fails_on_its_own_step() -> bool:
	var out := await _play("start A w\nbegin\nwalk 60\nexpect room B\nwait 5")
	return (_expect(out.ok, false, "fails") and _expect(out.step, 4, "line") and _expect(out.text, "the player is in room A", "why"))


func test_walking_into_a_wall_times_out() -> bool:
	var out := await _play("start A w\nbegin\nwalk 126\nexpect room A")
	return (_expect([out.ok, out.step], [false, 3], "fails at the walk") and _expect(out.text.contains("10 seconds"), true, out.text)
		and _expect(out.tick >= 600 and out.tick < 700, true, "after 10 game seconds: %d" % out.tick)
		and _expect(out.at.x > 95 and out.at.x < 110, true, "stopped at the wall: %s" % out.at))


func test_walk_until_blocked() -> bool:
	var out := await _play("start A w\nbegin\nwalk right\nexpect near 106 92 3")
	return _expect([out.ok, out.text], [true, ""], "stops at the wall")


## Pushed against rough rock the player trembles by a cell: that is blocked too.
func test_trembling_is_blocked() -> bool:
	var still := RouteRunner.Still.new(Vector2(10, 5))
	for i in 20:
		if still.tick(Vector2(10 + i % 2, 5)):
			return _expect(i, 20, "too early")
	var ok := _expect(still.tick(Vector2(10, 5)), true, "trembling")
	still = RouteRunner.Still.new(Vector2.ZERO)
	for i in 60:
		ok = _expect(still.tick(Vector2(i * 0.5, 0)), false, "slow walking, tick %d" % i) and ok
	return ok


func test_a_ducked_player_keeps_its_feet() -> bool:
	var out := await _play("start A w\nbegin\nwalk 60\nduck 20\nexpect near 60 92 2")
	return _expect([out.ok, out.text], [true, ""], "feet while ducked")


func test_a_word_that_stays_away_is_located() -> bool:
	var out := await _play("start A w\nbegin\nwalk right\ngrab 1\nwalk 60\nsetdown\nuntil home A/One\nexpect room A")
	return _expect(out.text.contains("it is at ("), true, "where it is: %s" % out.text)


func test_death_fails_unless_allowed() -> bool:
	var out := await _play("start A w\nbegin\nwalk 90\nexpect room A", true, true)
	var ok := _expect([out.ok, out.step, out.text], [false, 3, "the player died"], "an unplanned death")
	out = await _play("start A w\nbegin deaths=1\nwalk right\nexpect deaths 1", true, true)
	return ok and _expect([out.ok, out.text], [true, ""], "an allowed one")


func test_never_fails_on_the_tick_it_breaks() -> bool:
	var out := await _play("start A w\nbegin\nnever area A 50 60 10 40\nwalk 90\nexpect room A")
	var ok := _expect([out.ok, out.step], [false, 4], "area") and _expect(out.at.x < 52, true, "at once: %s" % out.at)
	out = await _play("start A w\nbegin\nnever room B\nwalk 150\nexpect room A", true)
	return ok and _expect([out.ok, out.text], [false, "the player entered room B (never, line 3)"], "room")


func test_words_by_hand_and_by_setup() -> bool:
	# 1 lies at x 20: carry it off, and jump only once the setup has it in the slot.
	var out := await _play("start A w\nbegin\nwalk right\ngrab 1\nexpect hands 1\nwalk 60\nsetdown\nexpect hands empty\njump\nexpect near 60 92 6\nexpect gone JUMP IS 1")
	var ok := _expect([out.ok, out.text], [true, ""], "carrying")
	out = await _play("start A w\nput A/One A/Slot\nbegin\nexpect slot A/One A/Slot\nexpect live JUMP IS 1\nnever area A 0 0 128 60\njump\nexpect room A")
	ok = ok and _expect([out.ok, out.step], [false, 7], "the slotted word lets the player jump: %s" % out.text)
	out = await _play("start A w\nput A/One hands\nbegin\nexpect hands 1\nthrow right\nexpect hands empty\nwait 60")
	ok = ok and _expect([out.ok, out.text], [true, ""], "starting with a word in hand")
	out = await _play("start A w\nput A/One 90 84\nbegin\nexpect word A/One 90 84 1\nwait 30\nexpect word A/One 90 84 1")
	return ok and _expect([out.ok, out.text], [true, ""], "a word laid on the floor")


func test_unknown_names_fail_before_playing() -> bool:
	for pair: Array in [["start A nowhere\nbegin\nexpect room A", "room A has no entrance 'nowhere'"], ["start A w\nput A/Two hands\nbegin\nexpect room A", "room A has no word 'Two'"],
			["start A w\nbegin\nwait 5\nexpect object A/Lift 1 1", "room A has no door, lift or crate 'Lift'"], ["start A w\nbegin\nwait 5\nexpect lit A/Lift", "room A has no beacon 'Lift'"],
			["start Z w\nbegin\nexpect room Z", "no room 'Z'"]]:
		var out := await _play(pair[0])
		if not (_expect([out.ok, out.text], [false, pair[1]], "names") and _expect(out.tick, 0, "before the first tick")):
			return false
	return true


## `add` makes a word no room holds; it is named <start room>/Added1, 2, ... for the later steps.
func test_an_added_word() -> bool:
	# A has no loose 1 here: the added one is what the player holds, and its sentence words count.
	var out := await _play("start A w\nadd 3 hands\nbegin\nexpect hands 3\nexpect gone JUMP IS 3\nthrow right\nexpect hands empty")
	var ok := _expect([out.ok, out.text], [true, ""], "into the hands")
	out = await _play("start A w\nadd 1 A/Slot\nbegin\nexpect slot A/Added1 A/Slot\nexpect live JUMP IS 1")
	return ok and _expect([out.ok, out.text], [true, ""], "into a slot")


## Its home is the free spot nearest the start entrance: lost in lava, or held by a player who dies, it
## comes back there.
func test_an_added_word_goes_home() -> bool:
	var out := await _play("start A w\nadd 1 hands\nbegin\nwalk 30\nsetdown\nuntil home A/Added1\nexpect home A/Added1\nexpect deaths 0", true, true)
	var ok := _expect([out.ok, out.text], [true, ""], "lost in lava")
	out = await _play("start A w\nadd 1 hands\nbegin deaths=1\nwalk right\nexpect deaths 1\nexpect hands empty\nuntil home A/Added1\nwalk 8\nkeys grab 2\nwait 20\nexpect hands 1", true, true)
	return ok and _expect([out.ok, out.text], [true, ""], "dying with it in hand")


## The game has ticked before the setup: restarting the world's start room (A) must not forget the setup.
func test_a_restart_keeps_the_setup() -> bool:
	var ok := true
	for route: String in ["start A w\nadd 1 hands\nbegin\nrestart\nwait 20\nexpect hands 1",
			"start A w\nput A/One hands\nbegin\nrestart\nwait 20\nexpect hands 1",
			"start A w\nadd 1 A/Slot\nbegin\nrestart\nwait 20\nexpect slot A/Added1 A/Slot\nexpect live JUMP IS 1",
			"start A w\nput A/One A/Slot\nbegin\nrestart\nwait 20\nexpect slot A/One A/Slot\nexpect live JUMP IS 1",
			"start B e\nadd 1 hands\nbegin\nrestart\nwait 20\nexpect hands 1\nexpect room B"]:
		var out := await _play(route)
		ok = _expect([out.ok, out.text], [true, ""], route.c_escape()) and ok
	return ok


func test_a_long_restart_sends_words_home() -> bool:
	var route := "start A w\nbegin\ngrab 1\nwalk 60\nsetdown\nwalk 8\nwait 20\n%s\nwait 20\nexpect home A/One"
	var out := await _play(route % "restart long")
	return _expect([out.ok, out.text], [true, ""], "restart long")


func test_where_a_word_lies() -> bool:
	var ok := true
	for pair: Array in [["expect word A/One 28 84", ""], ["expect word A/One 25 84 4", ""], ["expect word A/One 24 84 3", "it is at (28, 84)"],
			["grab 1\nexpect word A/One 28 84", "it is in hand"], ["expect word A/Nope 28 84", "room A has no word 'Nope'"]]:
		var out := await _play("start A w\nbegin\n# One lies at 28 84\n" + pair[0])
		ok = _expect([out.ok, out.text], [pair[1] == "", pair[1]], pair[0]) and ok
	return ok


func test_add_mistakes() -> bool:
	for pair: Array in [["add JMUP hands", "no word 'JMUP' in the game"], ["add 1 A/Nope", "room A has no slot 'Nope'"],
			["add 1 Z/Slot", "no room 'Z'"]]:
		var out := await _play("start A w\n%s\nbegin\nexpect room A" % pair[0])
		if not _expect([out.ok, out.step, out.text, out.tick], [false, 2, pair[1], 0], pair[0]):
			return false
	return true


## The part of the runner that plays must not have anything that moves or changes the game but input.
func test_playing_uses_input_only() -> bool:
	var source := FileAccess.get_file_as_string("res://tools/route_runner.gd")
	var playing := source.substr(source.find("# --- playing"))
	var ok := _expect(playing.length() > 1000 and playing.contains("Input.action_press"), true, "the playing part")
	for call: String in ["teleport", "respawn(", ".put(", ".release(", ".grab(", "send_home", "restart()", "die()", "apply(", "set_rules", "set_cell", "fill_rect",
			"velocity =", "position =", ".carried =", ".rect =", ".set("]:
		ok = _expect(playing.contains(call), false, "'%s' while playing" % call) and ok
	return ok


func test_a_sentence_of_unknown_words_fails_before_playing() -> bool:
	var ok := true
	for line: String in ["expect gone JMUP IS DOWN", "until gone JMUP IS DOWN", "expect live JMUP IS DOWN"]:
		var out := await _play("start A w\nbegin\n%s\nexpect room A" % line)
		ok = _expect([out.ok, out.step, out.tick, out.text], [false, 3, 0, "no word 'JMUP' in any room"], line) and ok
	return ok


## An allowed death ends a move, but it is no proof of what an `until` waits for.
func test_until_goes_on_waiting_after_an_allowed_death() -> bool:
	var died_waiting := 0
	for ticks in range(1, 16, 2):  # at some of these the player slides into the lava only after letting go
		var start := "start A w\nbegin deaths=1\nkeys right %d\n" % ticks
		var before := await _play(start + "expect deaths 0", true, true)
		var after := await _play(start + "wait 40\nexpect deaths 1", true, true)
		if before.ok and after.ok:
			died_waiting += 1
			var out := await _play(start + "until live DOWN IS JUMP\nexpect deaths 1", true, true)
			if not _expect([out.ok, out.step], [false, 4], "%d ticks" % ticks):
				return false
	return _expect(died_waiting > 0, true, "a death while waiting was tried")


func test_a_last_never_is_checked() -> bool:
	var last := await _play("start A w\nbegin\nwalk 30\nnever area A 0 0 128 96")
	var before_expect := await _play("start A w\nbegin\nnever room A\nexpect room A")
	return _expect([last.ok, before_expect.ok], [false, false], "inside the forbidden place")
