extends Control
signal edited
signal message(text)
const PAPER=preload("res://architecture/paper.png")
const INK=Color("322821")
const RED=Color("a53025")
const BLUE=Color("155771")
var model
var tool="Wall"
var level=0
var width=.28
var zoom=30.
var grid=.25
var ortho=false
var pan=Vector2.ZERO
var start=null
var hover=Vector2.ZERO
var history=[]
var future=[]
var selected=-1
var risky={}
var print_only=false
var dims=true

func _ready():
	clip_contents=true
	mouse_filter=Control.MOUSE_FILTER_STOP
	resized.connect(queue_redraw)

func screen(v):
	return size*.5+pan+v*zoom

func label(pos,text,color=INK,px=14):
	var font=ThemeDB.fallback_font
	var w=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	draw_string(font,pos-Vector2(w*.5,0),text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func snap(p):
	if tool not in ["Move","Erase","Select","Offset","Split","Trim"]:
		for e in model.lines:
			if e.level==level:
				for v in [e.a,e.b,(e.a+e.b)*.5]:
					if screen(v).distance_to(p)<8:return v
	var v=((p-screen(Vector2.ZERO))/zoom).snapped(Vector2.ONE*grid)
	if ortho and start!=null and tool not in ["Deck","Roof","Room"]:
		if abs(v.x-start.x)>abs(v.y-start.y): v.y=start.y
		else:v.x=start.x
	return v

func _draw():
	if not model:return
	draw_texture_rect(PAPER,Rect2(Vector2.ZERO,size),false)
	for i in range(-9,10):
		var shade=Color(.23,.18,.1,.36 if i%5==0 else .13)
		draw_line(screen(Vector2(i,-9)),screen(Vector2(i,9)),shade)
		draw_line(screen(Vector2(-9,i)),screen(Vector2(9,i)),shade)
		if i%2==0 and not print_only:
			label(screen(Vector2(i,-9))+Vector2(0,-6),str(i),INK,11)
			label(screen(Vector2(-9,i))-Vector2(13,-4),str(i),INK,11)
	draw_rect(Rect2(screen(Vector2(-9,-9)),Vector2.ONE*18*zoom),Color("986747"),false,1.5)
	for pass_id in 3:
		for i in model.lines.size():
			var e=model.lines[i]
			if e.level>level:continue
			if (0 if e.level<level else (1 if e.kind in ["Deck","Roof"] else 2))!=pass_id:continue
			var color=Color(.31,.28,.21,.18) if pass_id==0 else (RED if risky.has(i) else (BLUE if selected==i or e.kind=="Measure" else INK))
			var a=screen(e.a)
			var b=screen(e.b)
			var d=(b-a).normalized()
			var normal=d.orthogonal()
			var w=maxf(e.width*zoom,2.0)
			var mid=(a+b)*.5
			match e.kind:
				"Deck","Roof":
					var rect=Rect2(a,b-a).abs()
					draw_rect(rect,Color(color,.09))
					draw_rect(rect,color,false,1.5)
					if pass_id>0:label(mid+Vector2(0,21),e.kind+" %.2f m²"%(rect.get_area()/zoom/zoom),color)
				"Door","Window":
					var h=(.6 if e.kind=="Door" else .8)*zoom
					var p=mid-d*h
					var q=mid+d*h
					draw_line(a,p,color,w)
					draw_line(q,b,color,w)
					if e.kind=="Door":
						draw_line(p,p+normal*h*2,color,2)
						draw_arc(p,2*h,d.angle(),d.angle()-PI/2,24,color,1.5,true)
					else:
						for k in [-.33,0,.33]:draw_line(p+normal*w*k,q+normal*w*k,color,1.2)
				"Stair":
					for step in 19:
						var edge=a.lerp(b,step/18.)
						draw_line(edge-normal*zoom*.57,edge+normal*zoom*.57,color)
					draw_line(a,b,color,1.5)
					for side in [-1,1]:draw_line(b,b-d*10+normal*side*6,color,2)
				"Post":draw_rect(Rect2(a-Vector2.ONE*w*.5,Vector2.ONE*w),color)
				"Beam":draw_dashed_line(a,b,color,w*.5,10)
				"Measure":draw_line(a,b,color,1.5)
				_:draw_line(a,b,color,w)
			if i==selected:
				draw_circle(a,5,BLUE)
				draw_circle(b,5,BLUE)
			if pass_id==2 and e.kind!="Post" and (dims or e.kind=="Measure"):
				var off=normal*(12+w*.5)
				draw_line(a+off,b+off,color)
				for v in [a,b]:draw_line(v+off-normal*4,v+off+normal*4,color)
				var at=mid+off+Vector2(0,4)
				draw_rect(Rect2(at-Vector2(29,13),Vector2(58,17)),Color("faeac7"))
				label(at,"%.2f m"%e.a.distance_to(e.b),color,12)
	if print_only:return
	var xy=screen(hover)
	if start!=null:
		if tool in ["Room","Deck","Roof"]: draw_rect(Rect2(screen(start),xy-screen(start)).abs(),BLUE,false,2)
		else:draw_dashed_line(screen(start),xy,BLUE,2,7)
		label(xy-Vector2(0,12),"%.3f m   %.1f°"%[hover.distance_to(start),rad_to_deg((hover-start).angle())],BLUE)
	draw_line(xy-Vector2(10,0),xy+Vector2(10,0),RED)
	draw_line(xy-Vector2(0,10),xy+Vector2(0,10),RED)
	label(Vector2(size.x/2,size.y-19),"X %.2f   Y %.2f    /    GRID %.2f m    /    %s"%[hover.x,hover.y,grid,tool],INK,13)

func record():
	history.append(model.lines.duplicate(true))
	if history.size()>60:history.pop_front()
	future.clear()

func notify_edit():
	start=null
	selected=-1
	edited.emit()
	queue_redraw()

func undo(redo=false):
	if model.committed:return
	var src=future if redo else history
	if src.is_empty():return
	var dst=history if redo else future
	dst.append(model.lines.duplicate(true))
	model.lines=src.pop_back()
	notify_edit()

func nearest(v):
	var best=12./zoom
	var index=-1
	for i in model.lines.size():
		var e=model.lines[i]
		if e.level!=level:continue
		var point=e.a if e.a==e.b else Geometry2D.get_closest_point_to_segment(v,e.a,e.b)
		if e.kind in ["Deck","Roof"]:
			var rect=Rect2(e.a,e.b-e.a).abs()
			if rect.has_point(v):point=v+Vector2(best*.95,0)
		var dist=point.distance_to(v)
		if dist<best:
			index=i
			best=dist
	return index

func add(a,b):
	if model.committed or model.lines.size()>=120:return
	if max(abs(a.x),abs(b.x),abs(a.y),abs(b.y))>9:
		message.emit("Drawing limits: -9 to 9 metres")
		return
	if tool!="Post" and a.distance_to(b)<.05:return
	if tool=="Room" and (abs(a.x-b.x)<.25 or abs(a.y-b.y)<.25):return
	record()
	if tool=="Room":
		var corners=[a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]
		for i in 4:model.lines.append(model.item("Wall",corners[i],corners[(i+1)%4],level,width))
	else:
		model.lines.append(model.item(tool,a,a if tool=="Post" else b,level,width))
	notify_edit()

func click(v):
	if tool=="Trim" and not model.committed:
		trim(v)
		return
	if model.committed:
		message.emit("Approved site · use New for a new plan")
		return
	if tool in ["Select","Move","Offset","Erase","Split"] and start==null:
		selected=nearest(v)
		queue_redraw()
		if selected<0:return
		var e=model.lines[selected]
		if tool=="Select":
			message.emit("%s #%d    %.2f m    %.0f mm"%[e.kind,selected+1,e.a.distance_to(e.b),e.width*1000])
			return
		if tool=="Erase":
			record()
			model.lines.remove_at(selected)
			notify_edit()
		elif tool=="Split":
			if e.kind not in ["Wall","Beam"]:return
			var cut=Geometry2D.get_closest_point_to_segment(v,e.a,e.b)
			if min(cut.distance_to(e.a),cut.distance_to(e.b))<.25:return
			record()
			model.lines.append(model.item(e.kind,cut,e.b,level,e.width))
			e.b=cut
			notify_edit()
		else:start=v
	elif tool=="Post":add(v,v)
	elif start==null:start=v
	elif tool in ["Move","Offset"]:
		var e=model.lines[selected]
		var d=v-start
		record()
		if tool=="Offset":
			var normal=(e.b-e.a).normalized().orthogonal()
			d=normal*d.dot(normal)
			e=e.duplicate()
			model.lines.append(e)
		e.a+=d
		e.b+=d
		notify_edit()
	else:add(start,v)
	queue_redraw()

func command(text):
	if model.committed:return
	var args=text.strip_edges().to_lower().replace(","," ").split(" ",false)
	if args.size()==0:return
	var cmd=args[0]
	if cmd=="undo" or cmd=="redo":
		undo(cmd=="redo")
		return
	for i in range(1,args.size()):
		if not args[i].is_valid_float() or not is_finite(args[i].to_float()) or abs(args[i].to_float())>3600:
			message.emit("Invalid coordinate")
			return
	if args.size()==2 and cmd=="rotate" and selected>=0:
		var obj=model.lines[selected]
		if obj.kind in ["Deck","Roof","Post"]:
			message.emit("Rotate a linear member")
			return
		var point=obj.a+(obj.b-obj.a).rotated(deg_to_rad(args[1].to_float()))
		if max(abs(point.x),abs(point.y))>9:return
		record()
		obj.b=point
		notify_edit()
		return
	if args.size()==2 and cmd=="width":
		width=clampf(args[1].to_float(),.10,.75)
		if selected>=0:
			record()
			model.lines[selected].width=width
			notify_edit()
		message.emit("Thickness %.3f m"%width)
		return
	if args.size()==3 and cmd=="polar" and start!=null and tool in model.KINDS:
		add(start,start+Vector2.from_angle(deg_to_rad(args[2].to_float()))*args[1].to_float())
		return
	if args.size()==3 and cmd=="post":
		tool="Post"
		var pos=Vector2(args[1].to_float(),args[2].to_float())
		add(pos,pos)
		return
	if args.size()==5 and cmd in ["line","wall","room","beam","stair","post","deck","roof","door","window","measure"]:
		tool="Wall" if cmd=="line" else cmd.capitalize()
		add(Vector2(args[1].to_float(),args[2].to_float()),Vector2(args[3].to_float(),args[4].to_float()))
		return
	message.emit("LINE x y x y  ·  WIDTH 0.3  ·  POLAR length angle")

func _gui_input(ev):
	if print_only:return
	if ev is InputEventMouseMotion:
		if ev.button_mask&MOUSE_BUTTON_MASK_MIDDLE:pan+=ev.relative
		hover=snap(ev.position)
		queue_redraw()
	if ev is InputEventMouseButton and ev.pressed:
		if ev.button_index==MOUSE_BUTTON_RIGHT:
			start=null
			selected=-1
		elif ev.button_index==MOUSE_BUTTON_LEFT:click(snap(ev.position))
		elif ev.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var old=zoom
			zoom=clampf(zoom*(1.15 if ev.button_index==MOUSE_BUTTON_WHEEL_UP else 1/1.15),9,230)
			pan+=(ev.position-screen(Vector2.ZERO))*(1-zoom/old)
		queue_redraw()

# ASCII DXF centre-lines in metres. Drawing Y points down, DXF Y points north.
func export_dxf(path="user://Ravenhurst.dxf"):
	var file=FileAccess.open(path,FileAccess.WRITE)
	if not file:return false
	file.store_string("0\nSECTION\n2\nHEADER\n9\n$INSUNITS\n70\n6\n0\nENDSEC\n0\nSECTION\n2\nENTITIES\n")
	for e in model.lines:
		var vertices=[e.a,e.b]
		if e.kind in ["Deck","Roof"]:
			vertices=[e.a,Vector2(e.b.x,e.a.y),e.b,Vector2(e.a.x,e.b.y),e.a]
		if e.kind=="Post":
			var d=Vector2.ONE*e.width*.5
			vertices=[e.a-d,e.a+Vector2(d.x,-d.y),e.a+d,e.a+Vector2(-d.x,d.y),e.a-d]
		for i in vertices.size()-1:
			var a=vertices[i]
			var b=vertices[i+1]
			var z=e.level*model.HEIGHT
			file.store_string("0\nLINE\n8\nL%d_%s\n10\n%.6f\n20\n%.6f\n30\n%.6f\n11\n%.6f\n21\n%.6f\n31\n%.6f\n"%[e.level+1,e.kind,a.x,-a.y,z,b.x,-b.y,z])
	file.store_string("0\nENDSEC\n0\nEOF\n")
	file.flush()
	return file.get_error()==OK

func trim(v):
	var index=nearest(v)
	if index<0:return
	var e=model.lines[index]
	if e.kind not in ["Wall","Beam","Measure"]:return
	var intersections=[]
	for q in model.lines:
		if q==e or q.level!=level or q.kind in ["Measure","Deck","Roof","Post"]:continue
		var point=Geometry2D.segment_intersects_segment(e.a,e.b,q.a,q.b)
		if point!=null and min(point.distance_to(e.a),point.distance_to(e.b))>.001:
			intersections.append(point)
	if intersections.is_empty():return
	intersections.sort_custom(func(a,b):return a.distance_to(v)<b.distance_to(v))
	var cut=intersections[0]
	record()
	if (v-cut).dot(e.b-e.a)<0:e.a=cut
	else:e.b=cut
	notify_edit()
