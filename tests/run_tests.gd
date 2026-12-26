extends SceneTree

# Headless test runner. Each tests/test_*.gd is a RefCounted script; every
# zero-argument `test_*` method is a test returning true on pass. An optional
# `var tree: SceneTree` is set to this tree. Run with:
#   godot --headless --path . -s res://tests/run_tests.gd [-- test_a.gd test_b.gd ...]
# File names run only those files. tests/run.sh runs the whole suite in parallel.


func _initialize() -> void:
	# root enters the tree only after _initialize returns; tests add nodes to it and need _ready.
	await process_frame
	var failures: PackedStringArray = []
	var files: PackedStringArray = []
	for file: String in DirAccess.get_files_at("res://tests"):
		if file.begins_with("test_") and file.ends_with(".gd"):
			files.append(file)
	files.sort()
	var only := OS.get_cmdline_user_args()
	if not only.is_empty():
		for file in only:
			if not file in files:
				printerr("no test file " + file)
				quit(1)
				return
		files = only

	for file: String in files:
		var script: Script = load("res://tests/" + file)
		if script == null or not script.can_instantiate():
			failures.append(file)
			continue
		var started := Time.get_ticks_msec()
		var suite: Object = script.new()
		if "tree" in suite:
			suite.set("tree", self)
		for method: Dictionary in suite.get_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_") or not method["args"].is_empty():
				continue
			# `await` on a plain value returns it immediately, so async and sync tests share one call.
			if await suite.call(method_name) != true:
				failures.append(file + "::" + method_name)
			for child: Node in root.get_children():
				child.free()
		print("TIME %6d ms %s" % [Time.get_ticks_msec() - started, file])

	if failures.is_empty():
		print("ALL TESTS PASSED")
		quit(0)
	else:
		for failed: String in failures:
			printerr("FAILED: " + failed)
		quit(1)
