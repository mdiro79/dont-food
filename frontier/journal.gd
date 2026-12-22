extends CanvasLayer

const Atlas = preload("res://frontier/atlas.gd")
const Logistics = preload("res://frontier/logistics.gd")

var world
var hud := Label.new()
var prompt := Button.new()
var notice := Label.new()
var map_panel := PanelContainer.new()
var map_area := Control.new()
var town_panel := PanelContainer.new()
var heading := Label.new()
var pack := Label.new()
var quotes: Array[Label] = []
var recipes := {}
var worker_pick := OptionButton.new()
var resource_pick := OptionButton.new()
var board_label := Label.new()
var depot_label := Label.new()
var depot_pick := OptionButton.new()
var deed_button: Button
var build_button: Button
var storage_controls := HBoxContainer.new()
var town := -1
var displayed_minute := -1
var notice_time := 0.0

func setup() -> void:
	layer = 7
	var bar := VBoxContainer.new()
	bar.position = Vector2(18, 14)
	add_child(bar)
	bar.add_child(hud)
	var controls := HBoxContainer.new()
	bar.add_child(controls)
	button(controls, "M / Map", toggle_map)
	button(controls, "F5 / Save", save)
	button(controls, "F9 / Load", load_save)
	controls.add_child(prompt)
	prompt.focus_mode = Control.FOCUS_NONE
	prompt.pressed.connect(interact)
	bar.add_child(notice)
	make_map()
	make_town_panel()
	update_context()

func button(parent: Control, title: String, action: Callable) -> Button:
	var control := Button.new()
	control.text = title
	control.focus_mode = Control.FOCUS_NONE
	control.pressed.connect(action)
	parent.add_child(control)
	return control

func panel_content(panel: PanelContainer) -> VBoxContainer:
	add_child(panel)
	panel.position = Vector2(18, 104)
	var margin := MarginContainer.new()
	for side in ["top", "bottom", "left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	panel.add_child(margin)
	var content := VBoxContainer.new()
	margin.add_child(content)
	panel.hide()
	return content

func make_map() -> void:
	var content := panel_content(map_panel)
	var title := Label.new()
	title.text = "Expedition map"
	content.add_child(title)
	map_area.custom_minimum_size = Vector2(535, 393)
	content.add_child(map_area)
	map_area.draw.connect(draw_map)
	var legend := Label.new()
	legend.text = "Gold: visited town  ·  White: road sign  ·  Blue: Larten  ·  Amber: freight"
	content.add_child(legend)
	button(content, "Close map", toggle_map)

func make_town_panel() -> void:
	var content := panel_content(town_panel)
	content.add_child(heading)
	content.add_child(pack)
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(490, 0)
	content.add_child(tabs)

	var market := VBoxContainer.new()
	market.name = "Market"
	tabs.add_child(market)
	for good in Atlas.GOODS:
		var row := HBoxContainer.new()
		market.add_child(row)
		var quote := Label.new()
		quote.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(quote)
		quotes.append(quote)
		button(row, "Buy", trade.bind(good, true))
		button(row, "Sell", trade.bind(good, false))

	var workshop := VBoxContainer.new()
	workshop.name = "Workshop"
	tabs.add_child(workshop)
	for product in Logistics.RECIPES:
		var recipe: Dictionary = Logistics.RECIPES[product]
		recipes[product] = button(workshop, "%d %s → %s" % [recipe.units, recipe.input, product], craft.bind(product))
	button(workshop, "Pave approach · 2 boards + 4 stone + 6 coins", improve)

	var labor := VBoxContainer.new()
	labor.name = "Labor board"
	tabs.add_child(labor)
	labor.add_child(board_label)
	var picks := HBoxContainer.new()
	labor.add_child(picks)
	picks.add_child(worker_pick)
	picks.add_child(resource_pick)
	for worker in Logistics.WORKERS.size():
		worker_pick.add_item("%s · %d coins" % [Logistics.WORKERS[worker], 5 if worker == 0 else 8])
	for good in Atlas.RAW:
		resource_pick.add_item(good.capitalize())
	button(labor, "Hire for three units", hire)
	button(labor, "Collect selected worker's delivery", collect)
	var property := VBoxContainer.new()
	property.name = "Property"
	tabs.add_child(property)
	property.add_child(depot_label)
	deed_button = button(property, "Buy plot deed · 12 coins", acquire_plot)
	build_button = button(property, "Build depot · 3 boards + 2 bricks + 1 iron", build_depot)
	property.add_child(storage_controls)
	storage_controls.add_child(depot_pick)
	for good in Atlas.GOODS:
		depot_pick.add_item(good.capitalize())
	button(storage_controls, "Deposit", move_stock.bind(true))
	button(storage_controls, "Withdraw", move_stock.bind(false))
	button(content, "Close town desk", close_town)

func _process(delta: float) -> void:
	if notice_time > 0.0:
		notice_time = maxf(0.0, notice_time - delta)
		if notice_time == 0.0:
			notice.text = ""
	if map_panel.visible:
		map_area.queue_redraw()

func _input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("interact"):
		interact()
	elif event is InputEventKey and event.keycode == KEY_M:
		toggle_map()
	elif event is InputEventKey and event.keycode == KEY_F5:
		save()
	elif event is InputEventKey and event.keycode == KEY_F9:
		load_save()
	elif event is InputEventKey and event.keycode == KEY_ESCAPE:
		map_panel.hide()
		close_town()
	else:
		return
	get_viewport().set_input_as_handled()

func update_context() -> void:
	var where: Vector2 = world.point()
	var data = world.logistics
	var minute: int = world.clock.minute
	var changed := minute != displayed_minute
	if changed:
		displayed_minute = minute
		var town_id := Atlas.nearest_town(where)
		var gap := where.distance_to(Atlas.center(town_id))
		var place: String = Atlas.TOWN_NAMES[town_id] if town_id in data.visited or gap < 140.0 else "Uncharted road"
		hud.text = "%s  ·  %s  ·  %s / %s  ·  %d coins" % [
			world.clock.display(), place, Atlas.biome(where).capitalize(), world.simulation.weather(), world.simulation.player.coins]
		if town >= 0:
			refresh_town()
	if town >= 0 and town != world.local_town:
		close_town()
	prompt.visible = world.at_gate or world.local_town >= 0 or not world.local_site.is_empty()
	if world.at_gate:
		prompt.text = "E / Lower District"
	elif world.local_town >= 0:
		prompt.text = "E / Town desk"
	elif not world.local_site.is_empty():
		prompt.text = "E / Gather %s (%d)" % [world.local_site.good, data.available(world.local_site)]

func interact() -> void:
	if map_panel.visible:
		map_panel.hide()
		return
	if town >= 0:
		close_town()
	elif world.at_gate:
		world.return_to_district()
	elif world.local_town >= 0:
		town = world.local_town
		town_panel.show()
		refresh_town()
	elif not world.local_site.is_empty():
		feedback(world.logistics.gather(world.local_site.id))

func close_town() -> void:
	town = -1
	town_panel.hide()

func refresh_town() -> void:
	if town < 0:
		return
	var logistics = world.logistics
	var market: Dictionary = logistics.markets[town]
	heading.text = "%s  ·  Town purse %d coins" % [Atlas.TOWN_NAMES[town], market.coins]
	var items := PackedStringArray()
	for good in Atlas.GOODS:
		if logistics.bag[good] > 0:
			items.append("%d %s" % [logistics.bag[good], good])
	pack.text = "Pack %d / %d · %s" % [logistics.carried(), Logistics.CAPACITY, ", ".join(items)]
	pack.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in Atlas.GOODS.size():
		var good: String = Atlas.GOODS[i]
		var cost: int = logistics.price(town, good)
		quotes[i].text = "%s   ·   Stock %d   ·   Buy %d / Sell %d" % [good.capitalize(), market.stock[good], cost, maxi(1, cost - 2)]
	for product in recipes:
		recipes[product].visible = Atlas.REGION_BIOMES[town] in Logistics.RECIPES[product].towns
	var jobs := PackedStringArray()
	for worker in Logistics.WORKERS.size():
		var order: Dictionary = logistics.contracts.get("%d:%d" % [town, worker], {})
		var status := "Available"
		if not order.is_empty():
			var site := Atlas.site_by_id(order.site)
			status = "%s ready to collect" % site.good if order.complete else "Gathering %s · %d min" % [
				site.good, order.due - world.clock.minute]
		jobs.append("%s · %s" % [Logistics.WORKERS[worker], status])
	board_label.text = "\n".join(jobs)
	var estate: Dictionary = logistics.estates.get(str(town), {})
	var has_depot: bool = estate.get("built", false)
	deed_button.visible = estate.is_empty()
	build_button.visible = not estate.is_empty() and not has_depot
	storage_controls.visible = has_depot
	if has_depot:
		var goods := PackedStringArray()
		for good in Atlas.GOODS:
			if estate.stock[good] > 0:
				goods.append("%d %s" % [estate.stock[good], good])
		depot_label.text = "Depot stock · " + (", ".join(goods) if not goods.is_empty() else "Empty")
		depot_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		depot_label.text = "Town plot available" if estate.is_empty() else "Deed held by Larten"

func trade(good: String, buying: bool) -> void:
	if town >= 0 and town == world.local_town:
		feedback(world.logistics.trade(town, good, buying, world.simulation.player))
		refresh_town()

func craft(product: String) -> void:
	if town >= 0 and town == world.local_town:
		feedback(world.logistics.craft(town, product))
		refresh_town()

func improve() -> void:
	if town >= 0 and town == world.local_town:
		feedback(world.logistics.improve_road(town, world.simulation.player))
		refresh_town()

func hire() -> void:
	if town >= 0 and town == world.local_town:
		feedback(world.logistics.hire(town, worker_pick.selected, Atlas.RAW[resource_pick.selected],
			world.clock.minute, world.simulation.player))
		refresh_town()

func collect() -> void:
	if town >= 0 and town == world.local_town:
		feedback(world.logistics.collect(town, worker_pick.selected))
		refresh_town()

func acquire_plot() -> void:
	if town >= 0 and town == world.local_town:
		feedback(world.logistics.acquire_plot(town, world.simulation.player))
		refresh_town()

func build_depot() -> void:
	if town >= 0 and town == world.local_town:
		feedback(world.logistics.build_depot(town))
		world.terrain.update_depots(world.logistics)
		refresh_town()

func move_stock(depositing: bool) -> void:
	if town >= 0 and town == world.local_town:
		feedback(world.logistics.store(town, Atlas.GOODS[depot_pick.selected], depositing))
		refresh_town()

func feedback(message: String) -> void:
	notice.text = message
	notice_time = 5.0
	displayed_minute = -1

func save() -> void:
	feedback("Expedition saved." if world.save_progress() else "Expedition save failed.")

func load_save() -> void:
	close_town()
	map_panel.hide()
	world.load_progress()

func toggle_map() -> void:
	close_town()
	map_panel.visible = not map_panel.visible
	map_area.queue_redraw()

func map_point(point: Vector2) -> Vector2:
	var span := Vector2(Atlas.MAX_X - Atlas.MIN_EDGE, Atlas.MAX_Z - Atlas.MIN_EDGE)
	return (point - Vector2.ONE * Atlas.MIN_EDGE) / span * (map_area.size - Vector2(30, 30)) + Vector2(15, 15)

func draw_map() -> void:
	var size := map_area.size
	map_area.draw_rect(Rect2(Vector2.ZERO, size), Color("222c30"))
	var data = world.logistics
	var here: Vector2 = world.point()
	for i in Atlas.TOWN_NAMES.size():
		var origin := Atlas.center(i)
		var known: bool = i in data.visited
		if not known and origin.distance_to(here) > 540:
			continue
		var at := map_point(origin)
		if i % Atlas.COLUMNS < Atlas.COLUMNS - 1 and (known or i + 1 in data.visited):
			map_area.draw_line(at, map_point(Atlas.center(i + 1)), Color("656b60"), 2.0)
		if i + Atlas.COLUMNS < Atlas.TOWN_NAMES.size() and (known or i + Atlas.COLUMNS in data.visited):
			map_area.draw_line(at, map_point(Atlas.center(i + Atlas.COLUMNS)), Color("656b60"), 2.0)
		map_area.draw_circle(at, 5.0, Color("f5cd7c") if known else Color("c2d4d7"))
		var name: String = Atlas.TOWN_NAMES[i] if known else "?  %dm" % int(origin.distance_to(here))
		map_area.draw_string(ThemeDB.fallback_font, at + Vector2(-30, -10), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("e6dfc9"))
	for parcel in data.freight:
		if int(parcel.from) not in data.visited and int(parcel.to) not in data.visited:
			continue
		var progress := clampf(float(world.clock.minute - parcel.start) / (parcel.due - parcel.start), 0.0, 1.0)
		var en_route := Atlas.center(int(parcel.from)).lerp(Atlas.center(int(parcel.to)), progress)
		map_area.draw_circle(map_point(en_route), 3.5, Color("f5a657"))
	map_area.draw_circle(map_point(here), 5.5, Color("68c6ff"))
