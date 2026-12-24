class_name RuleTable
extends RefCounted
## What the sentences on the floor currently say.

const DIRS := {&"UP": Vector2(0, -1), &"DOWN": Vector2(0, 1), &"LEFT": Vector2(-1, 0), &"RIGHT": Vector2(1, 0)}

## Every valid sentence, live or inert.
var sentences: Array[Sentence] = []
## Live sentences minus positives cancelled by a live NOT sentence; NOT sentences included.
var active: Array[Sentence] = []
var coyote := 0
var _buttons := {}


static func build(parsed: Array[Sentence]) -> RuleTable:
	var t := RuleTable.new()
	t.sentences = parsed
	var nots := {}
	for s in parsed:
		if s.live and s.negated:
			nots[s.key()] = true
	for s in parsed:
		if s.live and (s.negated or not nots.has(s.key())):
			t.active.append(s)
	for name in Grammar.BUTTONS:
		t._buttons[name] = ButtonRules.new()
	var acting := {}
	for s in t.active:
		if s.negated:
			continue
		var n := int(String(s.value)) if s.value in Grammar.NUMBERS else 0
		if s.subject == &"COYOTE":
			t.coyote += n
		elif s.subject in Grammar.BUTTONS:
			var b: ButtonRules = t._buttons[s.subject]
			if s.op == &"NEEDS":
				if not s.value in b.needs:
					b.needs.append(s.value)
					b.has_needs = true
			elif s.value in Grammar.NUMBERS:
				b.charges += n
			elif DIRS.has(s.value):
				b.direction += DIRS[s.value]
			else:
				acting[[s.subject, s.value]] = true
	for name in Grammar.BUTTONS:
		var b: ButtonRules = t._buttons[name]
		b.direction = b.direction.normalized()  # normalized() of a zero vector is zero
		for a in Grammar.ACTIONS:
			if acting.has([name, a]):
				b.actions.append(a)
		if b.actions.is_empty():
			b.actions.append(name)
	return t


func button(name: StringName) -> ButtonRules:
	return _buttons[name]


func glowing_tiles() -> PackedInt32Array:
	var out := PackedInt32Array()
	for s in active:
		for tile in s.tiles:
			if not tile in out:
				out.append(tile)
	return out


func describe() -> PackedStringArray:
	var out := PackedStringArray()
	for s in active:
		out.append(s.text())
	out.sort()
	return out
