@tool
extends EditorPlugin
## Level editor plugin: material brush in the 2D view of a room scene.

const LEVELS := "res://levels"

var brush: LevelBrush
var world_view: WorldView
var world_dock: EditorDock
var _dragging := false
var _stroke_room: Room
var _stroke_from := Vector2i.ZERO
var _stroke_to := Vector2i.ZERO
var _stroke_before: Image
var _stroke_rect := Rect2i()


func _enter_tree() -> void:
	brush = LevelBrush.new()
	brush.name = "LevelBrush"
	brush.visible = false
	add_control_to_container(CONTAINER_CANVAS_EDITOR_MENU, brush)
	var session := LevelSession.open(LEVELS)
	if session != null:
		brush.set_palette(session.world.palette)
		brush.color = session.bedrock()
	world_view = WorldView.new()
	world_view.name = "WorldView"
	world_dock = EditorDock.new()
	world_dock.name = "WorldDock"
	world_dock.title = "World"
	world_dock.icon_name = &"World2D"
	world_dock.available_layouts = EditorDock.DOCK_LAYOUT_MAIN_SCREEN | EditorDock.DOCK_LAYOUT_FLOATING
	world_dock.default_slot = EditorDock.DOCK_SLOT_MAIN_SCREEN
	world_dock.add_child(world_view)
	world_dock.opened.connect(_on_world_dock_shown)
	world_dock.visibility_changed.connect(_on_world_dock_shown)
	add_dock(world_dock)
	scene_changed.connect(_on_scene_changed)
	resource_saved.connect(_on_resource_saved)


func _exit_tree() -> void:
	if scene_changed.is_connected(_on_scene_changed):
		scene_changed.disconnect(_on_scene_changed)
	if resource_saved.is_connected(_on_resource_saved):
		resource_saved.disconnect(_on_resource_saved)
	if is_instance_valid(brush):
		remove_control_from_container(CONTAINER_CANVAS_EDITOR_MENU, brush)
		brush.queue_free()
	if is_instance_valid(world_dock):
		if world_dock.opened.is_connected(_on_world_dock_shown):
			world_dock.opened.disconnect(_on_world_dock_shown)
		if world_dock.visibility_changed.is_connected(_on_world_dock_shown):
			world_dock.visibility_changed.disconnect(_on_world_dock_shown)
		remove_dock(world_dock)
		world_dock.free()
	world_dock = null
	world_view = null


func _on_world_dock_shown() -> void:
	if is_instance_valid(world_view) and is_instance_valid(world_dock) \
			and world_dock.is_visible_in_tree():
		world_view.refresh()


func _on_resource_saved(_resource: Resource) -> void:
	if is_instance_valid(world_view):
		world_view.refresh()


func _handles(_o: Object) -> bool:
	return EditorInterface.get_edited_scene_root() is Room


func _on_scene_changed(root: Node) -> void:
	_dragging = false
	_stroke_before = null
	_stroke_rect = Rect2i()
	_stroke_room = null
	brush.visible = false
	if not (root is Room):
		return
	var room := root as Room
	_stroke_room = room
	_load_room(room)
	brush.visible = true
	EditorInterface.edit_node(room)


static func _load_room(room: Room) -> void:
	if room.editor_matter != null:
		return
	if room.scene_file_path != "":
		var png_path := room.scene_file_path.get_basename() + ".png"
		if FileAccess.file_exists(png_path):
			var img := Image.load_from_file(ProjectSettings.globalize_path(png_path))
			if img != null and not img.is_empty():
				img.convert(Image.FORMAT_RGBA8)
				room.editor_matter = img
	var session := LevelSession.open(LEVELS)
	if session == null:
		room.editor_screen_size = Vector2i.ZERO
		room.editor_neighbours = []
		room.editor_matter_changed()
		return
	var screen_size := session.world.screen_size
	room.editor_screen_size = screen_size
	var neighbours: Array = []
	var grown := room.screens.grow(1)
	for id: String in session.room_ids():
		if StringName(id) == room.room_id():
			continue
		var other := session.room(StringName(id))
		if other == null or not grown.intersects(other.screens):
			continue
		var matter := session.matter(StringName(id))
		if matter == null:
			continue
		var offset := Vector2(other.screens.position - room.screens.position) * Vector2(screen_size)
		neighbours.append([offset, ImageTexture.create_from_image(matter)])
	room.editor_neighbours = neighbours
	room.editor_matter_changed()


func _edited_room() -> Room:
	var root := EditorInterface.get_edited_scene_root()
	if root is Room:
		return root as Room
	return null


static func _room_to_viewport(room: Room) -> Transform2D:
	return room.get_viewport().get_global_canvas_transform() \
			* room.get_global_transform_with_canvas()


static func _mouse_cell(room: Room, mouse_pos: Vector2) -> Vector2i:
	var local: Vector2 = _room_to_viewport(room).affine_inverse() * mouse_pos
	return Vector2i(local.floor())


func _forward_canvas_gui_input(event: InputEvent) -> bool:
	var room := _edited_room()
	if room == null or room.editor_matter == null or brush == null or brush.tool == LevelBrush.Tool.NONE:
		return false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return false
		var cell := _mouse_cell(room, mb.position)
		if mb.pressed:
			if mb.alt_pressed or brush.tool == LevelBrush.Tool.PICK:
				_pick(room, cell)
				return true
			return _press(room, cell)
		return _release(room, cell)
	if event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		_drag(room, _mouse_cell(room, mm.position))
		return true
	return false


func _press(room: Room, cell: Vector2i) -> bool:
	_stroke_room = room
	_stroke_from = cell
	_stroke_to = cell
	match brush.tool:
		LevelBrush.Tool.BRUSH:
			_dragging = true
			_stroke_before = room.editor_matter.duplicate() as Image
			_stroke_rect = Rect2i()
			_paint_rect(room, LevelBrush.apply(room.editor_matter, LevelBrush.Tool.BRUSH,
					cell, cell, brush.brush_size, brush.color))
			return true
		LevelBrush.Tool.RECT, LevelBrush.Tool.LINE:
			_dragging = true
			update_overlays()
			return true
		LevelBrush.Tool.FILL:
			_apply_once(room, LevelBrush.Tool.FILL, cell, cell)
			return true
		_:
			return false


func _drag(room: Room, cell: Vector2i) -> void:
	if room != _stroke_room:
		return
	match brush.tool:
		LevelBrush.Tool.BRUSH:
			if cell == _stroke_to:
				return
			var r := LevelBrush.apply(room.editor_matter, LevelBrush.Tool.LINE,
					_stroke_to, cell, brush.brush_size, brush.color)
			_stroke_to = cell
			_paint_rect(room, r)
		LevelBrush.Tool.RECT, LevelBrush.Tool.LINE:
			_stroke_to = cell
			update_overlays()


func _release(room: Room, cell: Vector2i) -> bool:
	if not _dragging:
		return true
	if room == _stroke_room:
		match brush.tool:
			LevelBrush.Tool.BRUSH:
				_drag(room, cell)
				if _stroke_before != null and _stroke_rect.size != Vector2i.ZERO:
					var before := _stroke_before.get_region(_stroke_rect)
					var after := room.editor_matter.get_region(_stroke_rect)
					_commit_action(room, _stroke_rect, after, before)
			LevelBrush.Tool.RECT, LevelBrush.Tool.LINE:
				_stroke_to = cell
				_apply_once(room, brush.tool, _stroke_from, _stroke_to)
				update_overlays()
	_dragging = false
	_stroke_before = null
	_stroke_rect = Rect2i()
	return true


func _paint_rect(room: Room, r: Rect2i) -> void:
	if r.size == Vector2i.ZERO:
		return
	_stroke_rect = r if _stroke_rect.size == Vector2i.ZERO else _stroke_rect.merge(r)
	room.editor_matter_changed()


func _apply_once(room: Room, tool: LevelBrush.Tool, from: Vector2i, to: Vector2i) -> void:
	var img := room.editor_matter
	var temp := img.duplicate() as Image
	var rect := LevelBrush.apply(temp, tool, from, to, brush.brush_size, brush.color)
	if rect.size == Vector2i.ZERO:
		return
	var before := img.get_region(rect)
	var after := temp.get_region(rect)
	_commit_action(room, rect, after, before)


func _commit_action(room: Room, rect: Rect2i, after: Image, before: Image) -> void:
	var undo_redo := get_undo_redo()
	undo_redo.create_action("Paint matter")
	undo_redo.add_do_method(self, "_put_region", room, rect, after)
	undo_redo.add_undo_method(self, "_put_region", room, rect, before)
	undo_redo.commit_action()
	EditorInterface.mark_scene_as_unsaved()


func _put_region(room: Room, rect: Rect2i, image: Image) -> void:
	if room == null or not is_instance_valid(room) or room.editor_matter == null or image == null:
		return
	room.editor_matter.blit_rect(image, Rect2i(Vector2i.ZERO, rect.size), rect.position)
	room.editor_matter_changed()


func _pick(room: Room, cell: Vector2i) -> void:
	var img := room.editor_matter
	if cell.x < 0 or cell.y < 0 or cell.x >= img.get_width() or cell.y >= img.get_height():
		return
	var picked := img.get_pixel(cell.x, cell.y)
	brush.color = Color(0, 0, 0, 0) if picked.a == 0.0 else picked


func _forward_canvas_draw_over_viewport(overlay: Control) -> void:
	if not _dragging or brush == null or _stroke_room == null or not is_instance_valid(_stroke_room):
		return
	if brush.tool != LevelBrush.Tool.RECT and brush.tool != LevelBrush.Tool.LINE:
		return
	var xform := _room_to_viewport(_stroke_room)
	var outline := Color(1, 1, 1, 0.9)
	if brush.tool == LevelBrush.Tool.RECT:
		var lo := Vector2i(mini(_stroke_from.x, _stroke_to.x), mini(_stroke_from.y, _stroke_to.y))
		var hi := Vector2i(maxi(_stroke_from.x, _stroke_to.x), maxi(_stroke_from.y, _stroke_to.y))
		var points := PackedVector2Array([
			xform * Vector2(lo),
			xform * Vector2(lo.x, hi.y + 1),
			xform * Vector2(hi.x + 1, hi.y + 1),
			xform * Vector2(hi.x + 1, lo.y),
			xform * Vector2(lo),
		])
		overlay.draw_polyline(points, outline, 1.0)
	elif brush.tool == LevelBrush.Tool.LINE:
		var a: Vector2 = xform * (Vector2(_stroke_from) + Vector2(0.5, 0.5))
		var b: Vector2 = xform * (Vector2(_stroke_to) + Vector2(0.5, 0.5))
		overlay.draw_line(a, b, outline, maxf(1.0, float(brush.brush_size)))


func _save_external_data() -> void:
	var room := _edited_room()
	if room == null or room.editor_matter == null or room.scene_file_path == "":
		return
	var path := room.scene_file_path.get_basename() + ".png"
	var err := room.editor_matter.save_png(ProjectSettings.globalize_path(path))
	if err != OK:
		push_error("Could not save matter PNG: " + path)
