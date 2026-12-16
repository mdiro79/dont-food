extends Control
var count := 0
var complete := false
var distance := 0.0
var target := Vector2.ZERO
var behind := false
var intent
const GOLD = Color("ffcf78")
const INK = Color("20192fea")
const PAPER = Color("fff0d6")

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func label(pos,text,color=PAPER,font_size=18):
	draw_string(ThemeDB.fallback_font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

var session
var bag_text := ""
var note := ""
var until := 0

func message(text):
	note = text
	until = Time.get_ticks_msec()+2000

func refresh_bag():
	var items = session.pack.items
	bag_text = "1   Water  × %d       2   Berries  × %d       Wood  × %d" % [items.water,items.berries,items.wood]

func _input(event):
	if event is InputEventScreenTouch and event.pressed and session:
		if event.position.y>size.y-78 and event.position.x<470:
			var i = int(event.position.x/94)
			session.command(["water","berries","rest","save","load"][i])
			get_viewport().set_input_as_handled()

func _draw():
	if not intent:
		return
	var touch = DisplayServer.is_touchscreen_available() or intent.stick>=0
	var clock = session.clock
	var needs = session.needs
	var safe = session.camp.covers>0
	draw_rect(Rect2(24,22,294,134),INK)
	draw_rect(Rect2(24,22,4,134),GOLD)
	label(Vector2(44,52),clock.display()+"     %d XP"%session.life.xp,GOLD,17)
	var values = [session.life.hp,needs.water,needs.food,needs.energy]
	for i in 4:
		var y = 73+i*20
		label(Vector2(44,y+4),["Health","Water","Food","Stamina"][i],PAPER,14)
		draw_rect(Rect2(119,y-6,173,7),Color("50445c"))
		draw_rect(Rect2(119,y-6,values[i]*1.73,7),Color(["ec7473","74c6ed","ffc073","72c8ac"][i]))
	draw_rect(Rect2(size.x-294,22,270,81),INK)
	label(Vector2(size.x-275,51),"EMBER CROSSING    %d / 3"%count,GOLD,16)
	var status = "Sheltered   ·   T to rest" if safe else ("Sunlight   ·   Find cover" if clock.sunny() else ("Dawn at 06:00" if clock.minute%1440<360 else "Nightfall"))
	label(Vector2(size.x-275,82),status,Color("ff9775") if clock.sunny() and not safe else PAPER,16)
	var verb = "Use"
	if not session.spot.is_empty():
		verb = "Take"
		if Time.get_ticks_msec()>=until:
			label(Vector2(size.x*0.5-70,65),"E   Take "+session.spot,GOLD)
	elif complete:
		verb = "Replay"
		label(Vector2(size.x/2-125,124),"PASSAGE OPEN   ·   E   Replay",GOLD,17)
	elif behind:
		label(Vector2(size.x*0.5-55,70),"Turn around",GOLD)
	else:
		var p = target.clamp(Vector2(80,175),size-Vector2(80,135))
		draw_rect(Rect2(p-Vector2(61,27),Vector2(122,38)),INK)
		label(p+Vector2(-45 if distance<2.4 else -22,0),("Ignite" if touch else "E   Ignite") if distance<2.4 else "%d m"%ceili(distance),GOLD)
	if Time.get_ticks_msec()<until:
		draw_rect(Rect2(size.x/2-150,22,300,46),INK)
		label(Vector2(size.x/2-132,52),note,GOLD,16)
	draw_rect(Rect2(24,size.y-122,450,43),INK)
	label(Vector2(40,size.y-94),bag_text,PAPER,16)
	if touch:
		for i in 5:
			draw_rect(Rect2(i*94,size.y-76,92,76),INK)
			label(Vector2(11+i*94,size.y-32),["Drink","Eat","Rest","Save","Load"][i],PAPER,17)
		for i in 2:
			var center = size-Vector2(90+130*i,90)
			draw_circle(center,54,INK)
			label(center+Vector2(-27,6),verb if i==0 else "Jump")
		if intent.stick >= 0:
			draw_circle(intent.origin,84,Color(0,0,0,0.28))
			draw_circle(intent.origin+intent.touch_move*84,26,GOLD)
	else:
		draw_rect(Rect2(24,size.y-74,860,48),INK)
		label(Vector2(40,size.y-44),"WASD  Move     Shift  Run     Space  Jump     E  Use     T  Rest     F5  Save     F9  Load     R  Return",PAPER,16)
