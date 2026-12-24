class_name ObjectRules
extends RefCounted
## The rule table as plain object settings: pure, no nodes, no engine calls.

## Each kind's own `X IS dir` sum, quantised; gravity is not added.
var door_dir := Vector2i.ZERO
var lift_dir := Vector2i.ZERO
## Own direction plus gravity (unless CRATE IS FLOAT), like MatterRules.word_direction.
var crate_direction := Vector2i.ZERO
var crate_hot := false
var crate_cold := false
var crate_weak := false
var crate_not_solid := false
var crate_leaves: Array[StringName] = []
## Empty while CRATE IS CRATE stands.
var crate_into: Array[StringName] = []
## Empty while SPRING IS SPRING stands, or with no SPRING IS <matter>.
var spring_into: Array[StringName] = []

var _on := {}  # "SUBJECT PROP" -> true for a standing positive IS sentence
var _into := {}  # object word -> matter names it turns into
var _leaves := {}  # object word -> matter names it has


static func build(table: RuleTable) -> ObjectRules:
	var o := ObjectRules.new()
	var own := {}
	var off := {}
	var gravity_sum := Vector2.ZERO
	for s in table.active:
		if s.op == &"HAS":
			if not s.negated and s.subject in Grammar.OBJECTS and s.value in MatterRules.MATERIALS:
				_append(o._leaves, s.subject, MatterRules.MATERIALS[s.value])
		elif s.op == &"IS":
			var flag := "%s %s" % [s.subject, s.value]
			if s.negated:
				off[flag] = true
			elif s.value in MatterRules.MATERIALS and s.subject in Grammar.OBJECTS:
				_append(o._into, s.subject, MatterRules.MATERIALS[s.value])
			else:
				o._on[flag] = true
				if RuleTable.DIRS.has(s.value):
					if s.subject == &"GRAVITY":
						gravity_sum += RuleTable.DIRS[s.value]
					else:
						own[s.subject] = own.get(s.subject, Vector2.ZERO) + RuleTable.DIRS[s.value]
	o.door_dir = MatterRules.net(own.get(&"DOOR", Vector2.ZERO), Vector2.ZERO, false)
	o.lift_dir = MatterRules.net(own.get(&"LIFT", Vector2.ZERO), Vector2.ZERO, false)
	o.crate_direction = MatterRules.net(own.get(&"CRATE", Vector2.ZERO), gravity_sum, o._on.has("CRATE FLOAT"))
	o.crate_hot = o._on.has("CRATE HOT") and not o._on.has("CRATE COLD")
	o.crate_cold = o._on.has("CRATE COLD") and not o._on.has("CRATE HOT")
	o.crate_weak = o._on.has("CRATE WEAK")
	o.crate_not_solid = off.has("CRATE SOLID")
	o.crate_leaves.assign(o._leaves.get(&"CRATE", []))
	o.crate_into = o._targets(&"CRATE")
	o.spring_into = o._targets(&"SPRING")
	return o


## `door` and `lift` cell rules in PixelWorld.set_matter_rules format.
func cell_rules() -> Dictionary:
	var out := {}
	for word in [&"DOOR", &"LIFT"]:
		var rule := {"weak": _on.has("%s WEAK" % word), "leaves": _leaves.get(word, []), "into": _targets(word)}
		var hot := _on.has("%s HOT" % word)
		var cold := _on.has("%s COLD" % word)
		if hot != cold:
			rule["hold_temperature"] = MatterRules.HOT_TEMP if hot else MatterRules.COLD_TEMP
		out[StringName(String(word).to_lower())] = rule
	return out


func _targets(word: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	if not _on.has("%s %s" % [word, word]):
		out.assign(_into.get(word, []))
	return out


static func _append(into: Dictionary, key: StringName, value: StringName) -> void:
	var list: Array[StringName] = into.get(key, [] as Array[StringName])
	if not value in list:
		list.append(value)
	into[key] = list
