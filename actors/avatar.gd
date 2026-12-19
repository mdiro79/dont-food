extends Node3D

# The source is in a relaxed stance, facing +Z. Apply joint deltas in rest-space axes.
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
	for piece in [rig.get_node("Face"),rig.get_node("Body")]:
		var source: StandardMaterial3D = piece.mesh.surface_get_material(0)
		var cloth := ShaderMaterial.new()
		cloth.shader = preload("res://actors/crepsley/cloth.gdshader")
		cloth.set_shader_parameter("portrait",piece.name == &"Face")
		cloth.set_shader_parameter("atlas",source.albedo_texture)
		cloth.set_shader_parameter("normals",source.normal_texture)
		cloth.set_shader_parameter("surface",source.roughness_texture)
		piece.set_surface_override_material(0,cloth)
	for i in rig.get_bone_count():
		var axes = rig.get_bone_global_rest(i).basis.get_rotation_quaternion()
		joints[rig.get_bone_name(i)] = [i, rig.get_bone_rest(i).basis.get_rotation_quaternion()*axes.inverse(), axes]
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
	var stride := lerpf(1.35,2.52,running)
	if not flying:
		phase = fposmod(phase+distance/stride,1.0)
	if was_in_air and not flying:
		landing = 1.0
	was_in_air = flying
	landing = maxf(0,landing-delta*4.8)
	airborne = move_toward(airborne,1.0 if flying else 0.0,delta*9)
	blend = move_toward(blend,clampf(speed/0.88,0,1),delta*8)
	var gait := blend*(1-airborne)
	var swing := cos(phase*TAU)*gait
	var compression := sin(landing*PI)*0.13
	var breathing := sin(clock*2.35)
	# One stride spans 36 frames at 24 fps. Position advances with actual travel.
	var stance := lerpf(0.55,0.36,running)
	var dip := gait*lerpf(0.033+0.016*cos((phase-0.015)*TAU*2),0.101+0.056*cos((phase-0.025)*TAU*2),running)
	var sway := sin(phase*TAU)*gait*(1-running)
	$Larten.position = Vector3(0.025*sway-0.046*swing*(1.0-running),-dip-compression,0)
	var lean := 0.008*breathing+gait*(-0.014+0.24*running)+compression*1.6+0.18*airborne
	var twist := -swing*(0.105+0.1*running)
	turn("Spine",Quaternion(Vector3.UP,twist*0.4)*Quaternion(Vector3.RIGHT,lean*0.45))
	turn("Chest",Quaternion(Vector3.UP,twist*0.6)*Quaternion(Vector3.RIGHT,lean*0.55)*Quaternion(Vector3.BACK,-0.058*swing-0.020*sway))
	turn("Neck",Quaternion(Vector3.UP,-twist*0.48)*Quaternion(Vector3.RIGHT,-lean*0.5+0.137*gait)*Quaternion(Vector3.BACK,-0.119*swing-0.022*sway))
	turn("Head",Quaternion(Vector3.UP,-twist*0.47)*Quaternion(Vector3.RIGHT,-lean*0.41-0.03-0.137*gait+0.009*gait*sin(phase*TAU*2))*Quaternion(Vector3.BACK,0.098*swing+0.028*sway))
	for side in [-1,1]:
		var suffix := ".L" if side==1 else ".R"
		var t := fposmod(phase+(0.5 if side<0 else 0.0),1.0)
		var u := clampf((t-stance)/(1.0-stance),0,1)
		var arc := sin(u*PI)
		var z := (stance*0.5-t)*stride if t<stance else stance*stride*(smoothstep(0.0,1.0,u)-0.5)
		z += (1.0-running)*(-0.027+0.058*smoothstep(0.44,stance,t)*(1.0-smoothstep(0.0,0.2,u))-0.001*sin(u*TAU)*arc+0.016*smoothstep(0.48,0.76,u)*(1.0-smoothstep(0.82,1.0,u)))
		var heel := smoothstep(0.67,0.93,u) if t>=stance else 1.0-smoothstep(0.0,0.09,t)
		var push := smoothstep(0.85*stance,stance,t)*(1.0-smoothstep(0.23,0.77,u))
		var toe := gait*(push*(0.79+0.02*running)-heel*0.28+arc*0.30*(1-u))+0.26*airborne
		var lift := arc*(0.072+running*0.24)*(1+0.45*cos(PI*u))
		lift += push*0.09+heel*0.011
		var height := 0.7884-dip-lift*blend-compression
		var tuck := 1.0-smoothstep(0.0,7.0,-vertical)
		height = lerpf(height,0.68-(0.30 if side>0 else 0.14)*tuck,airborne)
		z = lerpf(z*blend-0.014,side*(0.14+0.17*tuck),airborne)
		var bend := acos(clampf(Vector2(z,height).length()/0.794,0,1))
		var thigh := -atan2(z,height)-bend+0.062
		var shin := -atan2(z,height)+bend-0.100
		var roll: float = -side*0.137*blend - 0.036*sway + 0.066*swing*(1.0-running)
		var upper := Quaternion(Vector3.RIGHT,thigh)*Quaternion(Vector3.BACK,roll)
		var lower := Quaternion(Vector3.RIGHT,shin)*Quaternion(Vector3.BACK,roll*0.77)
		turn("Thigh"+suffix,upper)
		turn("Shin"+suffix,upper.inverse()*lower)
		turn("Foot"+suffix,lower.inverse()*Quaternion(Vector3.RIGHT,toe))
		turn("Toe"+suffix,Quaternion(Vector3.RIGHT,-toe*0.35))
		var panel := 0 if side > 0 else 1
		var target := maxf(thigh*0.84,gait*(0.028+0.432*running)+airborne*0.36)+0.07*gait*sin(t*TAU-0.35)
		tails[panel] = lerpf(tails[panel],target,1.0-exp(-delta*14.0))
		turn("Tail"+suffix,Quaternion(Vector3.RIGHT,tails[panel])*Quaternion(Vector3.BACK,side*0.088*gait))
		var drive := cos(t*TAU+0.15)*gait
		# Bring the leading hand in toward the belt, then open the elbow on the return.
		var reach_out := (0.074*cos(t*TAU) + 0.035*sin(t*TAU) - 0.060*cos(t*TAU*2) + 0.035)*gait*(1-running)
		var arm: float = drive*(0.327+0.423*running)+0.09+0.27*running+side*0.59*airborne
		turn("Arm"+suffix,Quaternion(Vector3.RIGHT,arm)*Quaternion(Vector3.BACK,-side*(0.201-0.017*drive-reach_out-0.12*running-0.44*airborne)))
		turn("Forearm"+suffix,Quaternion(Vector3.RIGHT,-0.18-1.10*running-0.33*airborne+0.10*drive))
		turn("Hand"+suffix,Quaternion(Vector3.RIGHT,0.17*drive+0.28*maxf(0,-drive)*(1-running)))
