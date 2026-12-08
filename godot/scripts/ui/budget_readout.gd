class_name BudgetReadout
extends Label
## The line under the demand line: how the last resolved day paid for itself, in income, upkeep and net. A shortfall is
## named in words. Presentation only: every number comes from the day's report.

const EMPTY := "No day has ended yet."


func _init() -> void:
	name = "budget_readout"
	UiText.track(self, 20)
	text = EMPTY


func show_day(report: Dictionary) -> void:
	var income := int(report.get("income", 0))
	var upkeep := int(report.get("expenses", 0))
	var net := income - upkeep
	text = "Last day: %d in, %d upkeep, net %s" % [income, upkeep, ("+%d" % net) if net > 0 else str(net)]
	if int(report.get("shortfall", 0)) > 0:
		text += ". Upkeep was not fully paid"


func clear() -> void:
	text = EMPTY
