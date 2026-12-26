extends SceneTree
## One route in one game process, started by PlayRoutes:
##   -s res://tools/play_child.gd -- <levels dir> <route file> <result file> [<picture path prefix>]
## Writes the runner's result, with a hash of the end state, to the result file.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var main: Node = load("res://game/main.tscn").instantiate()
	main.levels_dir = args[0]
	root.add_child(main)
	await process_frame
	var out := {ok = false, step = 0, tick = 0, text = "", at = Vector2.ZERO, room = &"", live = PackedStringArray(), path = PackedVector2Array()}
	if main.life == null:
		out.text = "the levels don't load: " + main.get_node("UI/Errors").text
	else:
		var runner := RouteRunner.new()
		runner.shots_prefix = args[3] if args.size() > 3 else ""
		out = await runner.run(main, Route.parse(FileAccess.get_file_as_string(args[1])))
		var words := PackedVector2Array()
		for tile: Node2D in main.player.words.tiles():
			words.append(tile.global_position)
		var cells: PackedByteArray = main.world.get_cells(main.tracker.map.world_rect() if main.tracker.map.world_rect().get_area() < 1 << 20
				else main.tracker.map.rect(main.tracker.current))
		out.state = hash([cells, words, main.player.position])
	var file := FileAccess.open(args[2], FileAccess.WRITE)
	file.store_var(out)
	file.close()
	quit()
