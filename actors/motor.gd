extends CharacterBody3D

const Locomotion = preload("res://addons/real-controller/locomotion.gd")

var intent = preload("res://input/intent.gd").new()
@onready var arm = $Rig/Arm

var jump_buffer := 0.0
var grace := 0.0
@export var weighted_motion := false
var respawn_position := Vector3(0, 0.05, 9)
var fall_limit := -3.0
var can_run := true
var can_jump := true
signal jumped

func _unhandled_input(event):
	if event.is_action_pressed("jump"):
		intent.jump = true
	var delta_look := intent.touch(event, get_viewport().get_visible_rect().size)
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		delta_look = event.relative
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			arm.spring_length = clampf(arm.spring_length + (0.4 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -0.4),2.6,6.5)
	if event.is_action_pressed("interact"):
		intent.interact = true
	$Rig.rotation.y -= delta_look.x * 0.005
	arm.rotation.x = clampf(arm.rotation.x - delta_look.y * 0.004,-0.95,0.06)

func respawn():
	grace = 0.0
	jump_buffer = 0.0
	intent.jump = false
	position = respawn_position
	velocity = Vector3.ZERO
	$Rig.rotation.y = 0
	arm.rotation.x = -0.119
	arm.spring_length = 4.5

func _physics_process(delta):
	if position.y < fall_limit or Input.is_action_just_pressed("reset"):
		respawn()
	intent.sample()
	var v = $Rig.basis * Vector3(intent.move.x,0,intent.move.y) * (4.2 if intent.sprint and can_run else 0.90)
	if weighted_motion:
		v = Locomotion.target($Rig.basis, intent.move, intent.sprint and can_run)
	var desired=v
	if weighted_motion:
		var accel = (21.0 if v.is_zero_approx() else 15.0) if is_on_floor() else 3.2
		v = Vector3(velocity.x,0,velocity.z).move_toward(v,accel*delta)
	velocity.x = v.x
	velocity.z = v.z
	var grounded = is_on_floor()
	grace = 0.10 if grounded else maxf(0,grace-delta)
	jump_buffer = 0.14 if intent.jump else maxf(0,jump_buffer-delta)
	intent.jump = false
	if jump_buffer>0 and grace>0 and can_jump:
		jump_buffer = 0.0
		grace = 0.0
		velocity.y = 7.3 - 10.0 * delta # Half-step gravity on takeoff.
		jumped.emit()
	elif grounded:
		velocity.y = 0
	else:
		velocity.y -= (23.0 if velocity.y<0 else 20.0)*delta
	move_and_slide()
	# Probe a small contact band so one separated frame does not cancel the push.
	if weighted_motion and not desired.is_zero_approx():
		var contact=KinematicCollision3D.new()
		if test_move(global_transform,desired.normalized()*.07,contact):
			var body=contact.get_collider()
			var normal=contact.get_normal()
			if body is RigidBody3D and abs(normal.y)<.45:
				var push=Vector3(-normal.x,0,-normal.z).normalized()
				var closing=clampf((desired-body.linear_velocity).dot(push),0,1.8)
				body.apply_central_impulse(push*closing*52*delta)
	var motion = get_position_delta()
	motion.y = 0
	if motion.length_squared() > 0.000001:
		$Body.rotation.y = Locomotion.facing($Body.rotation.y, motion, delta)
	$Body.step(motion.length(),delta,not is_on_floor(),velocity.y)
	$Body.shadow.visible = is_on_floor()
	$Body.visible = arm.get_hit_length() > 0.75
