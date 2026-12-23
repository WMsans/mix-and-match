class_name RoomObject
extends Resource
## Base class of the things a room places besides words: doors, lifts, crates, springs, lights.
## Positions and sizes are room-local cells: origin at the room's top-left, y down.

## Orientation of a door or lift: H lies horizontal, V stands vertical.
enum Axis { H, V }
