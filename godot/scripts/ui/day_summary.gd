class_name DaySummary
extends RefCounted
## Formats a resolved day for the status line under the tower. The day number is the new snapshot day, so the
## first resolved day reads as day 1. Counts are singular at one and plural otherwise.


static func format(report: Dictionary, day: int) -> String:
	var income := int(report.get("income", 0))
	var text := "Day %d ended: %s, %s, %s, %s" % [
		day,
		_count(int(report.get("elevator_trips", 0)), "elevator trip"),
		_count(int(report.get("arrivals", 0)), "arrival"),
		_count(int(report.get("departures", 0)), "departure"),
		"%s earned" % _count(income, "coin"),
	]
	var expenses := int(report.get("expenses", 0))
	if expenses > 0:
		text += ", %s upkeep" % _count(expenses, "coin")
	text += "."
	# Residents below the rent threshold pay nothing, so the status line says how many paid no rent.
	var without_rent := int(report.get("residents_without_rent", 0))
	if without_rent > 0:
		text += " %s paid no rent: they are below the rent threshold." % _count(without_rent, "resident")
	# Unpaid upkeep costs every resident satisfaction, so the status line says so in words.
	if int(report.get("shortfall", 0)) > 0:
		text += " Upkeep was not fully paid: residents are less content."
	return text


static func _count(value: int, noun: String) -> String:
	return "%d %s%s" % [value, noun, "" if value == 1 else "s"]
