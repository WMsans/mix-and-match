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

const ALIASABLE: Array[StringName] = [&"DOOR", &"LIFT"]


static func build(table: RuleTable) -> ObjectRules:
	var o := ObjectRules.new()
	var aliases := {}  # door/lift -> the other one whose rules it takes
	var own := {}  # subject -> summed direction sentences
	var on := {}  # subject -> {value: true}
	var off := {}  # subject -> {value: true}
	var into := {}  # subject -> matter names it turns into
	var leaves := {}  # subject -> matter names it has
	var gravity_sum := Vector2.ZERO
	for s in table.active:
		if s.op == &"IS" and not s.negated and s.subject in ALIASABLE and s.value in ALIASABLE \
				and s.value != s.subject:
			aliases[s.subject] = s.value
			continue
		if s.op == &"HAS":
			if not s.negated and s.subject in Grammar.OBJECTS and s.value in MatterRules.MATERIALS:
				_append(leaves, s.subject, MatterRules.MATERIALS[s.value])
		elif s.op == &"IS":
			if s.negated:
				_mark(off, s.subject, s.value)
			elif s.value in MatterRules.MATERIALS and s.subject in Grammar.OBJECTS:
				_append(into, s.subject, MatterRules.MATERIALS[s.value])
			else:
				_mark(on, s.subject, s.value)
				if RuleTable.DIRS.has(s.value):
					if s.subject == &"GRAVITY":
						gravity_sum += RuleTable.DIRS[s.value]
					else:
						own[s.subject] = own.get(s.subject, Vector2.ZERO) + RuleTable.DIRS[s.value]

	var dirs := {}
	var resolved_off := {}
	for word: StringName in Grammar.OBJECTS:
		var dir := Vector2.ZERO
		for src in _sources(word, aliases):
			dir += own.get(src, Vector2.ZERO)
			for value in on.get(src, {}):
				o._on["%s %s" % [word, value]] = true
			for value in off.get(src, {}):
				resolved_off["%s %s" % [word, value]] = true
			for matter in into.get(src, []):
				_append(o._into, word, matter)
			for matter in leaves.get(src, []):
				_append(o._leaves, word, matter)
		dirs[word] = dir

	o.door_dir = MatterRules.net(dirs.get(&"DOOR", Vector2.ZERO), Vector2.ZERO, false)
	o.lift_dir = MatterRules.net(dirs.get(&"LIFT", Vector2.ZERO), Vector2.ZERO, false)
	o.crate_direction = MatterRules.net(dirs.get(&"CRATE", Vector2.ZERO), gravity_sum,
		o._on.has("CRATE FLOAT"))
	o.crate_hot = o._on.has("CRATE HOT") and not o._on.has("CRATE COLD")
	o.crate_cold = o._on.has("CRATE COLD") and not o._on.has("CRATE HOT")
	o.crate_weak = o._on.has("CRATE WEAK")
	o.crate_not_solid = resolved_off.has("CRATE SOLID")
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


## `word` plus every object whose rules it takes through an object alias, once each.
static func _sources(word: StringName, aliases: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = [word]
	var i := 0
	while i < out.size():
		var other: StringName = aliases.get(out[i], &"")
		if other != &"" and not other in out:
			out.append(other)
		i += 1
	return out


static func _mark(into: Dictionary, key: StringName, value: StringName) -> void:
	var values: Dictionary = into.get(key, {})
	values[value] = true
	into[key] = values


static func _append(into: Dictionary, key: StringName, value: StringName) -> void:
	var list: Array[StringName] = into.get(key, [] as Array[StringName])
	if not value in list:
		list.append(value)
	into[key] = list
