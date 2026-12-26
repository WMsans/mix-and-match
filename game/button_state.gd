class_name ButtonState
extends RefCounted
## Charges and refill of one button.

var charges := 0
## A press started an action on the last tick.
var just_fired := false


## Refills to the rule's count when it has no NEED or one of its NEEDs is touched; never above the count.
func refill(rules: ButtonRules, touching: Array[StringName]) -> void:
	if not rules.has_need or rules.need.any(func(n: StringName) -> bool: return n in touching):
		charges = rules.charges
	charges = mini(charges, rules.charges)


## Spends one charge; false when there is none.
func fire() -> bool:
	if charges == 0:
		return false
	charges -= 1
	return true
