@tool
class_name Room
extends Node2D
## One room scene root: its place on the world grid. Its format nodes are direct children;
## matter is the PNG next to this scene. Every position here is a room-local cell
## (origin top-left, y down).

@export var screens: Rect2i:
	set(value):
		screens = value
		queue_redraw()

## Editor-only preview image and neighbour textures, filled by the level editor plugin.
var editor_matter: Image
var editor_screen_size: Vector2i
var editor_neighbours: Array = []

var _matter_texture: ImageTexture


func room_id() -> StringName:
	if scene_file_path:
		return StringName(scene_file_path.get_file().get_basename())
	return StringName(name)


func entrance(id: StringName) -> RoomEntrance:
	for child in get_children():
		if child is RoomEntrance and child.name == id:
			return child
	return null


func editor_matter_changed() -> void:
	_matter_texture = ImageTexture.create_from_image(editor_matter) if editor_matter != null else null
	queue_redraw()


func _draw() -> void:
	if not Engine.is_editor_hint() or editor_matter == null:
		return
	if _matter_texture == null:
		_matter_texture = ImageTexture.create_from_image(editor_matter)
	var size := Vector2(editor_matter.get_size())
	draw_texture(_matter_texture, Vector2.ZERO)
	for neighbour: Array in editor_neighbours:
		var offset: Vector2 = neighbour[0]
		var texture: Texture2D = neighbour[1]
		draw_texture(texture, offset, Color(1, 1, 1, 0.35))
	if editor_screen_size.x > 0 and editor_screen_size.y > 0:
		var line_color := Color(1, 1, 1, 0.5)
		for x in range(editor_screen_size.x, int(size.x), editor_screen_size.x):
			draw_line(Vector2(x, 0), Vector2(x, size.y), line_color)
		for y in range(editor_screen_size.y, int(size.y), editor_screen_size.y):
			draw_line(Vector2(0, y), Vector2(size.x, y), line_color)
