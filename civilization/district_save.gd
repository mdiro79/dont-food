extends "res://save/save_service.gd"

const Settlement = preload("res://civilization/settlement.gd")

func _init(slot := "user://district-civilization.json"):
	super(slot)

func whole(value: Variant, low: int, high: int = 2147483647) -> bool:
	return typeof(value) in [TYPE_FLOAT, TYPE_INT] and is_finite(value) and value == floor(value) and value >= low and value <= high

func stock_valid(value: Variant) -> bool:
	if not value is Dictionary or value.size() != Settlement.GOODS.size():
		return false
	for good in Settlement.GOODS:
		if not whole(value.get(good), 0):
			return false
	return true

func valid(d: Dictionary) -> bool:
	if d.get("version") != VERSION or d.get("region") != "ravenhurst" or d.get("actor") != "larten":
		return false
	if not whole(d.get("minute"), 300):
		return false
	var state: Variant = d.get("settlement")
	if not state is Dictionary or not whole(state.get("hour"), 5) or state.hour != int(d.minute / 60):
		return false
	var player: Variant = state.get("player")
	if not player is Dictionary or not stock_valid(player.get("stock")):
		return false
	if player.stock.values().reduce(func(total, units): return total + units, 0) > 24:
		return false
	for key in ["coins", "skill", "reputation"]:
		if not whole(player.get(key), 0):
			return false
	if not whole(player.get("last_shift"), -1, int(state.hour)):
		return false
	var markets: Variant = state.get("markets")
	if not markets is Array or markets.size() != Settlement.PLACES.size():
		return false
	for market in markets:
		if not market is Dictionary or not stock_valid(market.get("stock")) or not whole(market.get("coins"), 0):
			return false
	var residents: Variant = state.get("residents")
	var defaults: Array = Settlement.new().residents
	if not residents is Array or residents.size() != defaults.size():
		return false
	for i in residents.size():
		var resident: Variant = residents[i]
		if not resident is Dictionary:
			return false
		for key in ["name", "region", "job"]:
			if resident.get(key) != defaults[i][key]:
				return false
		if not whole(resident.get("coins"), 0) or not whole(resident.get("skill"), 0) or not whole(resident.get("hunger"), 0, 12):
			return false
		if not resident.get("action") is String:
			return false
	var cargo: Variant = state.get("cargo")
	if not cargo is Array or cargo.size() > 3:
		return false
	for parcel in cargo:
		if not parcel is Dictionary or parcel.get("good") not in Settlement.GOODS:
			return false
		for key in ["origin", "destination"]:
			if not whole(parcel.get(key), 0, markets.size() - 1):
				return false
		if parcel.origin == parcel.destination or not whole(parcel.get("amount"), 1, 4):
			return false
		if not whole(parcel.get("payment"), 2, 4 * (Settlement.BASE_PRICE[parcel.good] + 10)) or not whole(parcel.get("eta"), int(state.hour) + 1, int(state.hour) + 2):
			return false
	var history: Variant = state.get("history")
	if not history is Array or history.size() > Settlement.HISTORY_LIMIT:
		return false
	for entry in history:
		if not entry is String:
			return false
	if d.has("frontier") and not preload("res://frontier/validation.gd").valid(d.frontier, int(d.minute)):
		return false
	return true
