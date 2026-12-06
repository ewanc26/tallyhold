class_name DaySummary
extends RefCounted
## Formats a resolved day for the status line under the tower. The day number is the new snapshot day, so the
## first resolved day reads as day 1. Counts are singular at one and plural otherwise.


static func format(report: Dictionary, day: int) -> String:
	var income := int(report.get("income", 0))
	return "Day %d ended: %s, %s, %s, %s." % [
		day,
		_count(int(report.get("elevator_trips", 0)), "elevator trip"),
		_count(int(report.get("arrivals", 0)), "arrival"),
		_count(int(report.get("departures", 0)), "departure"),
		"%s earned" % _count(income, "coin"),
	]


static func _count(value: int, noun: String) -> String:
	return "%d %s%s" % [value, noun, "" if value == 1 else "s"]
