class_name ReasonText
extends RefCounted
## Turns a command result into the sentence the status line shows. The sim's reason codes are stable identifiers for
## tests; the player reads these sentences instead. A code with no sentence still reads as a rejection, never as a code.

const SENTENCES := {
	"unknown_floor_kind": "That kind of floor doesn't exist.",
	"insufficient_coins": "Not enough coins.",
	"elevator_at_max_speed": "The elevator is already at its top speed.",
	"elevator_at_max_capacity": "The elevator already carries its most.",
	"elevator_at_max_cars": "The shaft already has its most cars.",
	"landmark_at_max": "The tower already has every landmark.",
	"unknown_floor": "That floor isn't in the tower.",
	"not_a_shop": "That floor isn't a shop.",
	"not_an_office": "That floor isn't an office.",
	"no_open_jobs": "No office has an open job.",
	"no_unemployed_residents": "Nobody is out of work.",
	"invalid_rent_level": "That rent isn't on the list.",
}


## "Label: done." when accepted; "Label: <sentence>" when rejected, with a plain fallback for a code not listed here.
static func message(label: String, result: Dictionary) -> String:
	if bool(result.get("accepted", false)):
		return "%s: done." % label
	var reason := str(result.get("reason", ""))
	return "%s: %s" % [label, SENTENCES.get(reason, "That can't be done right now.")]
