extends SceneTree
var jumps := 0

func _initialize():
	Engine.physics_ticks_per_second = int(OS.get_environment("TEST_HZ")) if OS.has_environment("TEST_HZ") else 60
	call_deferred("run")

func run():
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	var actor = main.get_node("World/Player")
	actor.jumped.connect(func(): jumps += 1)
	for frame in 6:
		await physics_frame
	actor.intent.jump = true
	var peak := 0.0
	var buffered := false
	for i in Engine.physics_ticks_per_second*2:
		await physics_frame
		peak = maxf(peak,actor.position.y)
		if i==4:
			actor.intent.jump = true
		if actor.velocity.y < -4 and actor.position.y<0.44 and not buffered:
			buffered = true
			actor.intent.jump = true
	print("Jump apex ",peak," takeoffs ",jumps)
	quit(0 if jumps==2 and peak>1.2 and peak<1.6 and actor.is_on_floor() else 1)
