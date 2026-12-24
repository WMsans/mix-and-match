class_name SaveGame
extends RefCounted
## The save: one compressed cell file per room that was visited or next to one, and a state file.

var dir := "user://save"

var _prints := {}  # levels folder -> its fingerprint, taken once per run


func _rooms_dir() -> String:
	return dir + "/rooms"


func _state_path() -> String:
	return dir + "/state.bin"


## Writes the rooms `ids`: `overrides[id]` bytes (a room's entry cells) instead of its live cells.
func save_rooms(world: PixelWorld, map: RoomMap, ids: Array[StringName], overrides: Dictionary = {}) -> void:
	DirAccess.make_dir_recursive_absolute(_rooms_dir())
	for id in ids:
		_write("%s/%s.cells" % [_rooms_dir(), id], overrides[id] if overrides.has(id) else world.get_cells(map.rect(id)))


## Writes `state` and the fingerprint of its levels folder. Write it after the rooms.
func save_state(state: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var out := state.duplicate()
	out.levels = _fingerprint(state.levels_dir)
	_write(_state_path(), out)


## Writes `data` (cell bytes, compressed, or any value) to a temp file and renames it over `path`, so a
## crash mid-write leaves the old file whole. A failed write leaves `path` as it was.
func _write(path: String, data: Variant) -> void:
	var tmp := path + ".tmp"
	var cells := data is PackedByteArray
	var f := FileAccess.open_compressed(tmp, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD) if cells else FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("SaveGame: can't write %s: %s" % [tmp, error_string(FileAccess.get_open_error())])
		return
	var ok := f.store_buffer(data) if cells else f.store_var(data)
	f.close()
	if ok:
		DirAccess.rename_absolute(tmp, path)
	else:
		push_error("SaveGame: can't write %s" % tmp)
		DirAccess.remove_absolute(tmp)


## Writes every saved room into `world` and returns the state; {} (nothing written) when there is no save,
## a file of it can't be read, or it is of another levels folder or of other levels' contents: the folder's
## files changed since, or `shape` (counts of what was built, as `Life.shape` gives them) differs.
func load_into(world: PixelWorld, map: RoomMap, levels_dir: String, shape := []) -> Dictionary:
	if not FileAccess.file_exists(_state_path()):
		return {}
	var f := FileAccess.open(_state_path(), FileAccess.READ)
	var state: Variant = f.get_var() if f else null
	if (not state is Dictionary or state.get("levels_dir") != levels_dir or state.get("shape") != shape
			or state.get("levels") != _fingerprint(levels_dir)):
		return {}
	var rooms := {}  # id -> cells: every file is read before any is written
	for id in map.ids():
		var path := "%s/%s.cells" % [_rooms_dir(), id]
		if not FileAccess.file_exists(path):
			continue
		var rf := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		var cells := rf.get_buffer(rf.get_length()) if rf else PackedByteArray()
		if cells.size() != map.rect(id).get_area() * 8:
			return {}
		rooms[id] = cells
	for id: StringName in rooms:
		# ponytail: a refusal (unknown material ids: the material set changed) keeps the rooms written before
		if not world.set_cells(map.rect(id), rooms[id]):
			return {}
	return state


## The levels folder's files (but the editor's .import files) by name and content.
func _fingerprint(levels_dir: String) -> String:
	if not _prints.has(levels_dir):
		var parts := PackedStringArray()
		for sub in ["", "/rooms"]:
			var files := DirAccess.get_files_at(levels_dir + sub)
			files.sort()
			for file in files:
				if not file.ends_with(".import"):
					parts.append("%s/%s:%s" % [sub, file, FileAccess.get_md5(levels_dir + sub + "/" + file)])
		_prints[levels_dir] = "\n".join(parts).md5_text()
	return _prints[levels_dir]


func clear() -> void:
	for d in [_rooms_dir(), dir]:
		if not DirAccess.dir_exists_absolute(d):
			continue
		for file in DirAccess.get_files_at(d):
			DirAccess.remove_absolute(d + "/" + file)
		DirAccess.remove_absolute(d)
