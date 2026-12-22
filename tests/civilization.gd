extends SceneTree

const Settlement = preload("res://civilization/settlement.gd")
const Save = preload("res://civilization/district_save.gd")

func expect(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
		quit(1)
	return condition

func money(sim) -> int:
	var total: int = sim.player.coins
	for market in sim.markets:
		total += int(market.coins)
	for resident in sim.residents:
		total += int(resident.coins)
	for parcel in sim.cargo:
		total += int(parcel.payment)
	return total

func envelope(sim) -> Dictionary:
	return {"version": 1, "region": "ravenhurst", "actor": "larten",
		"minute": sim.hour * 60, "settlement": sim.snapshot()}

func exercise_economy() -> bool:
	var sim := Settlement.new()
	var starting_coins := money(sim)
	var old_price := sim.price(0, "grain")
	sim.trade(0, "grain", true)
	if not expect(sim.price(0, "grain") == old_price + 1 and sim.player.stock.grain == 1, "Scarcity should raise the price after a real transfer"):
		return false
	var before := sim.snapshot()
	sim.trade(0, "flour", false)
	if not expect(sim.snapshot() == before, "Rejected sales must leave all balances unchanged"):
		return false
	sim.step()
	sim.harvest()
	var worked := sim.snapshot()
	sim.harvest()
	if not expect(sim.snapshot() == worked and sim.player.skill == 1, "A shift can pay and grant skill only once per hour"):
		return false
	for i in 2:
		sim.step()
	if not expect(sim.cargo.size() > 0, "Trade should dispatch goods in response to uneven stock"):
		return false
	var second := Settlement.new()
	second.restore(JSON.parse_string(JSON.stringify(sim.snapshot())))
	for i in 169:
		sim.step()
		second.step()
	return expect(money(sim) == starting_coins, "Pay, purchases, rent and freight must conserve coins") 		and expect(JSON.stringify(sim.snapshot()) == JSON.stringify(second.snapshot()), "Reloaded world diverged") 		and expect(sim.residents[2].skill > 0 and sim.residents[3].skill > 0, "Milling and baking must execute autonomously") 		and expect(sim.season() == "Summer", "Seasons must advance with the simulation") \
		and exercise_long_run(sim, starting_coins)

func exercise_long_run(sim, starting_coins: int) -> bool:
	var start := Time.get_ticks_usec()
	var wet_yield := 0
	var dry_yield := 0
	for i in 10000:
		sim.step()
		if sim.season() == "Summer" and sim.weather() == "Rain":
			wet_yield = sim.crop_yield()
		if sim.weather() == "Dry":
			dry_yield = sim.crop_yield()
	print("10,000 simulation hours: %.1f ms" % ((Time.get_ticks_usec() - start) / 1000.0))
	return expect(wet_yield > dry_yield and dry_yield > 0, "Weather should alter harvest yields") \
		and expect(money(sim) == starting_coins, "Long-running economy lost currency") \
		and expect(Save.new().valid(envelope(sim)), "Long-running state cannot be saved")

func exercise_save() -> bool:
	var path := "user://district-test-%d.json" % Time.get_ticks_usec()
	var save := Save.new(path)
	var sim := Settlement.new()
	var first := envelope(sim)
	var initial := save.save(first)
	for i in 3:
		sim.step()
	var next := envelope(sim)
	var newer := save.save(next)
	var current := save.restore()
	var corrupt := FileAccess.open(path, FileAccess.WRITE)
	corrupt.store_string("{")
	corrupt.close()
	var backup := save.restore()
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(save.path + suffix)
	return expect(initial and newer and current == JSON.parse_string(JSON.stringify(next)) and backup == JSON.parse_string(JSON.stringify(first)), "Round trip or backup recovery failed")

func _initialize() -> void:
	if not exercise_economy() or not exercise_save():
		return
	change_scene_to_file("res://world/lane.tscn")
	await scene_changed
	var district = current_scene.get_node("Civilization")
	var player = current_scene.get_node("Player")
	var workshop = current_scene.get_node("Workshop")
	district.saves = Save.new("user://district-ui-fixture.json")
	player.position = district.POSITIONS[0]
	await physics_frame
	await physics_frame
	var key := InputEventKey.new()
	key.physical_keycode = KEY_E
	key.keycode = KEY_E
	key.pressed = true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	await process_frame
	if not expect(district.current == 0 and district.panel.visible, "E near the market must open the real market panel"):
		return
	district.rows[0].get_parent().get_child(1).pressed.emit()
	if not expect(district.simulation.player.stock.grain == 1, "Buy button must execute the stock and cash transfer"):
		return
	# The brick-lane workshop now opens only within its construction lot.
	player.global_position = workshop.LOT + Vector3.UP * 0.1
	workshop.hold()
	if not expect(workshop.mode == "paper" and not district.market_controls_available(),
		"Opening the workshop must disable market controls"):
		return
	await physics_frame
	await physics_frame
	if not expect(not district.panel.visible, "Existing workshop must take priority over the market"):
		return
	workshop.close()
	print("Civilization: price response, trade, shifts, caravans, skill, season, conserved balances, durable save, recovery and lane UI")
	quit()
