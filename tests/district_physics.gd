extends SceneTree

var failed=false

func check(ok,label,value):
	print(label," ",value)
	if not ok:
		failed=true
		push_error(label)

func _initialize():
	Engine.physics_ticks_per_second=int(OS.get_environment("TEST_HZ"))
	change_scene_to_file("res://world/lane.tscn")
	await scene_changed
	for i in 12: await physics_frame
	var p=current_scene.get_node("Player")
	p.get_node("Rig").rotation.y=0
	var hz=Engine.physics_ticks_per_second
	Input.action_press("left")
	await physics_frame
	check(abs(p.velocity.x)<1.0,"First tick",p.velocity.x)
	for i in int(.71*hz): await physics_frame
	check(p.is_on_floor() and p.position.y>.07 and p.position.x< -3,"Up curb",p.position)
	Input.action_release("left")
	for i in int(.22*hz): await physics_frame
	check(abs(p.velocity.x)<.01,"Brake",p.velocity.x)
	Input.action_press("right")
	for i in hz: await physics_frame
	Input.action_release("right")
	check(p.position.y<.01 and p.is_on_floor(),"Down curb",p.position)
	p.position=Vector3(3.16,.09,4.2)
	p.velocity=Vector3.ZERO
	Input.action_press("forward")
	for i in hz*2: await physics_frame
	check(abs(p.position.z-2.88)<.06,"Lamp",p.position)
	var barrel=get_nodes_in_group("casks")[0]
	var z=barrel.position.z
	p.position=Vector3(-3.28,.09,6.1)
	p.velocity=Vector3.ZERO
	for i in hz*2: await physics_frame
	check(z-barrel.position.z>.5 and barrel.position.y>.25,"Barrel travel",z-barrel.position.z)
	quit(1 if failed else 0)
