class_name Sentence
extends RefCounted
## One parsed sentence: subject op [NOT] value.

var subject: StringName
var op: StringName
var negated: bool
var value: StringName
## Input tile indices in reading order.
var tiles: PackedInt32Array
## True when the value fits the subject (otherwise valid but inert).
var live: bool


func text() -> String:
	return "%s %s %s%s" % [subject, op, "NOT " if negated else "", value]


## Text without NOT: a NOT sentence cancels the plain one with the same key.
func key() -> String:
	return "%s %s %s" % [subject, op, value]
