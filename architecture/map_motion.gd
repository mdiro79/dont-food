extends RefCounted

const Frames=preload("res://architecture/map_markers.gd").FRAMES
const END=7.5
var initial: Transform3D
var destination: Transform3D
var initial_fov: float
var initial_pose=[]
var initial_model: Vector3
var elapsed=0.0

func begin(camera,guide,body):
	initial=camera.get_camera_transform()
	destination=guide.global_transform
	initial_fov=camera.fov
	initial_model=body.get_node("Larten").position
	for i in body.rig.get_bone_count():
		initial_pose.append(body.rig.get_bone_pose(i))

func limb(body,side,row,index,sign_x):
	var rig: Skeleton3D=body.rig
	var shoulder=rig.get_bone_global_rest(rig.find_bone("DEF-upper_arm"+side)).origin
	var elbow=rig.get_bone_global_rest(rig.find_bone("DEF-forearm"+side)).origin
	var wrist=rig.get_bone_global_rest(rig.find_bone("DEF-hand"+side)).origin
	var upper=elbow-shoulder
	var lower=wrist-elbow
	var lift=smoothstep(.64,1.67,elapsed)
	var extend=smoothstep(1.37,3.55,elapsed)
	var x=(row[index+2]-181.)*.00205
	var y=1.011-(row[index+3]-135.)*.00173
	var depth=.04+.114*lift+.113*extend
	if sign_x>0:depth-=.112*smoothstep(.73,1.22,elapsed)*(1.-smoothstep(1.29,1.78,elapsed))
	var target=Vector3(x,y,depth)
	var axis=shoulder.direction_to(target)
	var d=clampf(shoulder.distance_to(target),.12,upper.length()+lower.length()-.001)
	var along=(upper.length_squared()-lower.length_squared()+d*d)/(2.*d)
	var pole=Vector3((row[index]-181.)*.00215-shoulder.x,(135.-row[index+1])*.00225,-.095)
	var bend=axis*along+pole.slide(axis).normalized()*sqrt(maxf(0,upper.length_squared()-along*along))
	var arm_q=Quaternion(upper.normalized(),bend.normalized())
	var fore_q=Quaternion(lower.normalized(),(axis*d-bend).normalized())
	body.turn("DEF-upper_arm"+side,arm_q)
	body.turn("DEF-forearm"+side,arm_q.inverse()*fore_q)
	body.turn("DEF-hand"+side,fore_q.inverse()*Quaternion(Vector3.RIGHT,-1.34*lift))
	for finger in ["f_index","f_middle","f_ring","f_pinky"]:
		for j in [2,3]:
			body.turn("DEF-"+finger+".0"+str(j)+side,Quaternion(Vector3.BACK,-sign_x*.37*lift))

func sample(body,guide,paper):
	var f=minf(elapsed*24.,Frames.size()-1)
	var row=[]
	for j in 10:
		row.append(lerpf(Frames[int(f)][j],Frames[ceili(f)][j],f-int(f)))
	var rig: Skeleton3D=body.rig
	rig.reset_bone_poses()
	limb(body,".R",row,0,-1.)
	limb(body,".L",row,4,1.)
	body.turn("DEF-spine.006",Quaternion(Vector3.UP,row[8])*Quaternion(Vector3.RIGHT,row[9]))
	var mix=smoothstep(0.,.75,elapsed)
	body.get_node("Larten").position=initial_model*(1.-mix)
	if mix<1.:
		for i in initial_pose.size():
			rig.set_bone_pose(i,initial_pose[i].interpolate_with(rig.get_bone_pose(i),mix))
	var hands=[]
	for side in [".L",".R"]:
		var joint=rig.find_bone("DEF-thumb.02"+side)
		hands.append(rig.to_global(rig.get_bone_global_pose(joint).origin))
	var across=hands[1]-hands[0]
	var normal=body.global_basis*Vector3(0,.71,.70)
	var up=normal.cross(across).normalized()
	var basis=Basis(across.normalized(),up,across.normalized().cross(up))
	var unfold=smoothstep(1.45,3.52,elapsed)
	var size=Vector3(maxf(.04,across.length()+.045)/paper.mesh.size.x,lerpf(.27,1.,unfold),1.)
	paper.global_transform=Transform3D(basis.scaled_local(size),hands[0].lerp(hands[1],.5)-basis.z*.012)
	paper.material_override.set_shader_parameter("fold_depth",.082*(1.-unfold))
	paper.visible=elapsed>=1.32
	var t=smoothstep(.45,6.45,elapsed)
	var path=initial.interpolate_with(destination,t)
	path.origin+=body.global_basis*Vector3(.34,.21,0)*sin(PI*t)
	guide.global_transform=path
	guide.fov=lerpf(initial_fov,64.,t)
