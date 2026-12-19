extends SceneTree

var failed := false

func check(ok, description):
	if not ok:
		push_error(description)
		failed = true

func _initialize():
	Engine.physics_ticks_per_second = int(OS.get_environment("TEST_HZ")) if OS.has_environment("TEST_HZ") else 60
	call_deferred("run")

func run():
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	var player = main.get_node("World/Player")
	var session = main.get_node("Session")
	for i in 5:
		await physics_frame
	player.intent.interact = true
	await physics_frame
	check(session.count==0,"Out of range ignition")
	Input.action_press("forward")
	var height = 0.0
	for i in Engine.physics_ticks_per_second*68/3:
		await physics_frame
		height = maxf(height,player.position.y)
		if session.count < 3 and player.position.distance_to(main.get_node("World").lamps[session.count])<2.2:
			player.intent.interact = true
	Input.action_release("forward")
	print("Ticks ",Engine.physics_ticks_per_second," end ",player.position," peak ",height," beacons ",session.count)
	check(session.count==3 and height>0.72,"Bridge crossing")
	var ramp_extra = 2.0 * (Vector2(4,0.8).length() - 4.0)
	check(abs(player.position.z + 11.4 - ramp_extra)<0.05,"Bridge path length")
	player.intent.interact = true
	await physics_frame
	check(session.count==0,"Replay")
	player.respawn()
	Input.action_press("forward")
	Input.action_press("right")
	for i in Engine.physics_ticks_per_second:
		await physics_frame
	var planar = Vector2(player.position.x,player.position.z-9).length()
	print("Diagonal ",planar)
	check(abs(planar-0.90)<0.1,"Diagonal speed")
	Input.action_release("forward")
	Input.action_release("right")
	player.position=Vector3(7,0,9)
	player.get_node("Rig").rotation.y=PI
	for i in 8:
		await physics_frame
	check(player.arm.get_hit_length()<1.25,"Wall camera")
	player.respawn()
	player.position = Vector3(3.3,0,15)
	for i in 10:
		var action = "forward" if i%2==0 else "back"
		Input.action_press(action)
		for tick in Engine.physics_ticks_per_second:
			await physics_frame
		Input.action_release(action)
		check(abs(player.position.z-(14.1 if i%2==0 else 15.0))<0.03,"Flat movement")
	var press = InputEventScreenTouch.new()
	press.pressed = true
	press.position = Vector2(120,400)
	player._unhandled_input(press)
	var drag = InputEventScreenDrag.new()
	drag.position = Vector2(120,300)
	player._unhandled_input(drag)
	await physics_frame
	check(player.intent.sprint,"Touch sprint")
	press.pressed = false
	player._unhandled_input(press)
	await physics_frame
	check(player.intent.move==Vector2.ZERO,"Touch release")
	quit(1 if failed else 0)
