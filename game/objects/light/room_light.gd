@tool
class_name RoomLight
extends RoomObject
## A point light. Its position is the light's centre (room-local cell) and `radius` is in cells.
## Its child Light lights the world.

@export var color: Color = Color.WHITE:
	set(value):
		color = value
		_fit()
		queue_redraw()
@export var radius: float = 96.0:
	set(value):
		radius = value
		_fit()
@export_group("Look")
## The dot drawn at the source, in cells.
@export var dot_radius := 4.0:
	set(value):
		dot_radius = value
		queue_redraw()

var light: PixelLight


func _notification(what: int) -> void:
	if what == NOTIFICATION_SCENE_INSTANTIATED:
		light = get_node_or_null("Light") as PixelLight
		if light:
			_fit()


func _fit() -> void:
	if light:
		light.color = color
		light.radius = radius


func _draw() -> void:
	draw_circle(Vector2.ZERO, dot_radius, color)
