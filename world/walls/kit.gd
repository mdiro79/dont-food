extends Node3D

# Source sheet coordinates are measured on the half-size 1344 x 756 view.
# Only frontal elevations are sampled, never the grey surround or side studies.
const SIZE = Vector2(1344,756)
const HOUSE = preload("res://world/walls/house.jpg")
const PANEL = preload("res://world/walls/panel.jpg")
const PIER = preload("res://world/walls/pier.jpg")
const STONE = preload("res://world/walls/masonry.jpg")
const SHADER = preload("res://world/walls/stonework.gdshader")
var materials = {}
var house_mesh: ArrayMesh
var panel_mesh: ArrayMesh
var pier_mesh: ArrayMesh
var gable_mesh: ArrayMesh
var apron_mesh: ArrayMesh
var plain_meshes = {}

func setup(lamps):
	for tex in [HOUSE,PANEL,PIER,STONE]:
		var mat=ShaderMaterial.new()
		mat.shader=SHADER
		mat.set_shader_parameter("sheet",tex)
		mat.set_shader_parameter("lamps",PackedVector3Array(lamps))
		mat.set_shader_parameter("relief",.029 if tex==STONE else .011)
		mat.set_shader_parameter("is_house",tex==HOUSE)
		materials[tex]=mat
	house_mesh=elevation(HOUSE,Rect2(156,76,448,617),5.44,7.5)
	panel_mesh=elevation(PANEL,Rect2(90,115,431,546),3.0,3.8)
	pier_mesh=pier()
	gable_mesh=gable()
	apron_mesh=elevation(PANEL,Rect2(92,361,240,300),1.52,1.30)

# Project the plaster, stone surrounds, steps and glass at separate depths.
func house_depth(x,y):
	var depth=0.0
	if y<121: depth=.11 if y>97 else .19
	if y>618: depth=.095
	if x<184 or x>573: depth=maxf(depth,.06)
	# Window and door straight jambs terminate in two pointed arches.
	var window=x<373
	var dx=absf(x-(298 if window else 480))
	var rise=maxf(0,(250 if window else 520)-y)
	var radial=Vector2(dx+29,rise).length()-29
	if window and y<354:
		if radial<57: depth=.094 if radial>42 else -.094
		if y>345 and dx<63: depth=.18
	elif not window and y<676:
		if radial<85: depth=.13 if radial>52 else -.09
		if y>517 and y<526 and dx<88 and dx>51: depth=.17
	if y>670 and absf(x-480)<66: depth=.32 if y>684 else .20
	if y>353 and y<365 and absf(x-298)<65: depth=.21
	# The bracket and lantern are part of the same elevation.
	if x>352 and x<383 and y>=426 and y<512:
		var width=13 if y>=465 and y<=500 else 5
		if absf(x-367)<width: depth=.14 if width==13 else .056
	return depth

func elevation(tex,rect,width,height):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns=224 if tex==HOUSE else 96
	var rows=308 if tex==HOUSE else 144
	for j in rows+1:
		for i in columns+1:
			var f=Vector2(float(i)/columns,float(j)/rows)
			var px=rect.position+rect.size*f
			var depth=0.0
			if tex==HOUSE:
				depth=house_depth(px.x,px.y)
			elif tex==PANEL:
				if px.y<168: depth=.13 if px.y<130 else .08
				if px.y>550: depth=.12 if px.y<575 else .082
			st.set_uv(px/SIZE)
			st.add_vertex(Vector3((f.x-.5)*width,(1-f.y)*height,depth))
			if i>0 and j>0:
				var k=j*(columns+1)+i
				for n in [k-columns-2,k-columns-1,k,k-columns-2,k,k-1]:
					st.add_index(n)
	st.generate_normals()
	st.set_material(materials[tex])
	return st.commit()

# Each profile ring is a square section. Sills and cap overhang the shaft.
const PROFILE=[
	[697,90],[658,90],[650,82],[638,77],[610,70],[601,78],[587,76],
	[579,67],[573,63],[212,63],[205,66],[180,70],[175,75],[169,70],
	[122,70],[111,76],[105,83],[84,88],[80,72],[72,70]
]
func pier():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in 4:
		var rot=Basis(Vector3.UP,side*PI*.5)
		for j in PROFILE.size():
			var row=PROFILE[j]
			var half=row[1]*.00565
			for sign in [-1,1]:
				st.set_uv(Vector2(525+sign*(row[1]-3),row[0])/SIZE)
				st.add_vertex(rot*Vector3(sign*half,(697-row[0])*.006,half))
			if j:
				var n=(side*PROFILE.size()+j)*2
				for k in [n-2,n,n+1,n-2,n+1,n-1]:
					st.add_index(k)
	st.generate_normals()
	st.set_material(materials[PIER])
	return st.commit()

func place(mesh,side,z,y,offset):
	var piece=MeshInstance3D.new()
	piece.mesh=mesh
	piece.position=Vector3(side*(4.84-offset),y,z)
	piece.rotation.y=-side*PI/2
	add_child(piece)

func plain(side,z,y,h):
	if not plain_meshes.has(h):
		var plane=PlaneMesh.new()
		plane.orientation=PlaneMesh.FACE_Z
		plane.size=Vector2(6,h)
		plane.subdivide_width=191
		plane.subdivide_depth=int(h*32)
		plane.material=materials[STONE]
		# Map about 3 m per full stone repeat, irrespective of building height.
		var arrays=plane.get_mesh_arrays()
		var uv=arrays[Mesh.ARRAY_TEX_UV]
		for i in uv.size():
			uv[i]*=Vector2(2,h/3.)
		arrays[Mesh.ARRAY_TEX_UV]=uv
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(0,materials[STONE])
		plain_meshes[h]=mesh
	place(plain_meshes[h],side,z,y+h*.5,0)

func gable():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows=40
	for i in rows+1:
		var f=float(i)/rows
		for sign in [-1,1]:
			var x=sign*3.0*(1.-f)
			st.set_uv(Vector2(x/3.,1.-f))
			st.add_vertex(Vector3(x,2.95*f,0))
		if i:
			var n=i*2
			for k in [n-2,n,n-1,n-1,n,n+1]:
				st.add_index(k)
	st.generate_normals()
	st.set_material(materials[STONE])
	return st.commit()

func building(side,z,h,house,panel):
	place(gable_mesh,side,z,h-.06,.005)
	place(pier_mesh,side,z-3,.07,-.04)
	if house:
		place(house_mesh,side,z,.08,0)
		# Continue the masonry returns behind the narrower plaster elevation.
		for sign in [-1,1]:
			place(pier_mesh,side,z+sign*2.99,3.8,-.25)
		plain(side,z,7.58,h-7.58)
	else:
		if panel:
			place(panel_mesh,side,z-1.5,.07,.032)
		plain(side,z,0,h)
