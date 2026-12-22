extends CanvasLayer

const Settlement = preload("res://civilization/settlement.gd")
const Save = preload("res://civilization/district_save.gd")
const POSITIONS = [Vector3(-3.85, 0.1, 8), Vector3(-3.85, 0.1, -14)]
const DESKS = ["Ravenhurst market", "Millbank freight desk"]

var simulation := Settlement.new()
var frontier = preload("res://frontier/logistics.gd").new()
var world_button: Button
var clock = preload("res://world/world_clock.gd").new()
var saves = Save.new()
var nearby := -1
var current := -1
var state_label := Label.new()
var prompt := Button.new()
var panel := PanelContainer.new()
var details := Label.new()
var notice := Label.new()
var status := Label.new()
var rows: Array[Label] = []
var shift_button: Button

@onready var player = $"../Player"
@onready var workshop = $"../Workshop"
@onready var borough = $"../District"

func _ready() -> void:
	layer = 7
	clock.tick.connect(on_tick)
	for i in POSITIONS.size():
		var marker := Label3D.new()
		marker.text = DESKS[i]
		marker.position = POSITIONS[i] + Vector3.UP * 1.65
		marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		marker.font_size = 40
		marker.pixel_size = 0.005
		get_parent().add_child.call_deferred(marker)
	# Keep the persistent controls clear of the construction shortcut.
	var bar := HBoxContainer.new()
	add_child(bar)
	bar.position = Vector2(16, 52)
	bar.add_child(state_label)
	bar.add_child(prompt)
	prompt.focus_mode = Control.FOCUS_NONE
	prompt.pressed.connect(toggle_market)
	world_button = button(bar, "G / World gate", enter_world)
	world_button.hide()

	add_child(panel)
	panel.position = Vector2(16, 88)
	var margin := MarginContainer.new()
	for side in ["top", "bottom", "left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	panel.add_child(margin)
	var content := VBoxContainer.new()
	margin.add_child(content)
	content.add_child(details)
	for good in Settlement.GOODS:
		var row := HBoxContainer.new()
		content.add_child(row)
		var label := Label.new()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		rows.append(label)
		button(row, "Buy", trade.bind(good, true))
		button(row, "Sell", trade.bind(good, false))
	shift_button = button(content, "Work a field shift", work_shift)
	content.add_child(notice)
	content.add_child(status)
	var controls := HBoxContainer.new()
	content.add_child(controls)
	button(controls, "Save (F5)", save_progress)
	button(controls, "Load (F9)", load_progress)
	button(controls, "Close", close_market)
	panel.hide()
	if FileAccess.file_exists(saves.path) or FileAccess.file_exists(saves.path + ".bak"):
		load_progress()
	refresh()

func button(parent: Control, title: String, action: Callable) -> Button:
	var control := Button.new()
	control.text = title
	control.focus_mode = Control.FOCUS_NONE
	control.pressed.connect(action)
	parent.add_child(control)
	return control

func _physics_process(delta: float) -> void:
	clock.advance(delta)
	var available := market_controls_available()
	state_label.get_parent().visible = available
	nearby = -1
	if available:
		for i in POSITIONS.size():
			if player.position.distance_to(POSITIONS[i]) <= 2.2:
				nearby = i
				break
	world_button.visible = available and nearby == 0
	prompt.visible = nearby >= 0
	if prompt.visible:
		prompt.text = "E / " + DESKS[nearby]
	if current >= 0 and current != nearby:
		close_market()

func market_controls_available() -> bool:
	if borough.journal.visible or workshop.mode != "closed" or workshop.confirm.visible:
		return false
	for plot in borough.spots:
		if plot.mode != "closed" or plot.confirm.visible:
			return false
	return true

func _input(event: InputEvent) -> void:
	if not market_controls_available() or not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("interact") and nearby >= 0:
		toggle_market()
	elif event is InputEventKey and event.keycode == KEY_ESCAPE and current >= 0:
		close_market()
	elif event is InputEventKey and event.keycode == KEY_G and nearby == 0:
		enter_world()
	elif event is InputEventKey and event.keycode == KEY_F5:
		save_progress()
	elif event is InputEventKey and event.keycode == KEY_F9:
		load_progress()
	else:
		return
	get_viewport().set_input_as_handled()

func on_tick() -> void:
	frontier.advance(clock.minute)
	if clock.minute % 60 == 0:
		simulation.step()
		refresh()
	elif clock.minute % 5 == 0:
		refresh_clock()

func refresh_clock() -> void:
	state_label.text = "%s  ·  %s / %s  ·  %d coins" % [clock.display(), simulation.season(), simulation.weather(), simulation.player.coins]

func toggle_market() -> void:
	if current >= 0:
		close_market()
	elif nearby >= 0:
		current = nearby
		status.text = ""
		panel.show()
		refresh()

func close_market() -> void:
	current = -1
	panel.hide()

func refresh() -> void:
	refresh_clock()
	if current < 0:
		return
	var market: Dictionary = simulation.markets[current]
	var trader: Dictionary = simulation.player
	var lines := PackedStringArray([DESKS[current], "Farming %d  ·  Reputation %d  ·  Market purse %d" %
		[trader.skill, trader.reputation, market.coins]])
	for resident in simulation.residents:
		if resident.region == current:
			lines.append("%s · %s" % [resident.name, resident.action])
	details.text = "\n".join(lines)
	for i in Settlement.GOODS.size():
		var good: String = Settlement.GOODS[i]
		var cost := simulation.price(current, good)
		rows[i].text = "%s  ·  Market %d / Bag %d  ·  %d / %d coins  " % [
			good.capitalize(), market.stock[good], trader.stock[good], cost, maxi(1, cost - 2)]
	shift_button.visible = current == 0
	var last := simulation.history.size() - 1
	notice.text = simulation.history[last] if last >= 0 else "Caravans depart when markets need supplies."

func trade(good: String, buying: bool) -> void:
	if current < 0 or current != nearby:
		return
	status.text = simulation.trade(current, good, buying)
	refresh()

func work_shift() -> void:
	if current != 0 or nearby != 0:
		return
	status.text = simulation.harvest()
	refresh()

func snapshot() -> Dictionary:
	return {"version": Save.VERSION, "region": "ravenhurst", "actor": "larten",
		"minute": clock.minute, "settlement": simulation.snapshot(), "frontier": frontier.snapshot()}

func save_progress() -> void:
	show_feedback("District saved." if saves.save(snapshot()) else "District save failed.")

func load_progress() -> void:
	var data := saves.restore()
	if data.is_empty():
		show_feedback("Unsupported district save." if saves.locked else "No valid district save.")
		return
	clock.minute = int(data.minute)
	clock.remainder = 0.0
	simulation.restore(data.settlement)
	frontier = preload("res://frontier/logistics.gd").new()
	frontier.restore(data.get("frontier", {}))
	refresh()
	show_feedback("District restored.")

func show_feedback(message: String) -> void:
	status.text = message
	if current < 0:
		state_label.text += "  ·  " + message

func enter_world() -> void:
	if not saves.save(snapshot()):
		show_feedback("Could not save before leaving the district.")
		return
	get_tree().change_scene_to_file("res://frontier/frontier.tscn")
