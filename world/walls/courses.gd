extends RefCounted

# Traced joint centre lines in the 550 px study of masonry.jpg. Its repeat is
# half the image. Some headers run through two courses, others are split.
const FIELD=[
	[-33,33,[-44,52,138,231]],
	[33,73,[23,106,176,255]],
	[33,96,[255,298]],
	[73,138,[23,140,208]],
	[73,96,[208,255]],
	[96,138,[208,298]],
	[138,206,[-33,61,163,242]],
	[206,242,[-19,21,94,123,185,256]]
]
# Rectangular ashlar in architecture/stone.png (320 px survey).
const ASHLAR=[
	[0,58,[-80,99,240]],[58,115,[0,160,320]],
	[115,170,[-71,75,249]],[170,222,[0,139,320]],
	[222,274,[-80,100,240]],[274,320,[0,159,320]]
]
static var cache={}
static var skins={}
var tool=SurfaceTool.new()
var size
var scale_px
var sheet
var index=0
var random=RandomNumberGenerator.new()

static func relief(w,h,field=true):
	var key=Vector3(snappedf(w,.0001),snappedf(h,.0001),int(field))
	if not cache.has(key):
		var builder=new()
		cache[key]=builder.make(w,h,field)
	return cache[key]

static func dress(parent,width,height,pos,yaw=0.,field=true):
	if not skins.has(field):
		var mat=StandardMaterial3D.new()
		mat.albedo_texture=preload("res://world/walls/masonry.jpg") if field else preload("res://architecture/stone.png")
		mat.vertex_color_use_as_albedo=true
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mat.roughness=.92
		skins[field]=mat
	var m=MeshInstance3D.new()
	m.mesh=relief(width,height,field)
	m.material_override=skins[field]
	m.position=pos
	m.rotation.y=yaw
	m.visibility_range_end=44
	m.visibility_range_end_margin=4
	parent.add_child(m)
	return m

func vertex(p,depth,normal,shade):
	tool.set_normal(normal)
	tool.set_color(Color(shade,shade,shade))
	tool.set_uv(p/sheet)
	tool.add_vertex(Vector3(p.x*scale_px-size.x*.5,size.y*.5-p.y*scale_px,depth))
	index+=1

func quad(a,b,c,d):
	for i in [a,b,c,a,c,d]:tool.add_index(i)

func block(rect):
	var span=minf(rect.size.x,rect.size.y)
	if span<2.5:return
	var center=rect.get_center()
	var rise=random.randf_range(.032,.061)
	var shade=random.randf_range(.83,1.)
	var cut=minf(span*.15,random.randf_range(2.,5.))
	var chamfer=minf(span*.15,.021/scale_px)
	var corners=[Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]
	var base=index
	for ring in 3:
		var ext=rect.size*.5-Vector2.ONE*(minf(.65,span*.04)+[0.,.26,chamfer][ring])
		for j in 4:
			var dir=corners[j]
			var corner=dir*ext
			for axis in 2:
				var p=corner
				var k=(j+1+axis)%2
				p[k]-=dir[k]*cut
				var outward=Vector3(dir.x,-dir.y,0)
				outward[k]*=.36
				var n=(outward*[1.,.72,.05][ring]+Vector3.BACK*[.06,.68,1.][ring]).normalized()
				vertex(center+p,[.001,rise*.55,rise][ring],n,shade*[.36,.72,1.][ring])
		if ring>0:
			var first=base+8*(ring-1)
			for i in 8:
				var next=(i+1)%8
				quad(first+i,first+next,first+next+8,first+i+8)
	vertex(center,rise+.003,Vector3.BACK,shade)
	for i in 8:
		for k in [base+16+i,base+16+(i+1)%8,base+24]:tool.add_index(k)

func make(w,h,field):
	size=Vector2(w,h)
	sheet=550. if field else 320.
	scale_px=(3. if field else 2.45)/sheet
	var bounds=Rect2(Vector2.ZERO,size/scale_px)
	var repeat=275 if field else 320
	random.seed=171
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [Vector2.ZERO,Vector2(bounds.end.x,0),bounds.end,Vector2(0,bounds.end.y)]:
		vertex(p,0.,Vector3.BACK,.44)
	quad(0,1,2,3)
	for y in range(0,ceili(bounds.end.y)+repeat,repeat):
		for x in range(-repeat,ceili(bounds.end.x)+repeat,repeat):
			for row in (FIELD if field else ASHLAR):
				var joints=row[2]
				for i in joints.size()-1:
					var r=Rect2(x+joints[i],y+row[0],joints[i+1]-joints[i],row[1]-row[0])
					if r.intersects(bounds):block(bounds.intersection(r))
	return tool.commit()
