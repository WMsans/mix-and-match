extends SceneTree

# Headless test runner. Each tests/test_*.gd is a RefCounted script; every
# zero-argument `test_*` method is a test returning true on pass. An optional
# `var tree: SceneTree` is set to this tree. Run with:
#   godot --headless --path . -s res://tests/run_tests.gd


func _initialize() -> void:
	# root enters the tree only after _initialize returns; tests add nodes to it and need _ready.
	await process_frame
	var failures: PackedStringArray = []
	var files: PackedStringArray = []
	for file: String in DirAccess.get_files_at("res://tests"):
		if file.begins_with("test_") and file.ends_with(".gd"):
			files.append(file)
	files.sort()

	for file: String in files:
		var script: Script = load("res://tests/" + file)
		if script == null or not script.can_instantiate():
			failures.append(file)
			continue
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

	if failures.is_empty():
		print("ALL TESTS PASSED")
		quit(0)
	else:
		for failed: String in failures:
			printerr("FAILED: " + failed)
		quit(1)
