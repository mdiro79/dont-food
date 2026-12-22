extends SceneTree

const Atlas = preload("res://frontier/atlas.gd")
const Logistics = preload("res://frontier/logistics.gd")
const Settlement = preload("res://civilization/settlement.gd")
const Save = preload("res://civilization/district_save.gd")

var disposable_slot := ""

func check(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
		quit(1)
	return condition

func coins(data, wallet: Dictionary) -> int:
	var total := int(wallet.coins)
	for market in data.markets:
		total += int(market.coins) + int(market.wages[0]) + int(market.wages[1])
	for parcel in data.freight:
		total += int(parcel.payment)
	for order in data.contracts.values():
		if not order.complete:
			total += int(order.wage)
	return total

func envelope(data, settlement, minute: int) -> Dictionary:
	return {"version": 1, "region": "ravenhurst", "actor": "larten", "minute": minute,
		"settlement": settlement.snapshot(), "frontier": data.snapshot()}

func exercise_systems() -> bool:
	var data := Logistics.new()
	var settlement := Settlement.new()
	var wallet := settlement.player
	var initial_coins := coins(data, wallet)
	var deposit := Atlas.contract_site(0, "wood", {}, {})
	if not check(not deposit.is_empty() and Atlas.TOWN_NAMES.size() == 12 and Atlas.BIOMES.size() == 6, "Missing planned regions or resources"):
		return false
	data.gather(deposit.id)
	data.hire(0, 0, "wood", 300, wallet)
	var before := data.snapshot()
	var before_coins: int = wallet.coins
	data.hire(0, 0, "wood", 300, wallet)
	if not check(data.snapshot() == before and wallet.coins == before_coins, "One worker must not be double-booked or paid twice"):
		return false
	if not check(data.contracts.has("0:0"), "Hiring failed"):
		return false
	var order: Dictionary = data.contracts["0:0"]
	var site := Atlas.site_by_id(order.site)
	var previous := data.available(site)
	data.collect(0, 0)
	data.advance(order.due - 1)
	if not check(not order.complete and data.bag.wood == 1, "Delivery was collected before arrival"):
		return false
	var path := "user://frontier-fixture-%d.json" % Time.get_ticks_usec()
	var save := Save.new(path)
	var active := envelope(data, settlement, 300)
	# Exercise the old district format as well as a slot containing a pending contract.
	var old := active.duplicate(true)
	old.erase("frontier")
	var persisted := save.save(old) and save.save(active)
	var loaded := save.restore()
	if not check(persisted and not loaded.is_empty(), "Save slot rejected a compatible old or active world"):
		return false
	var replay := Logistics.new()
	replay.restore(loaded.frontier)
	replay.advance(order.due)
	replay.collect(0, 0)
	data.advance(order.due)
	data.advance(order.due)
	if not check(data.available(site) == previous and data.markets[0].wages[0] == 5, "Completion did not consume the reserved resource and pay one wage"):
		return false
	data.collect(0, 0)
	if not check(JSON.parse_string(JSON.stringify(data.snapshot())) == JSON.parse_string(JSON.stringify(replay.snapshot())) and data.bag.wood == 4, "Reload followed a different outcome"):
		return false
	data.craft(0, "boards")
	var crafted_ok: bool = data.bag.wood == 2 and data.bag.boards == 1
	data.trade(0, "boards", false, wallet)
	var before_freight := int(data.markets[0].stock.wood + data.markets[1].stock.wood)
	data.markets[0].stock.wood += 6
	data.dispatch(0, 1, 320)
	var departed: bool = data.freight.size() == 1 and data.markets[0].stock.wood + data.markets[1].stock.wood == before_freight + 4
	data.advance(362)
	var arrived: bool = data.freight.is_empty() and data.markets[0].stock.wood + data.markets[1].stock.wood == before_freight + 6
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{")
	file.close()
	var backup := save.restore()
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(save.path + suffix)
	return check(crafted_ok and departed and arrived and coins(data, wallet) == initial_coins,
		"Crafting, freight accounting or coin conservation failed") 		and check(not backup.is_empty() and not backup.has("frontier"), "Backup did not restore the old district format")

func _finalize() -> void:
	if not disposable_slot.is_empty():
		for suffix in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(disposable_slot + suffix)

func _initialize() -> void:
	var real_slot := Save.new().path
	for suffix in ["", ".bak", ".tmp"]:
		if not check(not FileAccess.file_exists(real_slot + suffix), "Use a fresh disposable XDG_DATA_HOME for the scene transition test"):
			return
	disposable_slot = real_slot
	if not exercise_systems():
		return
	change_scene_to_file("res://world/lane.tscn")
	await scene_changed
	var district = current_scene.get_node("Civilization")
	var path := "user://frontier-transition-%d.json" % Time.get_ticks_usec()
	# The scene uses the standard slot. Keep this integration run in disposable XDG_DATA_HOME.
	district.saves = Save.new()
	district.simulation.player.coins = 23
	district.enter_world()
	await scene_changed
	var world = current_scene
	if not check(world.name == "Frontier" and world.simulation.player.coins == 23, "Leaving the original district did not preserve the character's wallet"):
		return
	var initial: Vector2 = world.point()
	for i in 12:
		await physics_frame
	if not check(world.player.is_on_floor() and world.logistics.visited.has(0), "Spawn failed to make physical contact with the streamed ground"):
		return
	world.journal.toggle_map()
	await process_frame
	if not check(world.journal.map_panel.visible, "Map did not open"):
		return
	world.journal.toggle_map()
	world.place_player(Vector2(257, 60))
	world.player.get_node("Rig").rotation.y = 0.0
	for i in 12:
		await physics_frame
	Input.action_press("right")
	Input.action_press("sprint")
	for i in 1680:
		await physics_frame
	Input.action_release("right")
	Input.action_release("sprint")
	if not check(world.point().x > 365.0 and world.player.is_on_floor() and world.terrain.loaded.size() <= 9,
		"Walking failed to cross the river bridge and chunk boundary"):
		return
	var second_city := Atlas.center(1)
	world.place_player(second_city + Vector2(4, -2))
	for i in 12:
		await physics_frame
	world.journal.interact()
	if not check(world.journal.town == 1 and world.logistics.visited.has(1), "Remote city lacks a functional market"):
		return
	world.journal.hire()
	if not check(world.logistics.contracts.has("1:0"), "The town labor board did not create a contract"):
		return
	world.logistics.acquire_plot(1, world.simulation.player)
	world.logistics.bag.boards = 3
	world.logistics.bag.brick = 2
	world.logistics.bag.iron = 1
	world.journal.build_depot()
	world.logistics.bag.wood = 1
	world.logistics.store(1, "wood", true)
	var chunk: Node3D = world.terrain.loaded[Atlas.tile_at(second_city)]
	var depot := chunk.get_node_or_null("PlayerDepot")
	if not check(depot != null and not depot.find_children("*", "CollisionShape3D", true, false).is_empty()
		and world.logistics.estates["1"].stock.wood == 1
		and world.logistics.bag.wood == 0, "Property construction did not spend materials and provide physical storage"):
		return
	world.saves = Save.new(path)
	if not check(world.save_progress(), "Full open-world save failed"):
		return
	world.place_player(initial)
	world.load_progress()
	if not check(world.point().distance_to(second_city + Vector2(4, -2)) < 0.1 and world.logistics.contracts.has("1:0")
		and world.logistics.estates["1"].stock.wood == 1, "World reload lost position, property or an active worker"):
		return
	DirAccess.remove_absolute(world.saves.path)
	world.saves = Save.new()
	world.place_player(Atlas.center(0) + Vector2(0, 15))
	await physics_frame
	await physics_frame
	world.return_to_district()
	await scene_changed
	# Let the returned district finish its deferred workshop setup before shutdown.
	await process_frame
	await process_frame
	if not check(current_scene.name == "LowerDistrict" and current_scene.get_node("Civilization").frontier.estates.has("1"),
		"Returning through the gate lost the new world state or the district"):
		return
	print("Frontier: 12 towns, six biomes, bridge traversal, streamed collisions, hiring, freight, property and saved expedition")
	quit()
