extends Node3D

# The source is in a T pose, facing +Z. Apply joint deltas in rest-space axes.
@onready var rig: Skeleton3D = $Larten/Biped/Skeleton3D
var joints := {}
var phase := 0.0
var blend := 0.0
var clock := 0.0

func _ready():
	for i in rig.get_bone_count():
		var axes = rig.get_bone_global_rest(i).basis.get_rotation_quaternion()
		joints[rig.get_bone_name(i)] = [i, rig.get_bone_rest(i).basis.get_rotation_quaternion()*axes.inverse(), axes]
	var model = rig.get_node("Face")
	for i in model.mesh.get_surface_count():
		var material = model.mesh.surface_get_material(i).duplicate()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		model.set_surface_override_material(i,material)
	preload("res://world/forms.gd").new().form(self,Vector3(0,0.015,0),Vector3(0.82,0.01,0.52),"513846",12)
	step(0.0,0.0)

func turn(bone: String, delta_rotation: Quaternion):
	var joint = joints[bone]
	rig.set_bone_pose_rotation(joint[0],joint[1]*delta_rotation*joint[2])

func step(distance: float, delta: float):
	clock += delta
	var speed := distance/maxf(delta,0.00001)
	var run := clampf((speed-3.4)/2.6,0,1)
	var stride := lerpf(1.76,2.4,run)
	phase = fposmod(phase+distance/stride,1.0)
	blend = move_toward(blend,clampf(speed/1.5,0,1),delta*9)
	var sway := sin(phase*TAU)*blend
	var dip := blend*(0.085+run*0.07+0.026*cos(phase*TAU*2))
	$Larten.position.y = -dip
	turn("Chest",Quaternion(Vector3.UP,sway*0.11)*Quaternion(Vector3.RIGHT,0.018*sin(clock*2.5)+run*0.12))
	turn("Head",Quaternion(Vector3.UP,-sway*0.08))
	for sign_x in [-1,1]:
		var suffix := ".L" if sign_x==1 else ".R"
		var t := fposmod(phase+(0.5 if sign_x<0 else 0.0),1.0)
		var stance := lerpf(0.5,0.36,run)
		var swing := maxf((t-stance)/(1.0-stance),0)
		var z := (stance*0.5-t if t<stance else stance*(smoothstep(0.0,1.0,swing)-0.5))*stride*blend
		var height := 0.8349-dip-sin(swing*PI)*blend*(0.14+run*0.09)
		var bend := acos(clampf(Vector2(z,height).length()/0.8349,0,1))
		var thigh := -atan2(z,height)-bend
		turn("Thigh"+suffix,Quaternion(Vector3.RIGHT,thigh))
		turn("Shin"+suffix,Quaternion(Vector3.RIGHT,2*bend))
		turn("Foot"+suffix,Quaternion(Vector3.RIGHT,-thigh-2*bend))
		var arm_swing := cos(t*TAU)*blend*(0.52+run*0.23)
		turn("Arm"+suffix,Quaternion(Vector3.RIGHT,arm_swing+0.1)*Quaternion(Vector3.BACK,-sign_x*1.40))
		turn("Forearm"+suffix,Quaternion(Vector3.RIGHT,-0.23-0.65*run))
