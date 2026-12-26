extends SceneTree
## The game, windowed, from where a route's `begin` leaves it: its setup is done, its steps are not
## played, and the controls are yours. For rooms that need words no built room holds yet.
##   godot --path . -s res://tools/playtest.gd -- [--levels <dir>] <route file>
## It reads and writes no save: main keeps one only when it is the current scene.

var main: Node


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()  # main reads --levels itself
	if args.is_empty() or not FileAccess.file_exists(args[-1]):
		_refuse("expected a route file, last")
		return
	var route := Route.parse(FileAccess.get_file_as_string(args[-1]))
	route.steps.clear()
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	if main.life == null:
		_refuse("the levels don't load: " + main.get_node("UI/Errors").text)
		return
	var out: Dictionary = await RouteRunner.new().run(main, route)
	if not out.ok:
		_refuse(("line %d: " % out.step if out.step else "") + out.text)
		return
	var held := " ".join(main.player.carried.map(func(w: Word) -> String: return w.text))
	print("playtest: room %s, holding %s: the controls are yours" % [out.room, held if held else "nothing"])


func _refuse(why: String) -> void:
	print("REFUSED playtest: " + why)
	quit(1)
