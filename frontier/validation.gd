extends RefCounted

const Atlas = preload("res://frontier/atlas.gd")
const Logistics = preload("res://frontier/logistics.gd")

static func number(value: Variant) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(value)

static func whole(value: Variant, low: int, high := 2147483647) -> bool:
	return number(value) and value == floor(value) and value >= low and value <= high

static func stock(value: Variant) -> bool:
	if not value is Dictionary or value.size() != Atlas.GOODS.size():
		return false
	for good in Atlas.GOODS:
		if not whole(value.get(good), 0):
			return false
	return true

static func town_list(value: Variant) -> bool:
	if not value is Array or value.size() > Atlas.TOWN_NAMES.size():
		return false
	var seen := {}
	for town in value:
		if not whole(town, 0, Atlas.TOWN_NAMES.size() - 1) or seen.has(int(town)):
			return false
		seen[int(town)] = true
	return true

static func valid(state: Variant, minute: int) -> bool:
	if not state is Dictionary or not number(state.get("x")) or not number(state.get("z")):
		return false
	if not Atlas.inside(Vector2(state.x, state.z)) or not stock(state.get("bag")):
		return false
	if state.bag.values().reduce(func(total, amount): return total + amount, 0) > Logistics.CAPACITY:
		return false
	if not town_list(state.get("visited")) or not town_list(state.get("roads")):
		return false
	var markets: Variant = state.get("markets")
	if not markets is Array or markets.size() != Atlas.TOWN_NAMES.size():
		return false
	for market in markets:
		if not market is Dictionary or not whole(market.get("coins"), 0) or not stock(market.get("stock")):
			return false
		var wages: Variant = market.get("wages")
		if not wages is Array or wages.size() != Logistics.WORKERS.size():
			return false
		for wage in wages:
			if not whole(wage, 0):
				return false
	var estates: Variant = state.get("estates")
	if not estates is Dictionary or estates.size() > markets.size():
		return false
	for id in estates:
		if id != str(int(id)) or not whole(int(id), 0, markets.size() - 1):
			return false
		var estate: Variant = estates[id]
		if not estate is Dictionary or not estate.get("built") is bool or not stock(estate.get("stock")):
			return false
		var stored: int = estate.stock.values().reduce(func(total, amount): return total + int(amount), 0)
		if stored > (Logistics.DEPOT_CAPACITY if estate.built else 0):
			return false
	var freight: Variant = state.get("freight")
	if not freight is Array or freight.size() > 17:
		return false
	var links := {}
	for parcel in freight:
		if not parcel is Dictionary or parcel.get("good") not in Atlas.GOODS:
			return false
		if not whole(parcel.get("from"), 0, markets.size() - 1) or not whole(parcel.get("to"), 0, markets.size() - 1):
			return false
		if not is_equal_approx(Atlas.center(int(parcel.from)).distance_to(Atlas.center(int(parcel.to))), Atlas.DISTANCE):
			return false
		if not whole(parcel.get("start"), 0, minute) or not whole(parcel.get("due"), minute + 1, minute + 42):
			return false
		if int(parcel.due - parcel.start) not in [27, 42] or not whole(parcel.get("amount"), 2, 2):
			return false
		if not whole(parcel.get("payment"), 4, 2 * (Logistics.RAW_PRICES[parcel.good] + 10)):
			return false
		var link := Vector2i(mini(int(parcel.from), int(parcel.to)), maxi(int(parcel.from), int(parcel.to)))
		if links.has(link):
			return false
		links[link] = true
	var spent: Variant = state.get("spent")
	var contracts: Variant = state.get("contracts")
	if not spent is Dictionary or spent.size() > 900 or not contracts is Dictionary or contracts.size() > 24:
		return false
	for id in spent:
		var site := Atlas.site_by_id(id)
		if site.is_empty() or not whole(spent[id], 1, site.capacity):
			return false
	var reserved := {}
	for id in contracts:
		var town := int(id.get_slice(":", 0))
		var worker := int(id.get_slice(":", 1))
		if town < 0 or town >= markets.size() or worker < 0 or worker >= Logistics.WORKERS.size() or id != "%d:%d" % [town, worker]:
			return false
		var order: Variant = contracts[id]
		if not order is Dictionary or not order.get("site") is String or not order.get("complete") is bool:
			return false
		var site := Atlas.site_by_id(order.site)
		if site.is_empty() or not whole(order.get("amount"), 3, 3) or not whole(order.get("wage"), 5 if worker == 0 else 8, 5 if worker == 0 else 8):
			return false
		if not whole(order.get("start"), 0, minute) or not whole(order.get("due"), int(order.start) + 1, minute + 120) or order.complete != (order.due <= minute):
			return false
		if order.complete:
			if spent.get(order.site, 0) < order.amount:
				return false
		else:
			reserved[order.site] = reserved.get(order.site, 0) + order.amount
			if spent.get(order.site, 0) + reserved[order.site] > site.capacity:
				return false
	return true
