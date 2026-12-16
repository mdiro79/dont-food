extends Node3D

# The source is in a T pose, facing +Z. Apply joint deltas in rest-space axes.
@onready var rig: Skeleton3D = $Larten/Biped/Skeleton3D
var joints := {}
var phase := 0.0
var blend := 0.0
var clock := 0.0
var running := 0.0
var airborne := 0.0
var landing := 0.0
var was_in_air := false
var shadow: MeshInstance3D

func _ready():
	for i in rig.get_bone_count():
		var axes = rig.get_bone_global_rest(i).basis.get_rotation_quaternion()
		joints[rig.get_bone_name(i)] = [i, rig.get_bone_rest(i).basis.get_rotation_quaternion()*axes.inverse(), axes]
	var model = rig.get_node("Face")
	for i in model.mesh.get_surface_count():
		var material = model.mesh.surface_get_material(i).duplicate()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		model.set_surface_override_material(i,material)
	shadow = preload("res://world/forms.gd").new().form(self,Vector3(0,0.015,0),Vector3(0.82,0.01,0.52),"513846",12)
	step(0.0,0.0)

func turn(bone: String, delta_rotation: Quaternion):
	var joint = joints[bone]
	rig.set_bone_pose_rotation(joint[0],joint[1]*delta_rotation*joint[2])

# The contact segment travels back by exactly the distance covered by the body.
# The return path eases through the knee lift before the next heel strike.
func step(distance: float, delta: float, flying := false, vertical := 0.0):
	clock += delta
	var speed := distance/maxf(delta,0.00001)
	running = move_toward(running,smoothstep(3.4,5.9,speed),delta*6.5)
	var stride := lerpf(1.76,2.4,running)
	if not flying:
		phase = fposmod(phase+distance/stride,1.0)
	if was_in_air and not flying:
		landing = 1.0
	was_in_air = flying
	landing = maxf(0,landing-delta*4.8)
	airborne = move_toward(airborne,1.0 if flying else 0.0,delta*9)
	blend = move_toward(blend,clampf(speed/1.5,0,1),delta*8)
	var gait := blend*(1-airborne)
	var swing := cos(phase*TAU)*gait
	var compression := sin(landing*PI)*0.13
	var breathing := sin(clock*2.35)
	var dip := gait*(0.092+0.052*running+0.041*cos(phase*TAU*2.0))
	$Larten.position.y = -dip-compression
	var lean := 0.018*breathing+gait*(0.035+0.25*running)+compression*1.6+0.18*airborne
	var twist := swing*(0.10+0.13*running)
	turn("Spine",Quaternion(Vector3.UP,twist*0.4)*Quaternion(Vector3.RIGHT,lean*0.45))
	turn("Chest",Quaternion(Vector3.UP,twist*0.6)*Quaternion(Vector3.RIGHT,lean*0.55)*Quaternion(Vector3.BACK,-0.035*swing))
	turn("Head",Quaternion(Vector3.UP,-twist*0.88)*Quaternion(Vector3.RIGHT,-lean*0.78-0.045))
	for side in [-1,1]:
		var suffix := ".L" if side==1 else ".R"
		var t := fposmod(phase+(0.5 if side<0 else 0.0),1.0)
		var stance := lerpf(0.5,0.36,running)
		var u := clampf((t-stance)/(1.0-stance),0,1)
		var arc := sin(u*PI)
		var reach := stance*stride
		var z := (stance*0.5-t)*stride if t<stance else reach*(smoothstep(0.0,1.0,u)-0.5)
		var lift := arc*(0.125+running*0.24)*(1+0.3*cos(PI*u))
		var height := 0.8349-dip-lift*blend-compression
		var tuck := 1.0-smoothstep(0.0,7.0,-vertical)
		height = lerpf(height,0.72-(0.30 if side>0 else 0.14)*tuck,airborne)
		z = lerpf(z*blend,side*(0.14+0.17*tuck),airborne)
		var bend := acos(clampf(Vector2(z,height).length()/0.8349,0,1))
		var thigh := -atan2(z,height)-bend
		turn("Thigh"+suffix,Quaternion(Vector3.RIGHT,thigh))
		turn("Shin"+suffix,Quaternion(Vector3.RIGHT,2*bend))
		var toe := gait*arc*(0.25+0.5*running)*cos(u*PI)+0.26*airborne
		turn("Foot"+suffix,Quaternion(Vector3.RIGHT,-thigh-2*bend+toe))
		turn("Toe"+suffix,Quaternion(Vector3.RIGHT,-toe*0.28))
		var drive := cos(t*TAU-0.21)*gait
		var arm: float = drive*(0.41+0.37*running)+0.10+0.18*running+side*0.59*airborne
		turn("Arm"+suffix,Quaternion(Vector3.RIGHT,arm)*Quaternion(Vector3.BACK,-side*(1.405-0.44*airborne)))
		turn("Forearm"+suffix,Quaternion(Vector3.UP*side,-0.23-0.88*running-0.33*airborne+0.10*drive))
		turn("Hand"+suffix,Quaternion(Vector3.UP*side,0.10*drive))
