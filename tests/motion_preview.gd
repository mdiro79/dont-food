extends SceneTree

# Fixed 30 fps capture of actual player input on a level track.
func _initialize():
	call_deferred("run")

func run():
	var player = load("res://actors/player.tscn").instantiate()
	root.add_child(player)
	var floor_body = StaticBody3D.new()
	root.add_child(floor_body)
	var collider = CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	collider.shape.size = Vector3(30,1,100)
	collider.position.y = -0.5
	floor_body.add_child(collider)
	var f = preload("res://world/forms.gd").new()
	f.form(floor_body,Vector3(0,-0.51,0),Vector3(30,1,100),"a57a6b")
	for i in range(-40,20):
		f.form(floor_body,Vector3(0,-0.01,i),Vector3(12,0.02,0.02),"57415b")
		if i%3==0:
			f.form(floor_body,Vector3(-3,0,i),Vector3(0.35,6,0.35),"644459",8)
			f.form(floor_body,Vector3(-2.7,1.8,i),Vector3(0.22,0.38,0.22),"ffca66",6)
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("987997")
	root.add_child(env)
	var c = Camera3D.new()
	root.add_child(c)
	c.current = true
	c.fov = 48
	var path = OS.get_environment("CAPTURE_DIR")
	DirAccess.make_dir_recursive_absolute(path)
	for frame in 180:
		if frame==12: Input.action_press("forward")
		if frame==69: Input.action_press("sprint")
		if frame==96: player.intent.jump = true
		if frame==140:
			Input.action_release("forward")
			Input.action_release("sprint")
		var angle = 2.55 - float(frame)*0.012
		c.position = Vector3(sin(angle)*3.95,1.50,player.position.z+cos(angle)*3.95)
		c.look_at(Vector3(0,1.03+player.position.y*0.68,player.position.z))
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(path.path_join("%04d.png"%frame))
	quit()
