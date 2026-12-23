@tool
class_name WorldView
extends Control
## World tab: rooms drawn from their matter PNGs, drag to move/resize, click to create,
## double-click to open, and a Check list below the grid.

const LEVELS := "res://levels"
const MATERIAL_SET := "res://game/materials/material_set.tres"
const CheckLevels := preload("res://tools/check_levels.gd")
const CELL_PX := Vector2(48, 27)
const EDGE_PX := 6.0
const MIN_ZOOM := 0.25
const MAX_ZOOM := 4.0

var _world: WorldData
var _rooms: Array[Dictionary] = []
var _zoom := 1.0
var _pan := Vector2.ZERO
var _panning := false

var _drag_id: StringName = &""
var _drag_mode := ""
var _drag_start := Rect2i()
var _drag_ghost := Rect2i()
var _drag_ok := true
var _press_pos := Vector2.ZERO
var _press_world := Vector2.ZERO
var _pressed_empty := false
var _press_screen := Vector2i.ZERO

var _pending_id: StringName = &""
var _pending_rect := Rect2i()
var _new_screen := Vector2i.ZERO

var _item_list: ItemList
var _check_button: Button
var _cut_dialog: ConfirmationDialog
var _id_dialog: ConfirmationDialog
var _id_line: LineEdit
var _built := false


static func hit(screens: Rect2i, cell_px: Vector2, point: Vector2) -> String:
	var rect := Rect2(Vector2(screens.position) * cell_px, Vector2(screens.size) * cell_px)
	if point.x < rect.position.x or point.y < rect.position.y \
			or point.x > rect.end.x or point.y > rect.end.y:
		return ""
	var left := point.x - rect.position.x <= EDGE_PX
	var right := rect.end.x - point.x <= EDGE_PX
	var top := point.y - rect.position.y <= EDGE_PX
	var bottom := rect.end.y - point.y <= EDGE_PX
	if left and top:
		return "top_left"
	if right and top:
		return "top_right"
	if left and bottom:
		return "bottom_left"
	if right and bottom:
		return "bottom_right"
	if left:
		return "left"
	if right:
		return "right"
	if top:
		return "top"
	if bottom:
		return "bottom"
	return "move"


static func drag_rect(start: Rect2i, mode: String, delta_screens: Vector2i) -> Rect2i:
	if mode == "move":
		return Rect2i(start.position + delta_screens, start.size)
	var left := start.position.x
	var top := start.position.y
	var right := start.end.x
	var bottom := start.end.y
	if mode.contains("left"):
		left += delta_screens.x
		if right - left < 1:
			left = right - 1
	if mode.contains("right"):
		right += delta_screens.x
		if right - left < 1:
			right = left + 1
	if mode.contains("top"):
		top += delta_screens.y
		if bottom - top < 1:
			top = bottom - 1
	if mode.contains("bottom"):
		bottom += delta_screens.y
		if bottom - top < 1:
			bottom = top + 1
	return Rect2i(left, top, right - left, bottom - top)


func _ready() -> void:
	_ensure_built()
	refresh()


func refresh() -> void:
	_ensure_built()
	_rooms.clear()
	_world = null
	var session := LevelSession.open(LEVELS)
	if session != null:
		_world = session.world
		for id_text: String in session.room_ids():
			var id := StringName(id_text)
			var room := session.room(id)
			if room == null:
				continue
			var img := session.matter(id)
			var texture: Texture2D = null
			if img != null:
				texture = ImageTexture.create_from_image(img)
			var marker := Vector2.ZERO
			var has_marker := false
			if id == _world.start_room:
				var entrance := room.entrance(_world.start_entrance)
				if entrance != null:
					marker = Vector2(entrance.position) * (CELL_PX / Vector2(_world.screen_size))
					has_marker = true
			_rooms.append({
				"id": id,
				"screens": room.screens,
				"texture": texture,
				"has_marker": has_marker,
				"marker": marker,
			})
	queue_redraw()
	_run_check()


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP
	var panel := VBoxContainer.new()
	panel.name = "BottomPanel"
	panel.anchor_left = 0.0
	panel.anchor_right = 1.0
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 4.0
	panel.offset_right = -4.0
	panel.offset_top = -170.0
	panel.offset_bottom = -4.0
	add_child(panel)
	_check_button = Button.new()
	_check_button.text = "Check"
	_check_button.pressed.connect(_run_check)
	panel.add_child(_check_button)
	_item_list = ItemList.new()
	_item_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_item_list.item_selected.connect(_on_item_selected)
	panel.add_child(_item_list)

	_cut_dialog = ConfirmationDialog.new()
	_cut_dialog.title = "Resize room"
	_cut_dialog.dialog_text = "Resizing would cut away matter. Continue?"
	_cut_dialog.confirmed.connect(_confirm_cut)
	add_child(_cut_dialog)

	_id_dialog = ConfirmationDialog.new()
	_id_dialog.title = "New room"
	_id_dialog.ok_button_text = "Create"
	_id_line = LineEdit.new()
	_id_line.placeholder_text = "Room id"
	_id_line.custom_minimum_size = Vector2(160, 0)
	_id_dialog.add_child(_id_line)
	_id_dialog.confirmed.connect(_confirm_new_room)
	add_child(_id_dialog)


func _draw() -> void:
	draw_set_transform(_pan, 0.0, Vector2(_zoom, _zoom))
	if _world == null:
		return
	var grid := Rect2(Vector2.ZERO, Vector2(_world.grid_size) * CELL_PX)
	draw_rect(grid, Color(0.08, 0.09, 0.11))
	var line_color := Color(1, 1, 1, 0.18)
	for x in range(_world.grid_size.x + 1):
		draw_line(Vector2(x * CELL_PX.x, 0), Vector2(x * CELL_PX.x, grid.size.y), line_color)
	for y in range(_world.grid_size.y + 1):
		draw_line(Vector2(0, y * CELL_PX.y), Vector2(grid.size.x, y * CELL_PX.y), line_color)
	var font := get_theme_default_font()
	for entry in _rooms:
		var screens: Rect2i = entry["screens"]
		var dest := Rect2(Vector2(screens.position) * CELL_PX, Vector2(screens.size) * CELL_PX)
		var texture: Texture2D = entry["texture"]
		if texture != null:
			draw_texture_rect(texture, dest, false)
		draw_rect(dest, Color(1, 1, 1, 0.7), false, 1.0)
		if entry["has_marker"]:
			draw_circle(dest.position + Vector2(entry["marker"]), 3.0, Color(0.3, 1.0, 0.4))
		if font != null:
			draw_string(font, dest.position + Vector2(3, 12), String(entry["id"]),
					HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.95))
	if _drag_id != &"" and _drag_ghost != _drag_start:
		var ghost := Rect2(Vector2(_drag_ghost.position) * CELL_PX,
				Vector2(_drag_ghost.size) * CELL_PX)
		var color := Color(0.3, 1.0, 0.4) if _drag_ok else Color(1.0, 0.3, 0.3)
		draw_rect(ghost, Color(color.r, color.g, color.b, 0.15))
		draw_rect(ghost, color, false, 2.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_handle_button(event as InputEventMouseButton)
	elif event is InputEventMouseMotion:
		_handle_motion(event as InputEventMouseMotion)


func _handle_button(event: InputEventMouseButton) -> void:
	if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
		_zoom_at(event.position, 1.15)
		accept_event()
		return
	if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
		_zoom_at(event.position, 1.0 / 1.15)
		accept_event()
		return
	if event.button_index == MOUSE_BUTTON_MIDDLE:
		_panning = event.pressed
		accept_event()
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		_press(event)
	else:
		_release(event)


func _press(event: InputEventMouseButton) -> void:
	var world_point := _to_world(event.position)
	_press_pos = event.position
	_press_world = world_point
	_pressed_empty = false
	var found := _room_at(world_point)
	if found.is_empty():
		_pressed_empty = true
		_press_screen = Vector2i((world_point / CELL_PX).floor())
		return
	var id: StringName = found["id"]
	if event.double_click:
		_open_room(id)
		return
	_drag_id = id
	_drag_mode = found["mode"]
	_drag_start = found["screens"]
	_drag_ghost = _drag_start
	_drag_ok = _check_place(id, _drag_ghost)
	queue_redraw()


func _release(event: InputEventMouseButton) -> void:
	if _drag_id != &"":
		var id := _drag_id
		var mode := _drag_mode
		var ghost := _drag_ghost
		var start := _drag_start
		var ok := _drag_ok
		_drag_id = &""
		_drag_mode = ""
		queue_redraw()
		if ghost != start and ok:
			_apply_drag(id, mode, ghost)
		return
	if _pressed_empty:
		_pressed_empty = false
		if event.position.distance_to(_press_pos) <= 4.0 and _world != null \
				and Rect2i(Vector2i.ZERO, _world.grid_size).has_point(_press_screen):
			_new_screen = _press_screen
			_id_line.text = ""
			_id_dialog.popup_centered()


func _handle_motion(event: InputEventMouseMotion) -> void:
	if _panning:
		_pan += event.relative
		queue_redraw()
		accept_event()
		return
	if _drag_id == &"":
		return
	var delta := (_to_world(event.position) - _press_world) / CELL_PX
	_drag_ghost = drag_rect(_drag_start, _drag_mode, Vector2i(delta.round()))
	_drag_ok = _check_place(_drag_id, _drag_ghost)
	queue_redraw()


func _apply_drag(id: StringName, mode: String, rect: Rect2i) -> void:
	if _is_scene_open(id):
		EditorInterface.save_all_scenes()
	var session := LevelSession.open(LEVELS)
	if session == null:
		return
	if mode == "move":
		var err := session.move_room(id, rect.position)
		if err != "":
			push_error(err)
			return
		err = session.commit()
		if err != "":
			push_error(err)
			return
		_after_commit([id])
		return
	if session.cuts_matter(id, rect):
		_pending_id = id
		_pending_rect = rect
		_cut_dialog.popup_centered()
		return
	var err := session.resize_room(id, rect, false)
	if err != "":
		push_error(err)
		return
	err = session.commit()
	if err != "":
		push_error(err)
		return
	_after_commit([id])


func _confirm_cut() -> void:
	var id := _pending_id
	var rect := _pending_rect
	_pending_id = &""
	var session := LevelSession.open(LEVELS)
	if session == null:
		return
	var err := session.resize_room(id, rect, true)
	if err != "":
		push_error(err)
		return
	err = session.commit()
	if err != "":
		push_error(err)
		return
	_after_commit([id])


func _confirm_new_room() -> void:
	var id_text := _id_line.text.strip_edges()
	if id_text == "":
		return
	var session := LevelSession.open(LEVELS)
	if session == null:
		return
	var err := session.new_room(StringName(id_text), Rect2i(_new_screen.x, _new_screen.y, 1, 1))
	if err != "":
		push_error(err)
		return
	err = session.commit()
	if err != "":
		push_error(err)
		return
	_after_commit([StringName(id_text)])


func _after_commit(ids: Array) -> void:
	var open := EditorInterface.get_open_scenes()
	for id: StringName in ids:
		var path := _room_path(id)
		if open.has(path):
			EditorInterface.reload_scene_from_path(path)
	EditorInterface.get_resource_filesystem().scan()
	refresh()


func _run_check() -> void:
	_item_list.clear()
	var set: PixelMaterialSet = load(MATERIAL_SET)
	if set == null:
		_item_list.add_item("world: material set missing")
		return
	var result := LevelLoader.load_levels(LEVELS, CheckLevels.material_names(set))
	for text in result.errors:
		_item_list.add_item(text)
	for text in result.warnings:
		_item_list.add_item(text)


func _on_item_selected(index: int) -> void:
	var text := _item_list.get_item_text(index)
	if not text.contains(": "):
		return
	var prefix := text.get_slice(": ", 0)
	var session := LevelSession.open(LEVELS)
	if session != null and session.room_ids().has(prefix):
		_open_room(StringName(prefix))


func _room_at(world_point: Vector2) -> Dictionary:
	for entry in _rooms:
		var screens: Rect2i = entry["screens"]
		var mode := hit(screens, CELL_PX, world_point)
		if mode != "":
			return {"id": entry["id"], "mode": mode, "screens": screens}
	return {}


func _check_place(id: StringName, screens: Rect2i) -> bool:
	var session := LevelSession.open(LEVELS)
	if session == null:
		return false
	return session.check_place(id, screens) == ""


func _open_room(id: StringName) -> void:
	var path := _room_path(id)
	if not FileAccess.file_exists(path):
		return
	EditorInterface.open_scene_from_path(path)
	EditorInterface.set_main_screen_editor("2D")


func _is_scene_open(id: StringName) -> bool:
	return EditorInterface.get_open_scenes().has(_room_path(id))


func _room_path(id: StringName) -> String:
	return LEVELS.path_join("rooms").path_join(String(id) + ".tscn")


func _zoom_at(point: Vector2, factor: float) -> void:
	var before := _to_world(point)
	_zoom = clampf(_zoom * factor, MIN_ZOOM, MAX_ZOOM)
	_pan = point - before * _zoom
	queue_redraw()


func _to_world(point: Vector2) -> Vector2:
	return (point - _pan) / _zoom
