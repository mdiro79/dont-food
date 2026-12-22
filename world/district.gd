extends "res://world/borough.gd"

const SAVE="user://district-v1.save"
var study=preload("res://learning/progression.gd").new()
var journal=preload("res://learning/journal.tscn").instantiate()
var clock=preload("res://world/world_clock.gd").new()
var hud=CanvasLayer.new()
var info=Label.new()
var status=Label.new()
var weather="Clear"
var stock={"Kiln":1,"Joiner":1}
var output={"Kiln":2,"Joiner":2}
var aid={}
var hoist=false
var coins=15
var goods=0
var message=""
var ttl=0.
var drill=""
var drill_time=0.
var exam=""
var station=""
var conversation
var target=""
var spots=[]
var focus=0
var selected="Site desk"
var waypoints=[]
var preview_route=false
var next_mine=0
var destination_index=0
var phase=0.
var loaded=false
var footprints=[]
var last_step=Vector3.ZERO
var warmth=100.
var last_zone=Vector2i(99,99)
@onready var player=$"../Player"

func _ready():
	terrain()
	atmosphere()
	waypoints=sites.keys()
	for i in 30:
		var c=preload("res://world/citizen.gd").new()
		c.setup(i,self)
		residents.append(c)
	clock.minute=530
	load_city()
	clock.tick.connect(tick)
	add_child(hud)
	hud.layer=7
	for l in [journal,info,status]:
		hud.add_child(l)
		var bg=StyleBoxFlat.new()
		bg.bg_color=Color("151923eb")
		bg.set_content_margin_all(10)
		bg.set_border_width_all(1)
		bg.border_color=Color("997848")
		l.add_theme_stylebox_override("normal",bg)
		l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	journal.hide()
	info.position=Vector2(18,640)
	status.position=Vector2(744,16)
	call_deferred("setup_city")

func setup_city():
	spots=[$"../Workshop"]
	for i in range(1,PLOTS.size()):
		var w=preload("res://architecture/workshop.gd").new()
		w.LOT=PLOTS[i]
		w.PATH="user://ravenhurst-lot-%d.save"%i
		get_parent().add_child(w)
		spots.append(w)
	for n in get_parent().get_children():
		if n is WorldEnvironment:env=n.environment
	sun=DirectionalLight3D.new()
	add_child(sun)
	sun.light_cull_mask=1|8
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=47
	sun.shadow_bias=.046
	sun.shadow_normal_bias=.85
	sun.light_color=Color("ffdbad")
	rain=CPUParticles3D.new()
	add_child(rain)
	rain.amount=450
	rain.lifetime=1.2
	rain.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents=Vector3(9,.3,9)
	rain.direction=Vector3(0,-1,0)
	rain.spread=6
	rain.mesh=BoxMesh.new()
	rain.mesh.material=material("adc5de")
	for i in 24:
		var mark=shape(self,Vector3.ZERO,Vector3(.14,.01,.31),"646267")
		mark.hide()
		footprints.append(mark)
	climate()
	loaded=true

func climate():
	var day=int(clock.minute/1440)
	var season=int(day/3)%4
	weather=["Clear","Rain","Fog","Clear","Storm","Rain"][(int(clock.minute/240)+day)%6]
	if season==3 and weather in ["Rain","Storm"]:weather="Snow"
	if env:
		env.fog_density=.028 if weather=="Fog" else (.014 if weather=="Storm" else .006)
	var snowy=weather=="Snow"
	var wet_ground=weather in ["Storm","Rain"]
	material("ac9a84").roughness=.18 if wet_ground else .86
	material("63734d").set_shader_parameter("season_tint",Color("d9e2ed" if snowy else ["63734d","78914b","ac7546","829196"][season]))
	rain.emitting=wet_ground or snowy
	rain.mesh.size=Vector3.ONE*.065 if snowy else Vector3(.014,.24,.014)
	rain.gravity=Vector3(1,-4 if snowy else -17,0)
	rain.lifetime=2.4 if snowy else 1.2
	if not snowy:
		for mark in footprints:mark.hide()
	for c in residents:c.next_choice=0

func tick():
	var now=clock.minute
	if now%240==0:climate()
	for c in residents:c.tick(self,now)
	if now%12==0:
		for a in residents:
			if a.memory.is_empty() or a.last_gossip+45>now:continue
			for b in residents:
				if a!=b and a.pos.distance_to(b.pos)<3 and not b.memory.has(a.memory[0]):
					b.remember(a.memory[0])
					a.last_gossip=now
					break
	var sheltered=station in NAMES or station=="Cabin"
	warmth=clampf(warmth+(1 if sheltered else (-.28 if weather in ["Snow","Storm"] else .1)),0,100)
	player.can_run=warmth>5
	if now%60==0:save_city()
	if now%20==0:
		for c in residents:
			if c.role=="Porter" and (stock.Kiln<2 or stock.Joiner<2):
				c.remember("Shortage: "+("brick" if stock.Kiln<stock.Joiner else "timber"))

func tell(text):
	message=text
	ttl=4.

func nearest():
	station=""
	var best=3.0
	for k in sites:
		var d=sites[k].distance_to(player.position)
		if d<best:
			best=d
			station=k
	target=""
	var dist=3.
	for c in residents:
		var d=c.pos.distance_to(player.position)
		if d<dist:
			dist=d
			target=c.title
	if conversation and conversation.pos.distance_to(player.position)>5:conversation=null

func use():
	if station in study.BOOKS:
		var topic=study.BOOKS[station]
		if not study.known.has(topic):
			var result=study.read(station)
			if result.begins_with("Learned"):result+="   /   "+study.LESSONS[topic]
			tell(result)
		elif not study.solved.has(topic):
			exam=topic
			ttl=0
		elif study.drills.get(topic,0)<3:
			drill=topic
			drill_time=2.
			ttl=0
		else:tell("Training complete here. Visit another station.  [J]")
	else:
		match station:
			"Market":
				if goods>0:
					coins+=goods*3
					goods=0
					tell("Sold supplies")
				elif coins>=3:
					coins-=3
					goods+=1
					tell("Bought supplies")
				else:tell("Not enough coins")
			"Warehouse":
				if stock.Joiner>0 and stock.Kiln>0:
					stock.Joiner-=1
					stock.Kiln-=1
					goods+=1
					tell("Collected supplies from the porters")
				else:tell("Waiting for timber and bricks")
			"Tavern","Chapel":warmth=100;tell("Warmed up")
			"Home","Cabin":
				for i in 240:
					clock.advance(.25)
					for person in residents:person.advance(.25,player.position)
				warmth=100
				tell("Rested four hours")
			"Stable":
				selected="Mill"
				destination_index=waypoints.find(selected)
				preview_route=true
				tell("North gate -> bridge -> mill (east) / cabin (west) -> mine")
			"Castle":
				gate_closed=not gate_closed
				gate.position.y=0 if gate_closed else 5
				grid.fill_solid_region(Rect2i(-2,-150,5,1),gate_closed)
				for c in residents:
					if c.destination in ["North gate","Mill"] or c.role in ["Guard","Groom"]:
						if c.pos.z> -149 or c.role=="Groom":
							c.destination=""
							c.route.clear()
						c.remember("Gate closed" if gate_closed else "Gate reopened")
						c.next_choice=0
				tell("North gate closed" if gate_closed else "North gate opened")
			"Town Hall":
				focus=(focus+1)%PLOTS.size()
				tell("Surveying plot %d"%[focus+1])
			"Mine":
				if clock.minute<next_mine:tell("Ore replenishes in %d minutes"%(next_mine-clock.minute))
				elif study.known.has("Metallurgy"):
					goods+=1
					next_mine=clock.minute+20
					tell("Collected ore")
				else:tell("Study Metallurgy at Forge")
	save_city()

func talk(c,action):
	if action==1:
		if c.last_help==int(clock.minute/1440):tell("Already helped today");return
		if goods<1:tell("Bring supplies from Market or Warehouse");return
		goods-=1
		c.last_help=int(clock.minute/1440)
		c.trust+=1
		c.hunger=0
		c.remember("Help received from player at "+c.work)
		tell(c.title+"   /   Trust +1")
	elif action==2:
		if c.trust<1:tell("Earn trust with a supply gift first");return
		if c.appointment!="":tell("Already assigned");return
		c.appointment="Joiner" if stock.Joiner<stock.Kiln else "Kiln"
		c.next_choice=0
		tell(c.title+" will assist at "+c.appointment)
	else:
		var news=c.memory[0] if not c.memory.is_empty() else "I work at "+c.work
		tell(c.title+"   /   "+news+"   /   Low stock: "+("Joiner" if stock.Joiner<stock.Kiln else "Kiln"))
	save_city()

func _unhandled_key_input(e):
	if not e.pressed or e.echo or not loaded:return
	for w in spots:
		if w.mode!="closed" or w.confirm.visible:return
	var key=e.physical_keycode if e.physical_keycode else e.keycode
	if key==KEY_J:
		journal.visible=not journal.visible
		exam=""
		conversation=null
	elif key==KEY_ESCAPE:
		journal.hide()
		exam=""
		conversation=null
	elif journal.visible and key in [KEY_LEFT,KEY_RIGHT]:
		destination_index=posmod(destination_index+(1 if key==KEY_RIGHT else -1),waypoints.size())
		selected=waypoints[destination_index]
		preview_route=true
	elif journal.visible:return
	elif key==KEY_F and target!="":
		conversation=residents[preload("res://world/citizen.gd").NAMES.find(target)]
		ttl=0
	elif conversation and key in [KEY_1,KEY_2,KEY_3]:
		talk(conversation,key-KEY_1+1)
		conversation=null
	elif exam!="" and key in [KEY_1,KEY_2]:
		tell("Capacity +1   /   E to practice" if study.answer(exam,key-KEY_1+1) else "Try again   [E]")
		exam=""
		save_city()
	elif key==KEY_E and station!="" and drill=="":use()
	elif key==KEY_H and station=="Mill":
		var reasons=study.missing("Hoist")
		if reasons.is_empty():
			hoist=true
			for w in spots:
				if w.site:w.site.speed=1.6
			tell("Hoist installed   /   work speed +60%")
			save_city()
		else:tell(" · ".join(reasons))
	else:return
	get_viewport().set_input_as_handled()

func pages():
	var lines=["RAVENHURST    /    Field journal                                    J   close","",
		"Capacity   %d / 6             Practice   %d XP"%[study.capacity,study.xp],""]
	for place in study.BOOKS:
		var topic=study.BOOKS[place]
		var need=[]
		for dep in study.Def.TOPICS[topic]:
			if not study.known.has(dep):need.append(dep)
		var progress="Read" if not study.known.has(topic) else ("Solve" if not study.solved.has(topic) else "Practice %d/3"%study.drills.get(topic,0))
		if need.size():progress="Needs "+", ".join(need)
		var d=sites[place]-player.position
		lines.append("%s   /   %s   ·   %s    %dm %s"%[topic,place,progress,d.length(),bearing(d)])
	lines.append("")
	for plan in study.PLANS:
		var need=study.missing(plan)
		lines.append(plan+"   /   "+("Ready" if need.is_empty() else " · ".join(need)))
	lines.append_array(["","E   Read, solve, then practice    /    H   Install hoist at Mill","F   Speak    /    B   Build at plot    /    P   Edit plan","North plaza: shops, library and hall. Beyond the bridge: mill.","Lots: east of lane, west and east along both cross streets."])
	var way=sites[selected]-player.position
	lines.append("Left / Right    Track   %s    %dm %s"%[selected,way.length(),bearing(way)])
	journal.text="\n".join(lines)

func bearing(d):
	return ["N","NE","E","SE","S","SW","W","NW"][posmod(roundi(atan2(d.x,-d.z)/(PI/4)),8)]

func _process(dt):
	if not loaded:return
	clock.advance(dt)
	phase+=dt
	var pos=player.position
	nearest()
	if exam!="" and study.BOOKS.get(station)!=exam:exam=""
	if drill!="":
		if study.BOOKS.get(station)!=drill:
			drill=""
			tell("Stay near the workbench")
		else:
			drill_time-=dt
			if drill_time<=0:
				if study.practice(drill):tell("Practice +10 XP")
				drill=""
				save_city()
	for c in residents:
		if c==conversation:
			c.avatar.rotation.y=atan2(pos.x-c.pos.x,pos.z-c.pos.z)
		else:c.advance(dt,pos)
	var zone=Vector2i(floori(pos.x/100),floori(pos.z/100))
	if zone!=last_zone:
		last_zone=zone
		stream(pos)
	rotor.rotation.z+=dt*(1.4 if weather=="Storm" else .43)
	for i in wildlife.size():
		wildlife[i].position=Vector3(-11+sin(phase*.28+i)*4,0,-203-i*4+cos(phase*.28+i)*4)
		wildlife[i].rotation.y=phase*.28+i-PI/2
	var angle=(clock.minute%1440)/1440.*TAU
	var light=clampf(-cos(angle)*1.6,0,1)
	sky_motion(pos,phase,angle,light,weather,station in NAMES)
	sun.rotation=Vector3(-.09-light*.91,angle-.68,0)
	sun.light_energy=light*1.24
	if env:
		env.ambient_light_energy=.39+light*.39
		env.sky.sky_material.set_shader_parameter("daylight",light)
		env.sky.sky_material.set_shader_parameter("sun_axis",sun.global_basis.z)
		env.sky.sky_material.set_shader_parameter("storm",1. if weather=="Storm" else (.6 if weather in ["Rain","Fog","Snow"] else 0.))
	for l in lamps:l.material_override=material("ffbf67" if light<.4 else "948777")
	rain.position=pos+Vector3.UP*6
	rain.visible=not station in NAMES
	if weather=="Snow" and pos.distance_to(last_step)>.5 and player.is_on_floor():
		last_step=pos
		var m=footprints.pop_front()
		m.show()
		m.position=pos+Vector3.UP*.012
		m.rotation.y=player.get_node("Body").rotation.y
		footprints.append(m)
	if warmth<12 and ttl<=0:tell("Cold   /   Rest indoors to recover warmth")
	ttl-=dt
	if journal.visible:pages()
	var d=PLOTS[focus]-pos
	var direction=-player.get_node("Rig").basis.z
	status.text="%s   %s   %s   %s   /   %d coins   %d goods   [J]"%[clock.display(),["Spring","Summer","Autumn","Winter"][int(clock.minute/4320)%4],weather,bearing(direction),coins,goods]
	var prompt="Plot %d   %dm %s     /     North gate to market    ·    J   Journal"%[focus+1,d.length(),bearing(d)]
	if preview_route:
		var way=sites[selected]-pos
		if way.length()<3:preview_route=false
		else:prompt="Tracking   %s    %dm %s     /     J   Change destination"%[selected,way.length(),bearing(way)]
	if station!="":
		prompt="E   "+station
		if station=="Warehouse":prompt+="   /   Brick %d   Timber %d"%[stock.Kiln,stock.Joiner]
		if station=="Town Hall":prompt+="   /   Next plot"
		if station=="Castle":prompt+="   /   Toggle north gate"
		if station=="Market":prompt+="   /   Sell supplies" if goods else "   /   Buy supplies (3 coins)"
		if station in study.BOOKS:
			var topic=study.BOOKS[station]
			prompt+="   /   "+topic+"   ·   "+("Read" if not study.known.has(topic) else ("Solve" if not study.solved.has(topic) else "Practice"))
		if station=="Mill":prompt+="   /   H   Install hoist"
	if target!="":prompt+="   ·   F   Talk to "+target
	if exam!="":
		var q=study.EXAMS[exam]
		prompt=q[0]+"     1   "+q[1]+"     2   "+q[2]
	if conversation:
		var c=conversation
		prompt="%s   %s   ·   %s   ·   Trust %d    /    1  Gift    2  Assign    3  News"%[c.title,c.role,c.purpose,c.trust]
	if drill!="":prompt="Practising "+drill+"   %.1fs"%drill_time
	info.text=message if ttl>0 else prompt

func save_city():
	var people=[]
	for c in residents:people.append(c.snapshot())
	var f=FileAccess.open(SAVE+".tmp",FileAccess.WRITE)
	if not f:return
	f.store_var({"version":1,"study":study.snapshot(),"minute":clock.minute,"stock":stock,"output":output,"people":people,"coins":coins,"goods":goods,"aid":aid,"next_mine":next_mine,"hoist":hoist,"gate":gate_closed,"warmth":warmth})
	f.flush()
	var ok=f.get_error()==OK
	f.close()
	if ok:DirAccess.rename_absolute(SAVE+".tmp",SAVE)

func load_city():
	if not FileAccess.file_exists(SAVE):return
	var f=FileAccess.open(SAVE,FileAccess.READ)
	if not f:return
	var data=f.get_var(false)
	if not data is Dictionary or data.get("version")!=1 or not study.restore(data.get("study")):return
	for k in ["minute","coins","goods"]:
		if not data.get(k) is int or data[k]<0:return
	for k in ["stock","output"]:
		if not data.get(k) is Dictionary:return
		for place in stock:
			if not data[k].get(place) is int or data[k][place]<0:return
	if data.get("next_mine") is int:next_mine=data.next_mine
	if data.get("aid") is Dictionary:
		for place in output:
			if data.aid.get(place) is int:aid[place]=data.aid[place]
	clock.minute=data.minute
	coins=data.coins
	goods=data.goods
	stock=data.stock
	output=data.output
	gate_closed=data.get("gate")==true
	gate.position.y=0 if gate_closed else 5
	grid.fill_solid_region(Rect2i(-2,-150,5,1),gate_closed)
	hoist=data.get("hoist")==true and study.missing("Hoist").is_empty()
	if data.get("warmth") is float:warmth=clampf(data.warmth,0,100)
	if data.get("people") is Array and data.people.size()==residents.size():
		for i in residents.size():residents[i].restore(data.people[i],self)

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and loaded:save_city()
