class_name Commute
extends RefCounted
## Plays the day's commute on the floor rooms when the car's doors open at a floor. Commuters who live on that floor
## and have a job elsewhere leave for work; workers whose job is on that floor arrive, once each per day. The car's
## stops set the timing. This is presentation: it does not model each trip, and it changes no state.

var _arrived: Dictionary = {}


## Where the car stops for the commute, top floor first: the row tops and the floor ids, in matching order. Only floors
## where a commuter lives or works, so every commute has a stop to start from. With no employed residents, every room.
static func stop_plan(rooms: Array, residents: Array) -> Dictionary:
	var involved := {}
	for r in residents:
		if int(r.get("job_floor_id", -1)) >= 0:
			involved[int(r.get("home_floor_id", -1))] = true
			involved[int(r.get("job_floor_id", -1))] = true
	var stops: Array = []
	var floor_ids: Array = []
	for child in rooms:
		if child is FloorRoom and (involved.is_empty() or involved.has(child.floor_id)):
			stops.append(child.position.y)
			floor_ids.append(child.floor_id)
	return {"stops": stops, "floor_ids": floor_ids}


## Starts a new day: every worker may arrive again.
func start_day() -> void:
	_arrived.clear()


## Applies one stop of the car to the rooms, given the floor the doors opened at.
func stop_opened(rooms: Array, residents: Array, floor_id: int) -> void:
	for child in rooms:
		if not (child is FloorRoom) or child.floor_id != floor_id:
			continue
		for r in residents:
			if int(r.get("home_floor_id", -1)) == floor_id and int(r.get("job_floor_id", -1)) >= 0:
				child.commute_out(int(r.get("id", 0)))
		var seat := 0
		for r in residents:
			var resident_id := int(r.get("id", 0))
			var works_here := int(r.get("job_floor_id", -1)) == floor_id
			if works_here and int(r.get("home_floor_id", -1)) != floor_id and not _arrived.has(resident_id):
				_arrived[resident_id] = true
				child.commute_in(resident_id, seat)
				seat += 1
