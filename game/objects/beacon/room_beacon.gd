@tool
class_name RoomBeacon
extends RoomLight
## A light that waits for `matter`: once `enough` cells of it have rested in one of its bowls for `rest_time`, it takes on
## its lit colour and radius for good. ObjectSystem runs it in its room, Life saves it.

## Room-local rects, in cells; each is counted by itself.
@export var bowls: Array[Rect2i] = []:
	set(value):
		bowls = value
		queue_redraw()
@export var matter: StringName = &"radiant"
@export var enough := 400
## Seconds.
@export var rest_time := 1.0
@export_group("Look")
@export var lit_color := Color(1, 0.9, 0.6):
	set(value):
		lit_color = value
		_fit()
@export var lit_radius := 300.0:
	set(value):
		lit_radius = value
		_fit()

## Seconds between two counts.
const CHECK := 0.1

var lit := false:
	set(value):
		lit = value
		_fit()
		queue_redraw()
## Set by ObjectSystem: the room it is in.
var room: StringName
var _rested := 0.0
var _since := 0.0


func run(world: PixelWorld, delta: float) -> void:
	_since += delta
	if lit or _since < CHECK:
		return
	_rested = _rested + _since if _filled(world) else 0.0
	_since = 0.0
	if _rested >= rest_time:
		lit = true


func _filled(world: PixelWorld) -> bool:
	for bowl in bowls:
		var left := enough
		var at := Vector2i(global_position - position) + bowl.position
		for y in range(bowl.size.y - 1, -1, -1):
			for x in bowl.size.x:
				if world.get_material_at(at + Vector2i(x, y)) == matter:
					left -= 1
			if left <= 0:
				return true
	return false


func _fit() -> void:
	if light:
		light.color = lit_color if lit else color
		light.radius = lit_radius if lit else radius


func _draw() -> void:
	draw_circle(Vector2.ZERO, dot_radius, lit_color if lit else color)
	if Engine.is_editor_hint():
		for bowl in bowls:
			draw_rect(Rect2(Vector2(bowl.position) - position, bowl.size), lit_color, false)
