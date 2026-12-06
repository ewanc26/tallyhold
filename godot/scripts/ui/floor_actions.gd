class_name FloorActions
extends RefCounted
## Picks the floor a restock or staff command should target from a snapshot.


## For shops, prefer one that is out of stock, else the lowest stock. For offices, the one with the most open
## posts. Returns an empty dictionary when none qualifies.
static func pick(snapshot: Dictionary, kind_group: String, by_stock: bool) -> Dictionary:
	var best := {}
	var best_key := 999999
	for floor_data in snapshot.get("floors", []):
		if typeof(floor_data) != TYPE_DICTIONARY:
			continue
		if kind_group == "office":
			var jobs := int(floor_data.get("jobs", 0))
			var filled := int(floor_data.get("filled", 0))
			if jobs <= 0 or filled >= jobs:
				continue
			var open_posts := jobs - filled
			if best.is_empty() or open_posts > best_key:
				best = floor_data
				best_key = open_posts
		elif by_stock:
			if not bool(floor_data.get("is_shop", false)):
				# Backward-compatible fallback for snapshots without the flag.
				var kind := str(floor_data.get("kind", ""))
				if kind in ["home", "office", "park", "unknown"]:
					continue
			var stock := int(floor_data.get("stock", 0))
			# Prefer out of stock (key 0), else lowest stock.
			var key := 0 if stock == 0 else stock + 1
			if best.is_empty() or key < best_key:
				best = floor_data
				best_key = key
	return best
