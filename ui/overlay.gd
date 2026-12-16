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

func _draw():
	if not intent:
		return
	draw_rect(Rect2(28,26,305,82),INK)
	draw_rect(Rect2(28,26,4,82),GOLD)
	label(Vector2(50,56),"EMBER CROSSING",GOLD,16)
	label(Vector2(50,87),"Light the beacons     %d / 3"%count)
	if complete:
		draw_rect(Rect2(size.x/2-160,122,320,58),INK)
		label(Vector2(size.x/2-124,159),"PASSAGE OPEN   ·   E   Replay",GOLD,17)
	elif behind:
		label(Vector2(size.x*0.5-55,70),"Turn around",GOLD)
	else:
		var p = target.clamp(Vector2(80,48),size-Vector2(80,80))
		draw_rect(Rect2(p-Vector2(61,27),Vector2(122,38)),INK)
		label(p+Vector2(-45 if distance<2.4 else -22,0),("Ignite" if DisplayServer.is_touchscreen_available() else "E   Ignite") if distance<2.4 else "%d m"%ceili(distance),GOLD)
	if DisplayServer.is_touchscreen_available() or intent.stick >= 0:
		draw_circle(size-Vector2(90,90),56,INK)
		label(size-Vector2(120,84),"Replay" if complete else "Ignite")
		if intent.stick >= 0:
			draw_circle(intent.origin,84,Color(0,0,0,0.28))
			draw_circle(intent.origin+intent.touch_move*84,26,GOLD)
	else:
		draw_rect(Rect2(28,size.y-72,727,46),INK)
		label(Vector2(45,size.y-42),"WASD   Move     Shift   Run     RMB   Look     Wheel   Zoom     E   Ignite     R   Return",PAPER,16)
