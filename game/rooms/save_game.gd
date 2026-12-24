class_name SaveGame
extends RefCounted
## The save: one compressed cell file per room that was visited or next to one, and a state file.

var dir := "user://save"


func _rooms_dir() -> String:
	return dir + "/rooms"


func _state_path() -> String:
	return dir + "/state.bin"


## Writes the rooms `ids`: `overrides[id]` bytes (a room's entry cells) instead of its live cells.
func save_rooms(world: PixelWorld, map: RoomMap, ids: Array[StringName], overrides: Dictionary = {}) -> void:
	DirAccess.make_dir_recursive_absolute(_rooms_dir())
	for id in ids:
		var f := FileAccess.open_compressed("%s/%s.cells" % [_rooms_dir(), id], FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		f.store_buffer(overrides[id] if overrides.has(id) else world.get_cells(map.rect(id)))


func save_state(state: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(_state_path(), FileAccess.WRITE)
	f.store_var(state)


## Writes every saved room into `world` and returns the state; {} (nothing written) when there is no save,
## or it is of another levels folder or of other levels' contents: `shape` (counts of what was built, as
## `Life.shape` gives them) differs from the state's.
func load_into(world: PixelWorld, map: RoomMap, levels_dir: String, shape := []) -> Dictionary:
	if not FileAccess.file_exists(_state_path()):
		return {}
	var state: Variant = FileAccess.open(_state_path(), FileAccess.READ).get_var()
	if not state is Dictionary or state.get("levels_dir") != levels_dir or state.get("shape") != shape:
		return {}
	for id in map.ids():
		var path := "%s/%s.cells" % [_rooms_dir(), id]
		if FileAccess.file_exists(path):
			var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
			var cells := f.get_buffer(f.get_length())
			if cells.size() == map.rect(id).get_area() * 8:  # a room that changed size since is left alone
				world.set_cells(map.rect(id), cells)
	return state


func clear() -> void:
	for d in [_rooms_dir(), dir]:
		if not DirAccess.dir_exists_absolute(d):
			continue
		for file in DirAccess.get_files_at(d):
			DirAccess.remove_absolute(d + "/" + file)
		DirAccess.remove_absolute(d)
