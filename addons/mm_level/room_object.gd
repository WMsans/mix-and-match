@tool
class_name RoomObject
extends Node2D
## Base class of the things a room places besides words: doors, lifts, crates, springs, lights.
## Positions and sizes are room-local cells: origin at the room's top-left, y down.

## Track axis of a door or lift: the direction it slides along (H = left/right, V = up/down).
enum Axis { H, V }
