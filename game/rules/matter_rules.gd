class_name MatterRules
extends RefCounted
## The rule table as plain engine settings: pure, no nodes, no engine calls.

const MATERIALS := {&"WATER": &"water", &"ICE": &"ice", &"SAND": &"sand", &"ROCK": &"rock", &"WOOD": &"wood", &"LAVA": &"lava"}
## Materials that fall, flow or rise; rock, wood and ice never move.
const MOVERS: Array[StringName] = [&"water", &"sand", &"lava"]
const GASES: Array[StringName] = [&"steam", &"smoke", &"fire"]
## Held hot by their material data; NOT HOT lets them cool.
const NATIVE_HOT: Array[StringName] = [&"lava", &"fire"]
## The Core's seals: matter with no heat or fire data of its own. `build` gives each only the sentences that
## open it, so no other rule reaches one.
const ROCK_SEAL := &"rock_seal"
const ICE_SEAL := &"ice_seal"
const WOOD_SEAL := &"wood_seal"
## The Apex's fluid. No word names it: `build` gives it the way gravity goes and nothing else.
const RADIANT := &"radiant"
const HOT_TEMP := 1500
const COLD_TEMP := -50
## Per second; a coasting body (net direction still) slows by this: a throw coasts THROW_SPEED / this = 140 cells.
const STILL_DAMPING := 3.3

## Sign-quantised sum of every GRAVITY IS dir.
var gravity := Vector2i.ZERO
## The exact argument for PixelWorld.set_matter_rules.
var materials := {}
var word_direction := Vector2i.ZERO
var word_hot := false
var word_cold := false
var word_not_solid := false

var _not_weak := {}


static func net(own: Vector2, gravity_sum: Vector2, floats: bool) -> Vector2i:
	var v := own if floats else own + gravity_sum
	return Vector2i(signi(int(v.x)), signi(int(v.y)))


static func build(table: RuleTable) -> MatterRules:
	var m := MatterRules.new()
	var own := {}  # subject -> summed direction sentences
	var on := {}  # "SUBJECT PROP" -> true for a standing positive IS sentence
	var off := {}  # the same for a standing IS NOT sentence
	var gravity_sum := Vector2.ZERO
	var transforms := {}
	var has := {}
	for s in table.active:
		if s.op == &"HAS":
			if not s.negated and s.subject in MATERIALS:
				_add(has, MATERIALS[s.subject], MATERIALS.get(s.value, &""))
			continue
		if s.op != &"IS":
			continue
		var flag := "%s %s" % [s.subject, s.value]
		if s.negated:
			off[flag] = true
		elif s.value in MATERIALS and s.subject in MATERIALS and s.value != s.subject:
			_add(transforms, MATERIALS[s.subject], MATERIALS[s.value])
		else:
			on[flag] = true
			if RuleTable.DIRS.has(s.value):
				if s.subject == &"GRAVITY":
					gravity_sum += RuleTable.DIRS[s.value]
				else:
					own[s.subject] = own.get(s.subject, Vector2.ZERO) + RuleTable.DIRS[s.value]
	m.gravity = net(Vector2.ZERO, gravity_sum, false)

	for word: StringName in MATERIALS:
		var name: StringName = MATERIALS[word]
		var rule := {
			"solid": on.has("%s SOLID" % word), "not_solid": off.has("%s SOLID" % word),
			"weak": on.has("%s WEAK" % word), "unfix": off.has("%s HOT" % word) and name in NATIVE_HOT,
			"into": [] if on.has("%s %s" % [word, word]) else transforms.get(name, []),
			"leaves": has.get(name, []),
		}
		if name in MOVERS:
			rule["direction"] = net(own.get(word, Vector2.ZERO), gravity_sum, on.has("%s FLOAT" % word))
		var heat := _held(on, word)
		if heat != 0:
			rule["hold_temperature"] = heat
		if off.has("%s WEAK" % word):
			m._not_weak[name] = true
		m.materials[name] = rule
	# ROCK IS WEAK + a hit or ROCK IS SAND; ICE IS WATER; WOOD IS HOT, which makes it plain wood that burns
	m.materials[ROCK_SEAL] = {"weak": m.materials[&"rock"].weak, "into": _only(m.materials[&"rock"].into, &"sand")}
	m.materials[ICE_SEAL] = {"into": _only(m.materials[&"ice"].into, &"water")}
	m.materials[WOOD_SEAL] = {"into": [&"wood"] if _held(on, &"WOOD") == HOT_TEMP else []}
	m.materials[RADIANT] = {"direction": m.gravity}
	for gas in GASES:
		m.materials[gas] = {"direction": net(Vector2.ZERO, -gravity_sum, false)}

	m.word_direction = net(own.get(&"WORD", Vector2.ZERO), gravity_sum, on.has("WORD FLOAT"))
	m.word_hot = on.has("WORD HOT") and not on.has("WORD COLD")
	m.word_cold = on.has("WORD COLD") and not on.has("WORD HOT")
	m.word_not_solid = off.has("WORD SOLID")
	return m


## HOT_TEMP, COLD_TEMP, or 0 for neither (both cancel).
static func _held(on: Dictionary, word: StringName) -> int:
	var hot := on.has("%s HOT" % word)
	var cold := on.has("%s COLD" % word)
	return HOT_TEMP if hot and not cold else COLD_TEMP if cold and not hot else 0


## `target` alone if `into` has it, else nothing.
static func _only(into: Array, target: StringName) -> Array:
	return [target] if target in into else []


static func _add(into: Dictionary, key: StringName, value: StringName) -> void:
	var list: Array[StringName] = into.get(key, [] as Array[StringName])
	if value != &"" and not value in list:
		list.append(value)
	into[key] = list


func direction_of(material: StringName) -> Vector2i:
	return materials.get(material, {}).get("direction", Vector2i.ZERO)


## Can DIG bore it: powders and ice natively (unless NOT WEAK), anything WEAK.
func diggable(material: StringName, is_powder: bool) -> bool:
	return ((is_powder or material == &"ice") and not _not_weak.has(material)) \
		or materials.get(material, {}).get("weak", false)


## Its HAS products, each through its transform as the engine's chemistry does: what would produce
## X produces X's targets (an even pick among them), not followed further.
func leaves_of(material: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for product: StringName in materials.get(material, {}).get("leaves", []):
		var into: Array = materials.get(product, {}).get("into", [])
		for m: StringName in (into if not into.is_empty() else [product]):
			out.append(m)
	return out
