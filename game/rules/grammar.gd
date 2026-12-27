class_name Grammar
extends RefCounted
## Word kinds and which words may sit side by side in a sentence.

const BUTTONS: Array[StringName] = [&"JUMP", &"DASH"]
const MECHANICS: Array[StringName] = [&"COYOTE", &"GRAVITY"]
const MATTER: Array[StringName] = [&"WATER", &"ICE", &"SAND", &"ROCK", &"WOOD", &"LAVA"]
const SOLID_MATTER: Array[StringName] = [&"ROCK", &"WOOD", &"ICE"]
const OBJECTS: Array[StringName] = [&"DOOR", &"LIFT", &"CRATE", &"SPRING", &"WORD"]
const OPERATORS: Array[StringName] = [&"IS", &"NEED", &"HAS"]
const NUMBERS: Array[StringName] = [&"1", &"2", &"3"]
const DIRECTIONS: Array[StringName] = [&"UP", &"DOWN", &"LEFT", &"RIGHT"]
const PROPERTIES: Array[StringName] = [&"SOLID", &"WEAK", &"HOT", &"COLD", &"FLOAT"]
const ACTIONS: Array[StringName] = [&"JUMP", &"DASH", &"DIG", &"CLIMB", &"GLIDE", &"BLINK"]


static func is_subject(w: StringName) -> bool:
	return w in BUTTONS or w in MECHANICS or w in MATTER or w in OBJECTS


static func is_value(w: StringName) -> bool:
	return (w in NUMBERS or w in DIRECTIONS or w in PROPERTIES or w in ACTIONS
		or w == &"GROUND" or w == &"WALL" or w in MATTER or w in OBJECTS or w in MECHANICS)


## Can `b` directly follow `a` in a sentence (subject, operator, [NOT], value)?
static func can_neighbour(a: StringName, b: StringName) -> bool:
	if a in OPERATORS:
		return b == &"NOT" or is_value(b)
	if a == &"NOT":
		return is_value(b)
	return is_subject(a) and b in OPERATORS


## Does `value` make sense for `subject op` (a live sentence rather than an inert one)?
static func fits(subject: StringName, op: StringName, value: StringName) -> bool:
	if op == &"IS" and value == subject:
		return is_subject(subject)
	if subject in BUTTONS:
		if op == &"IS":
			return value in NUMBERS or value in DIRECTIONS or value in ACTIONS
		return op == &"NEED" and (value == &"GROUND" or value == &"WALL" or value in MATTER or value in OBJECTS)
	if subject == &"COYOTE":
		return op == &"IS" and value in NUMBERS
	if subject == &"GRAVITY":
		return op == &"IS" and value in DIRECTIONS
	if subject == &"SPRING":
		# A spring emits matter; only turning it into other matter does anything.
		return op == &"IS" and value in MATTER
	if subject == &"DOOR" or subject == &"LIFT":
		# Doors and lifts hold their place and are always solid: no FLOAT, no SOLID.
		if op == &"IS" and (value == &"FLOAT" or value == &"SOLID"):
			return false
		# A door may play the lift's rules, and a lift the door's.
		if op == &"IS" and (value == &"DOOR" or value == &"LIFT"):
			return true
	if subject in MATTER or subject in OBJECTS:
		if op == &"IS":
			# Solid matter never moves: directions and FLOAT do nothing to it.
			if subject in SOLID_MATTER and (value in DIRECTIONS or value == &"FLOAT"):
				return false
			return value in DIRECTIONS or value in PROPERTIES or value in MATTER
		return op == &"HAS" and value in MATTER
	return false
