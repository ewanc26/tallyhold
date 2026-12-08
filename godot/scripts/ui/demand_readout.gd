class_name DemandReadout
extends Label
## The line under the top bar that says what the tower needs: open jobs, residents out of work, free rooms, and what the shaft carries.
## Presentation only. The words carry the meaning, so no colour is needed to read it.

func _init() -> void:
	name = "demand_readout"
	UiText.track(self, 20)


func show_snapshot(snapshot: Dictionary) -> void:
	text = "Jobs open: %d      Unemployed: %d      Free rooms: %d      Carries %d a day" % [
		int(snapshot.get("open_jobs", 0)),
		int(snapshot.get("unemployed", 0)),
		int(snapshot.get("free_rooms", 0)),
		int(snapshot.get("daily_capacity", 0)),
	]
