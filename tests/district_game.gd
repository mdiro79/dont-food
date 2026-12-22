extends SceneTree
const Progress=preload("res://learning/progression.gd")
func _initialize():
	if not OS.get_user_data_dir().begins_with("/tmp/"):
		quit(2)
		return
	var p=Progress.new()
	assert(not p.Def.valid({"a":["b"],"b":["a"]}))
	assert(not p.Def.valid({"a":["b"]}))
	assert(not p.Def.valid({"a":["b","b"],"b":[]}))
	assert(p.read("Library").begins_with("First"))
	for i in 4:
		var s=Progress.new()
		if i!=0:s.read("Site desk")
		if i!=1:s.capacity=1
		if i!=2:s.xp=10
		var why=s.missing("Cottage")
		if i<3:assert(why.size()==1 and why[0].begins_with(["Study","Capacity","XP"][i]))
		else:assert(why.is_empty())
	for place in p.BOOKS:
		var topic=p.BOOKS[place]
		assert(p.read(place).begins_with("Learned"))
		assert(p.read(place)=="Already read")
		assert(p.answer(topic,p.EXAMS[topic][3]))
		assert(not p.answer(topic,p.EXAMS[topic][3]))
		for i in 3:assert(p.practice(topic))
		assert(not p.practice(topic))
	assert(p.missing("Hoist").is_empty() and p.xp==180)
	change_scene_to_file("res://world/lane.tscn")
	await scene_changed
	for i in 4:await process_frame
	var city=current_scene.get_node("District")
	var w=current_scene.get_node("Workshop")
	assert(city.spots.size()==5 and city.residents.size()==30 and city.NAMES.size()==12)
	w.player.position=Vector3(5,.1,-5)
	w.order()
	assert(not w.model.committed)
	city.nearest()
	assert(city.station=="Site desk")
	city.use()
	city.use()
	assert(city.exam=="Materials")
	var e=InputEventKey.new()
	e.pressed=true
	e.keycode=KEY_1
	city._unhandled_key_input(e)
	city.use()
	city._process(2.1)
	assert(city.study.missing("Cottage").is_empty())
	assert(city.study.missing("Upper floors").size()>0)
	w.order()
	assert(w.model.committed)
	assert(not city.spots[1].model.committed)
	var npc=city.residents[0]
	city.goods=1
	city.talk(npc,1)
	assert(npc.trust==1 and city.goods==0)
	city.talk(npc,2)
	assert(npc.appointment!="")
	var porter=city.residents[4]
	var before=city.stock.Joiner+city.stock.Kiln
	for i in 300:
		for c in [porter,npc]:
			c.tick(city,540+i)
			c.advance(.5,Vector3.ZERO)
	assert(city.stock.Joiner+city.stock.Kiln>before)
	assert(city.aid.size()>0)
	var courier=city.residents[10]
	courier.hunger=0
	courier.social=0
	city.station="Castle"
	city.use()
	courier.choose(city,550)
	assert(city.gate_closed and courier.destination=="Town Hall")
	assert(city.grid.get_point_path(Vector2i(0,-146),Vector2i(0,-190)).is_empty())
	city.use()
	courier.choose(city,590)
	assert(courier.destination=="Mill" and courier.route.size()>80)
	for i in 300:courier.advance(.5,Vector3.ZERO)
	courier.tick(city,591)
	assert(courier.carried=="Grain")
	var scholar=city.residents[7]
	scholar.appointment=""
	scholar.fatigue=0
	scholar.hunger=0
	city.weather="Storm"
	scholar.choose(city,600)
	assert(scholar.destination=="Chapel")
	city.weather="Clear"
	scholar.pos=npc.pos
	npc.remember("A new delivery")
	city.clock.minute=600
	city.tick()
	assert(scholar.memory.has("A new delivery"))
	city.save_city()
	city.study=Progress.new()
	npc.trust=0
	city.load_city()
	assert(npc.trust==1 and city.study.xp==10)
	for i in 3:
		city.stream(Vector3(-140,0,-250))
		assert(city.regions.size()==9)
		city.stream(Vector3.ZERO)
		await process_frame
		assert(city.regions.size()==9)
	city.clock.minute=1440*9+240
	city.climate()
	assert(city.weather=="Snow")
	print("PASS: knowledge DAG, lock reasons, training, site, logistics, memory, districts, winter")
	quit()
