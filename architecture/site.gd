extends Node3D

signal changed
var model
var pieces=[]
var nodes={}
var ground={}
var crew=[]
var rubble=[]
var clock=0.0
var bearing=1.24
var pitch=.58
var radius=17.0
var focus=Vector3(0,1,0)
var cam=Camera3D.new()
var materials={}
var report=""
var speed=1.0
var tool="Inspect"
var layer=3
var stress=false
var open_top=false
var closed=false
var dirty=true
var pile=Node3D.new()

var jobs=[]
var step_time=0.0
var rng=RandomNumberGenerator.new()

func material(key):
	if materials.has(key): return materials[key]
	var m=StandardMaterial3D.new()
	match key:
		"stone","earth":
			m.albedo_texture=load("res://architecture/"+key+".png")
			m.uv1_triplanar=true
			m.uv1_world_triplanar=true
			m.albedo_color=Color("b7b9be") if key=="earth" else Color("d2cfc5")
			m.uv1_scale=Vector3.ONE*(.36 if key=="stone" else .28)
			m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		"ghost","weak":
			m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color=Color(.18,.75,1,.28) if key=="ghost" else Color(1,.18,.08,.56)
			m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		_: m.albedo_color=Color(key)
	materials[key]=m
	return m

func box(parent,pos,size,key,solid=false):
	var node=StaticBody3D.new() if solid else Node3D.new()
	parent.add_child(node)
	node.position=pos
	var mesh=MeshInstance3D.new()
	mesh.mesh=BoxMesh.new()
	mesh.layers=8
	mesh.mesh.size=size
	mesh.material_override=material(key)
	node.add_child(mesh)
	if solid:
		var col=CollisionShape3D.new()
		col.shape=BoxShape3D.new()
		col.shape.size=size
		node.add_child(col)
	return node

func tile(c):
	var high=model.soil.get(c,0)*.35
	if ground.has(c): ground[c].free()
	var t=box(self,Vector3(c.x+.5,(high-3.5)/2,c.y+.5),Vector3(1,high+3.5,1),"earth",true)
	t.set_meta("cell",c)
	ground[c]=t

func _ready():
	add_child(cam)
	add_child(pile)

	cam.fov=49
	cam.far=75
	cam.cull_mask=1048575
	var sky=Environment.new()
	sky.background_mode=Environment.BG_COLOR
	sky.background_color=Color("2e3948")
	sky.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color=Color("d4dff8")
	sky.ambient_light_energy=.48
	cam.environment=sky
	var sun=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation=Vector3(-.94,-.66,0)
	sun.light_color=Color("ffe0b9")
	sun.light_energy=.68
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=54
	sun.layers=8
	sun.light_cull_mask=8
	sun.shadow_caster_mask=8
	for x in range(-10,10):
		for z in range(-10,10): tile(Vector2i(x,z))
	# Extend the earth past the retaining walls without covering the dig grid.
	for side in [-1,1]:
		box(self,Vector3(10,-.56,side*25),Vector3(40,1,30),"earth")
		for index in 10:
			box(self,Vector3(-9+index*2,.77,side*10.15),Vector3(.46,1.58,.48),"stone")
			box(self,Vector3(-9+index*2,1.6,side*10.15),Vector3(.56,.13,.56),"504e50")
	box(self,Vector3(20,-.56,0),Vector3(20,1,20),"earth")
	for i in 12:
		box(self,Vector3(-8+i*.75,.25,9),Vector3(.66,.5,.75),"stone")
	for i in 6:
		box(self,Vector3(5,.12+i*.20,9),Vector3(4,.18,.33),"805135")
	for i in 3: crew.append(worker(i))
	orbit()
	rebuild()
	for obj in find_children("*","MeshInstance3D",true,false): obj.layers=8

func worker(i):
	var w=Node3D.new()
	add_child(w)
	w.position=Vector3(-2+i*2,0,8)
	var shirt=["ae5d33","315064","93682d"][i]
	box(w,Vector3(0,1.02,0),Vector3(.4,.60,.27),shirt)
	box(w,Vector3(0,.84,0),Vector3(.43,.11,.29),"403027")
	box(w,Vector3(0,1.48,0),Vector3(.255,.31,.25),"c68c62")
	box(w,Vector3(0,1.64,0),Vector3(.37,.105,.36),"43302a")
	for s in [-1,1]:
		var leg=Node3D.new()
		w.add_child(leg)
		leg.position=Vector3(.11*s,.78,0)
		box(leg,Vector3(0,-.38,0),Vector3(.17,.7,.21),"433b38")
		box(leg,Vector3(0,-.7,.04),Vector3(.18,.15,.29),"2e2420")
		var arm=Node3D.new()
		w.add_child(arm)
		arm.position=Vector3(.27*s,1.25,0)
		box(arm,Vector3(0,-.19,0),Vector3(.14,.41,.17),shirt)
		box(arm,Vector3(0,-.38,.13),Vector3(.13,.14,.33),"c68c62")
		if s==1:
			box(arm,Vector3(0,-.22,.31),Vector3(.04,.44,.04),"63452c")
			box(arm,Vector3(0,0,.31),Vector3(.09,.09,.21),"45444a")
	w.hide()
	return w

func orbit():
	cam.position=focus+Vector3(sin(bearing)*cos(pitch),sin(pitch),cos(bearing)*cos(pitch))*radius
	cam.look_at(global_position+focus)

func rebuild():
	for n in pile.get_children(): n.free()
	nodes.clear()
	pieces=model.compile()
	model.analyse(pieces)
	for p in pieces:
		if model.removed.has(p.id):continue
		draw_part(p)

	jobs.clear()
	dirty=true
	refresh()

func draw_part(p):
	var real=p.id<model.built
	var obj=box(pile,p.at,p.size,"stone",true)
	obj.rotation.y=p.yaw
	obj.set_meta("part",p.id)
	if p.kind=="Stair":
		# Sloping convex collision over each tread so the capsule need not jump each riser.
		var hull=ConvexPolygonShape3D.new()
		var points=PackedVector3Array()
		for z in [-p.size.z*.5,p.size.z*.5]:
			points.append(Vector3(-p.size.x*.5,-p.size.y*.5,z))
			points.append(Vector3(p.size.x*.5,-p.size.y*.5,z))
			points.append(Vector3(p.size.x*.5,p.size.y*.5,z))
			points.append(Vector3(-p.size.x*.5,p.size.y*.5-model.HEIGHT/18.,z))
		hull.points=points
		obj.get_child(1).shape=hull
	if p.kind=="Roof":roof_piece(obj,p)
	obj.get_child(0).layers=8
	if p.kind=="Lintel":
		var wood="72452c"
		for side in [-1,1]:
			box(obj,Vector3(side*(p.size.x*.5-.035),-1.50,0),Vector3(.07,2.30,.18),wood)
		box(obj,Vector3(0,-.39,0),Vector3(p.size.x,.09,.18),wood)
		if model.lines[p.src].kind=="Window":
			box(obj,Vector3(0,-1.035,0),Vector3(.045,1.34,.16),wood)
			box(obj,Vector3(0,-1.02,0),Vector3(p.size.x,.05,.16),wood)
			box(obj,Vector3(0,-1.67,0),Vector3(p.size.x,.08,.42),wood)
		else:
			box(obj,Vector3(0,.01,0),Vector3(p.size.x+.08,.14,.38),wood)
	nodes[p.id]=obj

func refresh():
	for i in nodes:
		var p=pieces[i]
		var obj=nodes[i]
		obj.visible=p.rank/5<layer and (not open_top or p.kind not in ["Deck","Roof"])
		var real=i<model.built
		obj.collision_layer=1 if real and obj.visible else 0
		var key="825239" if p.kind in ["Beam","Deck"] else "stone"
		if not real: key="weak" if p.ratio>1 else "ghost"
		elif stress: key="be4232" if p.ratio>1 else ("e5a645" if p.ratio>.7 else "509688")
		elif model.damage.has(i): key="834435"
		obj.get_child(0).material_override=material(key)
		if p.kind=="Lintel":
			for j in range(2,obj.get_child_count()):obj.get_child(j).visible=real
		if p.kind=="Roof":
			obj.collision_layer=0
			for j in [2,3]:
				var slope=obj.get_child(j)
				slope.collision_layer=1 if real and obj.visible else 0
				slope.get_child(0).material_override=material("3e4758" if real and not stress else key)
	changed.emit()

func fracture(i,reason):
	var p=pieces[i]
	var obj=nodes[i]
	model.removed[i]=true
	nodes.erase(i)
	obj.free()
	report=p.kind+" #"+str(i+1)+" · "+reason
	for h in 3:
		if rubble.size()>=72: rubble.pop_front().queue_free()
		var r=RigidBody3D.new()
		add_child(r)
		rubble.append(r)
		var dims=p.size
		var axis=dims.max_axis_index()
		dims[axis]/=3.
		r.position=p.at+Basis(Vector3.UP,p.yaw)[axis]*(h-1)*dims[axis]
		r.set_meta("release_y",r.position.y)
		r.rotation.y=p.yaw
		r.mass=clampf(p.load*1000./29.43,1,3000)
		var col=CollisionShape3D.new()
		col.shape=BoxShape3D.new()
		col.shape.size=dims*.93
		r.add_child(col)
		var visual=box(r,Vector3.ZERO,dims*.96,"stone" if not p.kind in ["Beam","Deck"] else "805135")
		visual.get_child(0).layers=8
		r.collision_layer=5
		r.collision_mask=5
		r.contact_monitor=true
		r.max_contacts_reported=3
		r.body_entered.connect(impact.bind(r),CONNECT_DEFERRED)
		r.linear_velocity=Vector3(rng.randf_range(-.5,.5),.18,rng.randf_range(-.5,.5))
		r.angular_velocity=Vector3(.3,h*.25,.23)
	dirty=true

func impact(obj,r):
	if not is_instance_valid(obj) or not is_instance_valid(r) or not obj.has_meta("part"):return
	var id=obj.get_meta("part")
	if not nodes.has(id) or r.has_meta("hit"):return
	# Energy proxy based on the fragment's fall, absorbed by its first struck member.
	var drop=r.get_meta("release_y",r.position.y)-r.position.y
	if drop<.35:return
	r.set_meta("hit",true)
	var energy=r.mass*9.81*drop
	model.damage[id]=minf(1.0,model.damage.get(id,0.)+energy/42000.)
	dirty=true

func pick(mouse):
	var from=cam.project_ray_origin(mouse)
	var ray=PhysicsRayQueryParameters3D.create(from,from+cam.project_ray_normal(mouse)*100,1)
	var hit=get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():return
	var obj=hit.collider
	if obj.has_meta("part"):
		var i=obj.get_meta("part")
		var p=pieces[i]
		report="%s #%d    %.1f / %.1f kN    %.0f%% damage"%[p.kind,i+1,p.force,p.capacity,100*model.damage.get(i,0)]
		if tool=="Break":
			model.damage[i]=model.damage.get(i,0)+.36
			dirty=true
		elif tool in ["Dig","Fill"]:
			excavate(model.cell(Vector2(p.at.x,p.at.z)))
	elif obj.has_meta("cell"):
		var c=obj.get_meta("cell")
		if tool in ["Dig","Fill"]: excavate(c)
		else: report="Ground   %.2f m"%(model.soil.get(c,0)*.35)
	refresh()

func excavate(c):
	if model.dig(c,tool=="Fill"):
		tile(c)
		report="Ground   %.2f m   ·   spoil %.2f m³"%[model.soil[c]*.35,model.spoil*.35]
		dirty=true
	else: report="Depth limit or no spoil"

func _physics_process(dt):
	if closed: return
	clock+=dt*speed
	step_time+=dt
	if step_time>.24:
		step_time=0.
		var cells=model.settle()
		for c in cells:tile(c)
		if cells.size()>0:dirty=true
		if dirty:
			dirty=false
			var failed=model.analyse(pieces.slice(0,model.built) if model.committed else pieces)
			if model.committed:
				for i in failed.keys().slice(0,6): fracture(i,failed[i])
			refresh()
	var active=model.committed and model.built<pieces.size()
	for w in crew:w.visible=active
	if not active:return
	if jobs.is_empty():
		for i in range(model.built,mini(model.built+3,pieces.size())):
			if pieces[i].rank!=pieces[model.built].rank: break
			jobs.append(0.)
	var done=true
	for i in crew.size():crew[i].visible=i<jobs.size()
	for i in jobs.size():
		var w=crew[i]
		var p=pieces[model.built+i]
		var target=Vector3(p.at.x,0,p.at.z)+Vector3(.65,0,.68).rotated(Vector3.UP,-p.yaw)
		target.y=model.soil.get(model.cell(Vector2(target.x,target.z)),0)*.35
		# Builders work from the active storey. Raise the platform at upper walls.
		var story=floori(p.rank/5.0)
		if story>0:target.y=model.HEIGHT*story
		var v=target-w.position
		var walking=v.length()>.12
		if walking:
			w.position=w.position.move_toward(target,dt*speed*2.7)
			w.rotation.y=atan2(v.x,v.z)
		else:
			w.rotation.y=atan2(p.at.x-w.position.x,p.at.z-w.position.z)
			jobs[i]+=dt*speed
		for k in 2:
			w.get_child(4+2*k).rotation.x=.48*sin(clock*9+PI*k) if walking else 0.
			w.get_child(5+2*k).rotation.x=-.35+.48*sin(clock*9+PI*k) if walking else -1.35+.65*sin(clock*10)
		if jobs[i]<.68:done=false
	if done:
		model.built+=jobs.size()
		jobs.clear()
		dirty=true
		refresh()

func roof_piece(obj,p):
	# A pair of rafters with a ridge at the mid-span.
	var run=p.size.x*.5+.15
	var rise=run*.48
	obj.get_child(0).hide()
	for s in [-1,1]:
		var slope=box(obj,Vector3(s*run*.5,rise*.5,0),Vector3(Vector2(run,rise).length(),.14,p.size.z),"3e4758",true)
		slope.rotation.z=-s*atan2(rise,run)
		slope.set_meta("part",p.id)
		box(slope,Vector3(0,.084,p.size.z*.47),Vector3(Vector2(run,rise).length(),.04,.04),"504e50")
