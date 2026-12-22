extends RefCounted

const Atlas = preload("res://frontier/atlas.gd")
const CAPACITY := 48
const DEPOT_CAPACITY := 72
const RAW_PRICES := {"wood": 4, "stone": 5, "clay": 4, "ore": 8, "fiber": 5, "boards": 9, "brick": 10, "iron": 16, "cloth": 12}
const RECIPES := {
	"boards": {"input": "wood", "units": 2, "output": 1, "towns": ["meadow", "forest"]},
	"brick": {"input": "clay", "units": 2, "output": 1, "towns": ["coast", "badlands"]},
	"iron": {"input": "ore", "units": 2, "output": 1, "towns": ["highland", "dunes"]},
	"cloth": {"input": "fiber", "units": 2, "output": 1, "towns": ["meadow", "coast"]},
}
const WORKERS := ["Ari", "Neris"]

var bag := {}
var spent := {}
var contracts := {}
var visited: Array = []
var markets: Array = []
var roads: Array = []
var freight: Array = []
var estates := {}
var position := Atlas.center(0) + Vector2(0, 15)

func _init() -> void:
	for good in Atlas.GOODS:
		bag[good] = 0
	for town in Atlas.TOWN_NAMES.size():
		var biome: String = Atlas.REGION_BIOMES[town]
		var stock := {}
		for good in Atlas.GOODS:
			stock[good] = 6 if good in Atlas.MATERIALS[biome] else 2
		markets.append({"coins": 45, "stock": stock, "wages": [0, 0]})

func carried() -> int:
	var count := 0
	for amount in bag.values():
		count += int(amount)
	return count

func price(town: int, good: String) -> int:
	return maxi(2, RAW_PRICES[good] + clampi(5 - int(markets[town].stock[good]), -3, 10))

func reserved() -> Dictionary:
	var result := {}
	for order in contracts.values():
		if not order.complete:
			result[order.site] = int(result.get(order.site, 0)) + int(order.amount)
	return result

func available(site: Dictionary) -> int:
	return int(site.capacity - spent.get(site.id, 0) - reserved().get(site.id, 0))

func gather(id: String) -> String:
	var site := Atlas.site_by_id(id)
	if site.is_empty() or available(site) <= 0:
		return "This deposit has no unreserved material."
	if carried() >= CAPACITY:
		return "Material pack full."
	spent[id] = int(spent.get(id, 0)) + 1
	bag[site.good] += 1
	return "Gathered 1 %s." % site.good

func trade(town: int, good: String, buying: bool, wallet: Dictionary) -> String:
	if town < 0 or town >= markets.size() or good not in Atlas.GOODS:
		return "Unknown trade."
	var market: Dictionary = markets[town]
	var buy_price := price(town, good)
	var cost := buy_price if buying else maxi(1, buy_price - 2)
	if buying:
		if carried() >= CAPACITY or market.stock[good] <= 0 or wallet.coins < cost:
			return "Purchase requires stock, pack space and coins."
		market.stock[good] -= 1
		bag[good] += 1
		wallet.coins -= cost
		market.coins += cost
	else:
		if bag[good] <= 0 or market.coins < cost:
			return "Sale requires material and a market buyer."
		market.stock[good] += 1
		bag[good] -= 1
		wallet.coins += cost
		market.coins -= cost
	wallet.reputation += 1
	return "%s %s for %d coins." % ["Bought" if buying else "Sold", good, cost]

func craft(town: int, product: String) -> String:
	if town < 0 or town >= markets.size() or product not in RECIPES:
		return "Unknown recipe."
	var recipe: Dictionary = RECIPES[product]
	if Atlas.REGION_BIOMES[town] not in recipe.towns:
		return "This town lacks the required workshop."
	if bag[recipe.input] < recipe.units:
		return "Requires %d %s." % [recipe.units, recipe.input]
	bag[recipe.input] -= recipe.units
	bag[product] += recipe.output
	return "Produced %d %s." % [recipe.output, product]

func improve_road(town: int, wallet: Dictionary) -> String:
	if town < 0 or town >= markets.size() or town in roads:
		return "This town cannot commission another approach road."
	if bag.boards < 2 or bag.stone < 4 or wallet.coins < 6:
		return "Requires 2 boards, 4 stone and 6 coins."
	bag.boards -= 2
	bag.stone -= 4
	wallet.coins -= 6
	markets[town].coins += 6
	roads.append(town)
	return "Approach improved. Local working trips now take less time."

func acquire_plot(town: int, wallet: Dictionary) -> String:
	if town < 0 or town >= markets.size() or estates.has(str(town)):
		return "You already hold this town's plot or the deed is unavailable."
	if wallet.coins < 12:
		return "A plot deed costs 12 coins."
	wallet.coins -= 12
	markets[town].coins += 12
	var stock := {}
	for good in Atlas.GOODS:
		stock[good] = 0
	estates[str(town)] = {"built": false, "stock": stock}
	return "Deed acquired. Supply construction materials at the town desk."

func build_depot(town: int) -> String:
	var estate: Dictionary = estates.get(str(town), {})
	if estate.is_empty() or estate.built:
		return "A vacant owned plot is required."
	if bag.boards < 3 or bag.brick < 2 or bag.iron < 1:
		return "Requires 3 boards, 2 bricks and 1 iron."
	bag.boards -= 3
	bag.brick -= 2
	bag.iron -= 1
	estate.built = true
	return "Depot built. You can now store goods in this town."

func store(town: int, good: String, depositing: bool) -> String:
	var estate: Dictionary = estates.get(str(town), {})
	if estate.is_empty() or not estate.built or good not in Atlas.GOODS:
		return "A completed local depot is required."
	var stock: Dictionary = estate.stock
	var origin: Dictionary = bag if depositing else stock
	var target: Dictionary = stock if depositing else bag
	var limit := DEPOT_CAPACITY if depositing else CAPACITY
	var total: int = target.values().reduce(func(sum, units): return sum + int(units), 0)
	if origin[good] <= 0 or total >= limit:
		return "No material to move or the destination is full."
	origin[good] -= 1
	target[good] += 1
	return "%s 1 %s." % ["Stored" if depositing else "Withdrew", good]

func hire(town: int, worker: int, good: String, minute: int, wallet: Dictionary) -> String:
	if town < 0 or town >= markets.size() or worker < 0 or worker >= WORKERS.size() or good not in Atlas.RAW:
		return "Unknown contract."
	var id := "%d:%d" % [town, worker]
	if contracts.has(id):
		return "Collect this worker's previous delivery first."
	var wage := 5 if worker == 0 else 8
	if wallet.coins < wage:
		return "Insufficient coins for this worker."
	var site := Atlas.contract_site(town, good, spent, reserved())
	if site.is_empty():
		return "No nearby deposit has three unreserved units."
	var distance := Atlas.center(town).distance_to(site.point)
	var minutes := maxi(5, ceili(distance * (0.13 if worker == 0 else 0.09)))
	if town in roads:
		minutes = maxi(4, ceili(minutes * 0.65))
	wallet.coins -= wage
	contracts[id] = {"site": site.id, "amount": 3, "start": minute, "due": minute + minutes, "wage": wage, "complete": false}
	return "%s will return in %d world minutes." % [WORKERS[worker], minutes]

func advance(minute: int) -> void:
	for id in contracts:
		var order: Dictionary = contracts[id]
		if order.complete or minute < order.due:
			continue
		var town := int(id.get_slice(":", 0))
		var worker := int(id.get_slice(":", 1))
		spent[order.site] = int(spent.get(order.site, 0)) + int(order.amount)
		markets[town].wages[worker] += int(order.wage)
		order.complete = true

	for i in range(freight.size() - 1, -1, -1):
		var parcel: Dictionary = freight[i]
		if minute >= parcel.due:
			markets[int(parcel.to)].stock[parcel.good] += int(parcel.amount)
			markets[int(parcel.from)].coins += int(parcel.payment)
			freight.remove_at(i)
	if minute % 60 == 0:
		run_workshops()
	if minute % 30 == 0:
		for town in markets.size():
			if town % Atlas.COLUMNS < Atlas.COLUMNS - 1:
				dispatch(town, town + 1, minute)
			if town + Atlas.COLUMNS < markets.size():
				dispatch(town, town + Atlas.COLUMNS, minute)

func run_workshops() -> void:
	for town in markets.size():
		var stock: Dictionary = markets[town].stock
		for good in RECIPES:
			var recipe: Dictionary = RECIPES[good]
			if Atlas.REGION_BIOMES[town] in recipe.towns and stock[recipe.input] >= 7 and stock[good] < 9:
				stock[recipe.input] -= recipe.units
				stock[good] += recipe.output

func dispatch(first: int, second: int, minute: int) -> void:
	for parcel in freight:
		if (parcel.from == first and parcel.to == second) or (parcel.from == second and parcel.to == first):
			return
	var good := ""
	var origin := first
	var destination := second
	var largest := 3
	for candidate in Atlas.GOODS:
		var difference := int(markets[first].stock[candidate] - markets[second].stock[candidate])
		if absi(difference) > largest:
			largest = absi(difference)
			origin = first if difference > 0 else second
			destination = second if difference > 0 else first
			good = candidate
	if good.is_empty():
		return
	var source: Dictionary = markets[origin]
	var target: Dictionary = markets[destination]
	var payment := 2 * price(origin, good)
	if source.stock[good] < 5 or target.coins < payment:
		return
	source.stock[good] -= 2
	target.coins -= payment
	var duration := 27 if origin in roads or destination in roads else 42
	freight.append({"from": origin, "to": destination, "good": good, "amount": 2,
		"payment": payment, "start": minute, "due": minute + duration})

func collect(town: int, worker: int) -> String:
	var id := "%d:%d" % [town, worker]
	if not contracts.has(id) or not contracts[id].complete:
		return "This worker has no finished delivery."
	var order: Dictionary = contracts[id]
	if carried() + order.amount > CAPACITY:
		return "Make room in your material pack first."
	var site := Atlas.site_by_id(order.site)
	bag[site.good] += int(order.amount)
	contracts.erase(id)
	return "Collected %d %s." % [order.amount, site.good]

func snapshot() -> Dictionary:
	return {"bag": bag, "spent": spent, "contracts": contracts, "visited": visited, "markets": markets,
		"roads": roads, "freight": freight, "estates": estates, "x": position.x, "z": position.y}.duplicate(true)

func restore(data: Dictionary) -> void:
	if data.is_empty():
		return
	var state := data.duplicate(true)
	bag = state.bag
	spent = state.spent
	contracts = state.contracts
	markets = state.markets
	freight = state.freight
	estates = state.estates
	visited.assign(state.visited.map(func(town): return int(town)))
	roads.assign(state.roads.map(func(town): return int(town)))
	position = Vector2(state.x, state.z)
