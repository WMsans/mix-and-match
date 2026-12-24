class_name RuleParser
extends RefCounted
## Turns linked word tiles into sentences.


## `right[i]` / `down[i]` are tile i's right / down neighbour index, or -1.
## Order: run start index, horizontal before vertical, then window start.
static func parse(texts: Array[StringName], right: PackedInt32Array, down: PackedInt32Array) -> Array[Sentence]:
	var out: Array[Sentence] = []
	var has_left := {}
	var has_up := {}
	for i in texts.size():
		if right[i] >= 0:
			has_left[right[i]] = true
		if down[i] >= 0:
			has_up[down[i]] = true
	for i in texts.size():
		if not has_left.has(i):
			_windows(texts, _run(i, right, texts.size()), out)
		if not has_up.has(i):
			_windows(texts, _run(i, down, texts.size()), out)
	return out


static func _run(start: int, next: PackedInt32Array, limit: int) -> PackedInt32Array:
	var run := PackedInt32Array([start])
	while next[run[-1]] >= 0 and run.size() < limit:  # limit guards against link cycles
		run.append(next[run[-1]])
	return run


static func _windows(texts: Array[StringName], run: PackedInt32Array, out: Array[Sentence]) -> void:
	for s in run.size() - 2:
		var neg := s + 3 < run.size() and texts[run[s + 2]] == &"NOT"
		var v := s + (3 if neg else 2)
		if v >= run.size():
			continue
		var subject := texts[run[s]]
		var op := texts[run[s + 1]]
		var value := texts[run[v]]
		if not (Grammar.is_subject(subject) and op in Grammar.OPERATORS
				and (not neg or Grammar.can_neighbour(op, &"NOT")) and Grammar.is_value(value)):
			continue
		var sentence := Sentence.new()
		sentence.subject = subject
		sentence.op = op
		sentence.negated = neg
		sentence.value = value
		sentence.tiles = run.slice(s, v + 1)
		sentence.live = Grammar.fits(subject, op, value)
		out.append(sentence)
