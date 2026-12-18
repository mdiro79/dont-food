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
var tails := [0.0,0.0]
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
	shadow = MeshInstance3D.new()
	shadow.mesh = PlaneMesh.new()
	shadow.mesh.size = Vector2(1.05,0.82)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.position.y = 0.015
	shadow.material_override = ShaderMaterial.new()
	shadow.material_override.shader = preload("res://actors/contact.gdshader")
	add_child(shadow)
	step(0.0,0.0)

func turn(bone: String, delta_rotation: Quaternion):
	var joint = joints[bone]
	rig.set_bone_pose_rotation(joint[0],joint[1]*delta_rotation*joint[2])

# The contact segment travels back by exactly the distance covered by the body.
# The return path eases through the knee lift before the next heel strike.
func step(distance: float, delta: float, flying := false, vertical := 0.0):
	clock += delta
	var speed := distance/maxf(delta,0.00001)
	running = move_toward(running,smoothstep(1.7,4.15,speed),delta*3.5)
	var stride := lerpf(1.70,2.52,running)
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
	# Keep the supporting leg long at heel strike, then load the knee in the run.
	var support := fposmod(phase,0.5)
	var stance := lerpf(0.5,0.36,running)
	var offset := (stance*0.5-minf(support,stance))*stride
	var extension := 0.8349-sqrt(0.8349*0.8349-offset*offset)
	var load_knee := sin(PI*minf(support/stance,1.0))
	var flight := sin(PI*clampf((support-stance)/maxf(0.001,0.5-stance),0,1))
	var dip := gait*(extension+0.005+load_knee*(0.028+0.122*running)-flight*running*0.105)
	$Larten.position.y = -dip-compression
	var lean := 0.018*breathing+gait*(0.012+0.225*running)+compression*1.6+0.18*airborne
	var twist := swing*(0.065+0.11*running)
	turn("Spine",Quaternion(Vector3.UP,twist*0.4)*Quaternion(Vector3.RIGHT,lean*0.45))
	turn("Chest",Quaternion(Vector3.UP,twist*0.6)*Quaternion(Vector3.RIGHT,lean*0.55)*Quaternion(Vector3.BACK,-0.035*swing))
	turn("Head",Quaternion(Vector3.UP,-twist*0.88)*Quaternion(Vector3.RIGHT,-lean*0.78-0.045))
	for side in [-1,1]:
		var suffix := ".L" if side==1 else ".R"
		var t := fposmod(phase+(0.5 if side<0 else 0.0),1.0)
		var u := clampf((t-stance)/(1.0-stance),0,1)
		var arc := sin(u*PI)
		var reach := stance*stride
		var z := (stance*0.5-t)*stride if t<stance else reach*(smoothstep(0.0,1.0,u)-0.5)
		# Carry the heel behind the hip before swinging the shin through.
		z -= arc*cos(u*PI)*(0.08+0.16*running)
		var lift := arc*(0.09+running*0.245)*(1+0.58*cos(PI*u))
		lift *= lerpf(1.0, smoothstep(0.10,0.36,u), running)
		var heel := smoothstep(0.83,1.0,u) if t>=stance else 1.0-smoothstep(0.0,0.10,t)
		var push := smoothstep(0.65*stance,stance,t)*(1.0-smoothstep(0.0,0.42,u))
		lift += push*(0.05+0.015*running)+heel*0.014
		var height := 0.8349-dip-lift*blend-compression
		var tuck := 1.0-smoothstep(0.0,7.0,-vertical)
		height = lerpf(height,0.72-(0.30 if side>0 else 0.14)*tuck,airborne)
		z = lerpf(z*blend,side*(0.14+0.17*tuck),airborne)
		var bend := acos(clampf(Vector2(z,height).length()/0.8349,0,1))
		var thigh := -atan2(z,height)-bend
		turn("Thigh"+suffix,Quaternion(Vector3.RIGHT,thigh))
		# Let the cloth trail, only lifting with the rearward thigh.
		var panel := 0 if side > 0 else 1
		var wind := gait*(0.1+0.32*running)+airborne*0.36
		var spread := 0.045*gait+0.08*airborne
		var target := maxf(thigh*0.78,wind)+0.026*gait*sin(t*TAU)
		tails[panel] = lerpf(tails[panel],target,1.0-exp(-delta*14.0))
		turn("Tail"+suffix,Quaternion(Vector3.RIGHT,tails[panel])*Quaternion(Vector3.BACK,side*spread))
		turn("Shin"+suffix,Quaternion(Vector3.RIGHT,2*bend))
		var toe := gait*(push*(0.36+0.29*running)-heel*0.21+arc*(0.32+0.77*running)*(1-u))+0.26*airborne
		turn("Foot"+suffix,Quaternion(Vector3.RIGHT,-thigh-2*bend+toe))
		turn("Toe"+suffix,Quaternion(Vector3.RIGHT,-toe*0.28))
		var drive := cos(t*TAU-0.21)*gait
		var arm: float = drive*(0.24+0.48*running)+0.09+0.27*running+side*0.59*airborne
		turn("Arm"+suffix,Quaternion(Vector3.RIGHT,arm)*Quaternion(Vector3.BACK,-side*(1.405-0.12*running-0.44*airborne)))
		turn("Forearm"+suffix,Quaternion(Vector3.UP*side,-0.19-1.29*running-0.33*airborne+0.10*drive))
		turn("Hand"+suffix,Quaternion(Vector3.UP*side,0.10*drive))
