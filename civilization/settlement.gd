extends RefCounted

const GOODS = ["grain", "flour", "bread"]
const PLACES = ["Ravenhurst", "Millbank"]
const BASE_PRICE = {"grain": 5, "flour": 8, "bread": 12}
const HISTORY_LIMIT = 12

var hour := 5
var markets := [
	{"stock": {"grain": 12, "flour": 4, "bread": 6}, "coins": 80},
	{"stock": {"grain": 5, "flour": 8, "bread": 10}, "coins": 80},
]
var residents := [
	{"name": "Mara", "region": 0, "job": "farm", "coins": 8, "hunger": 0, "skill": 0, "action": "Ready"},
	{"name": "Ivo", "region": 0, "job": "bake", "coins": 8, "hunger": 0, "skill": 0, "action": "Ready"},
	{"name": "Tess", "region": 1, "job": "mill", "coins": 8, "hunger": 0, "skill": 0, "action": "Ready"},
	{"name": "Oren", "region": 1, "job": "bake", "coins": 8, "hunger": 0, "skill": 0, "action": "Ready"},
]
var player := {"coins": 18, "stock": {"grain": 0, "flour": 0, "bread": 0},
	"skill": 0, "reputation": 0, "last_shift": -1}
var cargo: Array = []
var history: Array = []

func season() -> String:
	return ["Spring", "Summer", "Autumn", "Winter"][int(hour / 168) % 4]

func weather() -> String:
	# A stable forecast lets restored settlements continue the same crop cycle.
	var day := int(hour / 24)
	if day % 5 == 3:
		return "Rain"
	if season() == "Summer" and day % 3 == 2:
		return "Dry"
	return "Clear"

func crop_yield() -> int:
	if season() == "Winter" or weather() == "Dry":
		return 1
	return 4 if weather() == "Rain" else 3

func price(region: int, good: String) -> int:
	return maxi(2, BASE_PRICE[good] + clampi(12 - int(markets[region].stock[good]), -6, 10))

func record(message: String) -> void:
	history.append("Day %d · %02d:00  %s" % [1 + int(hour / 24), hour % 24, message])
	if history.size() > HISTORY_LIMIT:
		history.pop_front()

func trade(region: int, good: String, buying: bool) -> String:
	if region < 0 or region >= markets.size() or good not in GOODS:
		return "Unknown trade."
	var market: Dictionary = markets[region]
	var seller: Dictionary = market if buying else player
	var buyer: Dictionary = player if buying else market
	var cost := price(region, good) if buying else maxi(1, price(region, good) - 2)
	if seller.stock[good] < 1:
		return "No %s available." % good
	if buyer.coins < cost:
		return "Insufficient coins."
	if buying and player.stock.values().reduce(func(total, units): return total + units, 0) >= 24:
		return "Trade satchel full."
	seller.stock[good] -= 1
	buyer.stock[good] += 1
	buyer.coins -= cost
	seller.coins += cost
	player.reputation += 1
	return "%s %s for %d coins." % ["Bought" if buying else "Sold", good, cost]

func harvest() -> String:
	if hour == player.last_shift:
		return "You already worked this hour."
	if hour % 24 < 6 or hour % 24 >= 20:
		return "Field shifts run from 06:00 to 20:00."
	var market: Dictionary = markets[0]
	if market.coins < 3 or market.stock.grain >= 24:
		return "The market is out of wages or storage."
	var yield_units := mini(24 - int(market.stock.grain), maxi(1, crop_yield() - 1 + mini(2, int(player.skill / 5))))
	market.stock.grain += yield_units
	market.coins -= 3
	player.coins += 3
	player.skill += 1
	player.reputation += 2
	player.last_shift = hour
	record("Larten harvested %d grain." % yield_units)
	return "Harvested %d grain and earned 3 coins." % yield_units

func step() -> void:
	hour += 1
	deliver_cargo()
	if hour % 24 == 6:
		collect_rent()
	for resident in residents:
		decide(resident)
	if hour % 4 == 0:
		dispatch("grain", 0, 1)
		dispatch("flour", 1, 0)
		if markets[0].stock.bread < markets[1].stock.bread:
			dispatch("bread", 1, 0)

func collect_rent() -> void:
	for resident in residents:
		# Preserve a food reserve and return part of previous wages to the market.
		var rent := mini(12, maxi(0, int(resident.coins) - 12))
		resident.coins -= rent
		markets[resident.region].coins += rent

func decide(resident: Dictionary) -> void:
	var market: Dictionary = markets[resident.region]
	resident.hunger = mini(12, resident.hunger + 1)
	if resident.hunger >= 4 and market.stock.bread > 0:
		var cost := maxi(1, int(price(resident.region, "bread") / 3))
		if resident.coins >= cost:
			resident.coins -= cost
			market.coins += cost
			market.stock.bread -= 1
			resident.hunger = 0
			resident.action = "Ate bread"
			return
	var daylight := hour % 24 >= 6 and hour % 24 < 20
	if not daylight and resident.hunger < 8:
		resident.action = "Resting"
		return
	var input: String
	var output: String
	var units := 2
	match resident.job:
		"farm":
			output = "grain"
			units = crop_yield()
		"mill":
			input = "grain"
			output = "flour"
		"bake":
			input = "flour"
			output = "bread"
	if market.coins < 2 or market.stock[output] + units > 24 or (input != "" and market.stock[input] < 2):
		resident.action = "Waiting for supplies or wages"
		return
	if input != "":
		market.stock[input] -= 2
	market.stock[output] += units
	market.coins -= 2
	resident.coins += 2
	resident.skill += 1
	resident.action = "Produced %d %s" % [units, output]

func dispatch(good: String, origin: int, destination: int) -> void:
	var source: Dictionary = markets[origin]
	var target: Dictionary = markets[destination]
	var amount := mini(4, int(source.stock[good]) - 5)
	if amount <= 0 or source.stock[good] - target.stock[good] < 3:
		return
	var payment := amount * price(origin, good)
	if target.coins < payment:
		return
	source.stock[good] -= amount
	target.coins -= payment
	cargo.append({"good": good, "origin": origin, "destination": destination,
		"amount": amount, "payment": payment, "eta": hour + 2})
	record("%s sent %d %s to %s." % [PLACES[origin], amount, good, PLACES[destination]])

func deliver_cargo() -> void:
	for i in range(cargo.size() - 1, -1, -1):
		var parcel: Dictionary = cargo[i]
		if parcel.eta > hour:
			continue
		markets[parcel.destination].stock[parcel.good] += parcel.amount
		markets[parcel.origin].coins += parcel.payment
		record("%s received %d %s." % [PLACES[parcel.destination], parcel.amount, parcel.good])
		cargo.remove_at(i)

func snapshot() -> Dictionary:
	return {"hour": hour, "markets": markets, "residents": residents, "player": player,
		"cargo": cargo, "history": history}.duplicate(true)

func restore(data: Dictionary) -> void:
	var state := data.duplicate(true)
	hour = int(state.hour)
	markets = state.markets
	residents = state.residents
	player = state.player
	cargo = state.cargo
	history = state.history
	# Normalize persisted JSON numbers before the next simulation step.
	for account in markets + [player]:
		account.coins = int(account.coins)
		for good in GOODS:
			account.stock[good] = int(account.stock[good])
	for key in ["skill", "reputation", "last_shift"]:
		player[key] = int(player[key])
	for resident in residents:
		for key in ["region", "coins", "hunger", "skill"]:
			resident[key] = int(resident[key])
	for parcel in cargo:
		for key in ["origin", "destination", "amount", "payment", "eta"]:
			parcel[key] = int(parcel[key])
