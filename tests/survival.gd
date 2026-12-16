extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var clock = load("res://world/world_clock.gd").new()
	for hz in [30,60]:
		clock.minute = 0
		clock.remainder = 0.0
		for i in 10*hz:
			clock.advance(1.0/hz)
		assert(clock.minute == 40)
	clock.minute = 1438
	clock.advance(1.0)
	assert(clock.minute == 1442)
	clock.advance(1.0,true)
	assert(clock.minute == 1442)
	var pack = load("res://survival/inventory.gd").new()
	assert(pack.add("water",4))
	assert(not pack.add("water"))
	assert(pack.add("berries",4))
	assert(not pack.add("wood"))
	assert(pack.take("berries"))
	assert(pack.add("wood"))
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	var s = scene.get_node("Session")
	var p = s.player
	s.saves = load("res://save/save_service.gd").new("user://fixture-%s.json"%Time.get_ticks_usec())
	for i in 4:
		await physics_frame
	assert(s.pack.add("water",4) and s.pack.add("berries",4))
	s.spot = "wood"
	var before = s.harvest
	s.interact()
	assert(s.harvest==before and s.pack.items.wood==0)
	for i in 4:
		assert(s.pack.take("water") and s.pack.take("berries"))
	p.position = Vector3(2.0,0,6.6)
	await physics_frame
	await physics_frame
	assert(s.spot=="water")
	s.interact()
	assert(s.pack.items.water==1)
	s.command("water")
	assert(s.pack.items.water==0 and s.needs.water==100)
	p.position = Vector3(-3.45,0,9.5)
	for i in 4:
		await physics_frame
	assert(s.camp.covers==1)
	s.clock.minute = 359
	s.command("rest")
	assert(s.clock.minute==419 and s.life.hp==100)
	p.respawn()
	for i in 5:
		await physics_frame
	s.clock.advance(1)
	assert(s.camp.covers==0 and s.life.hp<100)
	s.pack.add("berries")
	s.set_lamps(2)
	s.damage(101)
	s.damage(101)
	assert(s.life.xp==40 and s.pack.items.berries==1)
	assert(s.saves.save(s.snapshot()))
	assert(s.saves.save(s.snapshot()))
	var f = FileAccess.open(s.saves.path,FileAccess.WRITE)
	f.store_string("{")
	f.close()
	s.life.xp = 0
	s.set_lamps(0)
	s.restore()
	assert(s.life.xp==40 and s.count==2 and s.life.immunity>0)
	assert(s.saves.save(s.snapshot()))
	f = FileAccess.open(s.saves.path,FileAccess.WRITE)
	f.store_string('{"version":99}')
	f.close()
	assert(s.saves.restore().is_empty())
	assert(not s.saves.save(s.snapshot()))
	assert(FileAccess.get_file_as_string(s.saves.path)=='{"version":99}')
	for ext in ["",".bak"]:
		DirAccess.remove_absolute(s.saves.path+ext)
	var w = s.wisp
	w.advance(0.1,w.HOME,false)
	assert(w.state==w.State.CHASE)
	w.advance(0.1,Vector3.ZERO,false)
	assert(w.state==w.State.RETURN)
	for i in 60:
		w.advance(0.1,Vector3.ZERO,false)
	assert(w.state==w.State.PATROL)
	print("Survival OK")
	quit()
