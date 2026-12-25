class_name MapScreen
extends CanvasLayer
## The pause map. Tab or M opens it and pauses the game. Visited screens show their real pixels; the
## player's room is brightened, the selected room is outlined and its sentences are listed beside it. The
## mouse hovers rooms and drags to pan; the arrow keys move between visited rooms.

const GLOW := Color(1, 0.95, 0.35)  # Word.draw_tile's glow
const GREY := Color(0.55, 0.55, 0.55)
const HIGHLIGHT := Color(1, 1, 1, 0.25)
const OUTLINE_PX := 2.0  # window pixels
const PAN_EASE := 10.0

## Set before adding.
var map: RoomMap
var tracker: RoomTracker
var recorder: MapRecorder
var words: WordSystem
var world: PixelWorld
var objects: ObjectSystem
var material_set: PixelMaterialSet
var screen_size: Vector2i

var open := false
var selected := &""
## World cells at the view's top-left.
var pan := Vector2.ZERO
## Room id -> ImageTexture of its picture; replaced when redrawn.
var pictures := {}

var _overlays := {}  # room id -> MapPicture.overlays
var _visited: Array[StringName] = []
var _pan_to: Variant = null  # Vector2 the pan eases to, or null
var _canvas := Control.new()
var _box := PanelContainer.new()
var _lines := VBoxContainer.new()


func _ready() -> void:
	layer = 90  # under Life's fade
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw_map)
	add_child(_canvas)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_lines)
	add_child(_box)


func toggle() -> void:
	open = not open
	get_tree().paused = open
	visible = open
	if not open:
		return
	_visited = recorder.memory.visited_rooms(map, screen_size)
	for id in _visited:
		if not pictures.has(id) or id == tracker.current or recorder.dirty.has(id):
			var img := MapPicture.render(world, map.rect(id), recorder.memory.room_screens(map, id, screen_size), screen_size)
			pictures[id] = ImageTexture.create_from_image(img)
		_overlays[id] = MapPicture.overlays(objects, recorder.memory.room_screens(map, id, screen_size), screen_size, material_set)
	recorder.dirty.clear()
	selected = &""
	select(tracker.current)
	pan = _clamp_pan(Vector2(_seen(selected).get_center()) - _view_cells() / 2.0) if selected != &"" else Vector2.ZERO
	_pan_to = null
	_canvas.queue_redraw()


## Selects a visited room; anything else is ignored.
func select(id: StringName) -> void:
	if not id in _visited or id == selected:
		return
	selected = id
	for n in _lines.get_children():
		n.free()
	for e: Dictionary in box_lines():
		var label := Label.new()
		label.text = e.text
		label.add_theme_font_size_override("font_size", 8)
		label.add_theme_color_override("font_color", GLOW if e.glow else GREY)
		_lines.add_child(label)
	_box.reset_size()  # placing it keeps its size, so shrink to the new list first
	_canvas.queue_redraw()


## The selected room's sentences: live for the player's room, as last seen for the others.
func box_lines() -> Array:
	if selected == tracker.current:
		return recorder.current_list()
	return recorder.memory.sentences.get(selected, [])


func _process(delta: float) -> void:
	if Input.is_action_just_pressed(&"map"):
		toggle()
	if not open:
		return
	for pair: Array in [[&"move_left", Vector2i.LEFT], [&"move_right", Vector2i.RIGHT], [&"move_up", Vector2i.UP],
			[&"move_down", Vector2i.DOWN]]:
		if Input.is_action_just_pressed(pair[0]) and selected != &"":
			var rects := {}
			for id in _visited:
				rects[id] = recorder.memory.seen_bounds(map, id, screen_size)
			select(MapNav.neighbour(rects, selected, pair[1]))
			_pan_to = _clamp_pan(_keep_in_view(Rect2(_seen(selected))))
	if _pan_to != null:
		pan = pan.lerp(_pan_to, minf(1.0, PAN_EASE * delta))
		if pan.distance_to(_pan_to) < 0.5:
			pan = _pan_to
			_pan_to = null
		_canvas.queue_redraw()
	_place_box()


func _input(event: InputEvent) -> void:
	if not open:
		return
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			pan = _clamp_pan(pan - event.relative * _scale())
			_pan_to = null
			_canvas.queue_redraw()
		var at: Vector2 = pan + event.position * _scale()
		var screen := Vector2i((at / Vector2(screen_size)).floor())
		if recorder.memory.seen.has(screen):  # an unseen part of a visited room is black, not the room
			select(map.room_at(at))


## The part of room `id` the player has seen: the only extent the map may show.
func _seen(id: StringName) -> Rect2i:
	return recorder.memory.seen_bounds(map, id, screen_size)


## World cells per canvas unit: one picture pixel (CELLS_PER_PIXEL cells) per window pixel.
func _scale() -> float:
	var view := get_viewport().get_visible_rect().size.x
	var window := float(get_window().size.x) if get_window() else view
	return MapPicture.CELLS_PER_PIXEL * maxf(window / view, 1.0)


func _view_cells() -> Vector2:
	return get_viewport().get_visible_rect().size * _scale()


## Keeps the view inside the world; a world smaller than the view sits centred.
func _clamp_pan(p: Vector2) -> Vector2:
	var world_size := Vector2(map.world_rect().size)
	var view := _view_cells()
	for i in 2:
		p[i] = (world_size[i] - view[i]) / 2.0 if world_size[i] <= view[i] else clampf(p[i], 0.0, world_size[i] - view[i])
	return p


## The nearest pan that shows all of `r`.
func _keep_in_view(r: Rect2) -> Vector2:
	var view := _view_cells()
	var p := pan
	for i in 2:
		if r.position[i] < p[i]:
			p[i] = r.position[i]
		elif r.end[i] > p[i] + view[i]:
			p[i] = r.end[i] - view[i]
	return p


func _draw_map() -> void:
	var k := _scale()
	_canvas.draw_rect(Rect2(Vector2.ZERO, _canvas.size), Color.BLACK)
	_canvas.draw_set_transform(-pan / k, 0.0, Vector2.ONE / k)
	for id in _visited:
		var r := Rect2(map.rect(id))
		_canvas.draw_texture_rect(pictures[id], r, false)
		for o: Dictionary in _overlays[id]:
			_canvas.draw_rect(Rect2(o.rect), o.color)
		if id == tracker.current:
			for s in recorder.memory.room_screens(map, id, screen_size):
				_canvas.draw_rect(Rect2(s * screen_size, screen_size), HIGHLIGHT)
	if selected != &"":
		_draw_outline(selected, OUTLINE_PX * MapPicture.CELLS_PER_PIXEL)  # a window pixel is CELLS_PER_PIXEL cells
	_canvas.draw_set_transform(Vector2.ZERO)


## The outline of the room's seen screens: every screen edge that doesn't touch another of them.
func _draw_outline(id: StringName, width: float) -> void:
	var screens := recorder.memory.room_screens(map, id, screen_size)
	var ss := Vector2(screen_size)
	for s in screens:
		var tl := Vector2(s) * ss
		var edges := [[Vector2i.UP, tl, tl + Vector2(ss.x, 0)], [Vector2i.DOWN, tl + Vector2(0, ss.y), tl + ss],
			[Vector2i.LEFT, tl, tl + Vector2(0, ss.y)], [Vector2i.RIGHT, tl + Vector2(ss.x, 0), tl + ss]]
		for e: Array in edges:
			if not (s + e[0]) in screens:
				_canvas.draw_line(e[1], e[2], Color.WHITE, width)


## The box beside the selected room, kept on screen; hidden when the room has no sentences.
func _place_box() -> void:
	_box.visible = selected != &"" and _lines.get_child_count() > 0
	if not _box.visible:
		return
	var k := _scale()
	var r := Rect2(_seen(selected))
	var view := get_viewport().get_visible_rect().size
	var at := Vector2(r.end.x - pan.x, r.position.y - pan.y) / k + Vector2(4, 0)
	if at.x + _box.size.x > view.x:
		at.x = (r.position.x - pan.x) / k - _box.size.x - 4
	_box.position = at.clamp(Vector2.ZERO, (view - _box.size).max(Vector2.ZERO))
