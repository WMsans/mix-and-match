class_name ButtonRules
extends RefCounted
## One button's row of the rule table.

var charges := 0
var needs: Array[StringName] = []
var has_needs := false
## Gravity frame (UP = (0, -1)); normalised sum, ZERO when none or cancelled out.
var direction := Vector2.ZERO
## In Grammar.ACTIONS order; just the button's own name when no action sentence.
var actions: Array[StringName] = []
