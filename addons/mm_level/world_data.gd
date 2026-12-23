@tool
class_name WorldData
extends Resource
## The world file: grid and screen size, the colour-to-material palette used by room PNGs,
## and where the player starts.
##
## Defaults are part of the file format: Godot omits values equal to the default when saving, so
## changing a default silently changes every saved file. Never change a default; add a new field.

## World size in screens.
@export var grid_size := Vector2i(14, 12)
## One screen in cells.
@export var screen_size := Vector2i(480, 270)
## Opaque PNG colour -> material name. Alpha 0 is always air.
@export var palette: Dictionary[Color, StringName]
@export var start_room: StringName
@export var start_entrance: StringName


## World size in cells.
func world_size() -> Vector2i:
	return grid_size * screen_size


## World cell of a room's top-left corner.
func room_origin(room: Room) -> Vector2i:
	return room.screens.position * screen_size
