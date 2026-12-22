extends RefCounted

# A single indexed mesh per group, shared across repeated storefronts.
const OAK="754528"
const DARK="3b2822"
const IRON="272737"
const GOLD="c38a43"
const SLATE="3a495e"
const PALE="d2b88e"
const MOSS="475d30"
static var cache={}
static var finish
var st=SurfaceTool.new()
var rng=RandomNumberGenerator.new()
var counts=0

func _init():
	rng.seed=1234
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func polygon(points,color):
	var n=(points[2]-points[0]).cross(points[1]-points[0]).normalized()
	var start=counts
	for point in points:
		st.set_normal(n)
		st.set_color(color)
		st.add_vertex(point)
		counts+=1
	for k in range(2,points.size()):
		for i in [0,k-1,k]:st.add_index(start+i)

func box(pos,size,col,angle=0.,axis=Vector3.BACK):
	var b=Basis(axis,angle).scaled_local(size*.5)
	var c=Color(col)*rng.randf_range(.86,1.08)
	for i in 3:
		var a=b[(i+1)%3]
		var d=b[(i+2)%3]
		for s in [-1,1]:
			var p=pos+b[i]*s
			polygon([p-a-d*s,p-a+d*s,p+a+d*s,p+a-d*s],c)

func lathe(p,r0,r1,h,col,n=12,axis=Vector3.UP):
	var basis=Basis(Quaternion(Vector3.UP,axis.normalized()))
	var a=[]
	var b=[]
	for i in n:
		var v=Vector3(cos(i*TAU/n),0,sin(i*TAU/n))
		a.append(p+basis*(v*r0-Vector3.UP*h*.5))
		b.append(p+basis*(v*r1+Vector3.UP*h*.5))
	for i in n:
		var j=(i+1)%n
		polygon([a[i],a[j],b[j],b[i]],Color(col))
	polygon(b,Color(col))
	a.reverse()
	polygon(a,Color(col))

func beam(a,b,r,col):
	lathe((a+b)*.5,r,r,a.distance_to(b),col,6,(b-a).normalized())

func arch(p,r,thick,depth,col,count=15):
	for i in count:
		var a=(i+.018)*PI/count
		var b=(i+.982)*PI/count
		var u=Vector3(cos(a),sin(a),0)
		var v=Vector3(cos(b),sin(b),0)
		var outer=r+thick*(1.22 if i==count/2 else 1.)
		var d=Vector3.BACK*(depth+rng.randf_range(0,.026))
		var corners=[p+u*r,p+v*r,p+v*outer,p+u*outer]
		var color=Color(col)*rng.randf_range(.78,1.05)
		polygon([corners[0]+d,corners[1]+d,corners[2]+d,corners[3]+d],color)
		for j in 4:
			var k=(j+1)%4
			polygon([corners[j],corners[k],corners[k]+d,corners[j]+d],color*.85)

func lantern(p,s):
	lathe(p+Vector3.UP*.38*s,.33*s,.08*s,.27*s,IRON,6)
	lathe(p-Vector3.UP*.32*s,.14*s,.27*s,.14*s,GOLD,6)
	for i in 6:
		var v=Vector3(cos(i*PI/3),0,sin(i*PI/3))
		beam(p+s*(v*.20-Vector3.UP*.27),p+s*(v*.265+Vector3.UP*.27),.022*s,IRON)
	lathe(p+Vector3.UP*.56*s,.055*s,.025*s,.16*s,GOLD,6)

func window(p):
	arch(p+Vector3.UP*.92,.66,.13,.16,DARK,11)
	for a in [-1,1]:
		box(p+Vector3(a*.73,0,.07),Vector3(.12,1.85,.16),DARK)
		for i in range(-4,5):
			var y=i*.38
			var x0=maxf(-.61,-.87-y)
			var x1=minf(.61,.87-y)
			if x1>x0:beam(p+Vector3(a*x0,y+x0,.09),p+Vector3(a*x1,y+x1,.09),.014,IRON)
	box(p+Vector3(0,0,.1),Vector3(.085,1.88,.12),IRON)
	box(p+Vector3(0,-1.,.04),Vector3(1.86,.18,.5),PALE)
	box(p+Vector3(0,-.87,.26),Vector3(1.44,.24,.28),OAK)
	for i in 15:
		var leaf=p+Vector3(rng.randf_range(-.71,.71),-.75,.31)
		lathe(leaf,.09,.04,rng.randf_range(.2,.48),MOSS,5)
		lathe(leaf+Vector3.UP*rng.randf_range(.08,.27),.07,.05,.11,["d48c45","ae5370","ffe8ca"][i%3],6)

func shop(ht):
	arch(Vector3(0,1.91,5.17),1.22,.39,.33,PALE)
	for a in [-1,1]:
		for i in 5:box(Vector3(a*1.445,.19+.38*i,5.29),Vector3(.43,.36,.48),PALE)
		window(Vector3(a*3.65,2.1,5.39))
		for y in [ht-.2,3.8]:box(Vector3(a*3.7,y,5.31),Vector3(4.65,.21,.26),DARK)
		for x in [2.28,5.06]:
			box(Vector3(a*x,(ht+1)*.5,5.33),Vector3(.18,ht-1,.27),OAK)
			for y in [1.32,3.75,ht-.24]:
				box(Vector3(a*x,y,5.35),Vector3(.22,.15,.29),IRON)
				lathe(Vector3(a*x,y,5.52),.04,.04,.055,GOLD,6,Vector3.BACK)
		for x in [1.6,4.7]:beam(Vector3(a*x,3.86,5.38),Vector3(a*(x+1.1),ht-.2,5.38),.11,OAK)
		if ht>6:window(Vector3(a*3.65,5.06,5.39))
		# Stepped overlapping slate courses and staggered end joints.
		for j in 12:
			var x=(j+.5)*.54
			for i in 17:
				box(Vector3(a*x,ht+2.56-x*.388,(i-8)*.68),Vector3(.65,.105,.664),[SLATE,"485468","344058"][rng.randi()%3],-a*.32)
			box(Vector3(a*x*.955,ht+1.14-x*.19,5.01),Vector3(.53,maxf(.12,2.25-x*.37),.24),OAK)
		box(Vector3(a*3.12,ht+1.22,5.85),Vector3(7,.25,.24),DARK,-a*.37)
		box(Vector3(a*6.28,ht+.03,0),Vector3(.29,.26,11.8),DARK)
		for i in 5:box(Vector3(a*3.8,ht+1.25+i*.42,-2),Vector3(.83,.4,.85),PALE)
		box(Vector3(a*3.8,ht+3.3,-2),Vector3(1,.21,1),DARK)
	for a in [-1,1]:
		for z in [-4.7,-1.62,1.62,4.7]:
			box(Vector3(a*6.08,ht*.5,z),Vector3(.22,ht,.2),DARK)
		for y in [1.,ht-.28]:
			box(Vector3(a*6.09,y,0),Vector3(.23,.18,10),DARK)
		for z in [-3.15,0.,3.15]:
			box(Vector3(a*6.11,2.55,z),Vector3(.14,2.25,1.42),DARK)
			for k in [-1,1]:
				box(Vector3(a*6.2,2.55,z+k*.29),Vector3(.085,1.91,.488),"d59958")
			for y in [1.49,2.57,3.54]:
				box(Vector3(a*6.26,y,z),Vector3(.15,.093,1.44),IRON)
			box(Vector3(a*6.24,1.38,z),Vector3(.51,.21,1.72),PALE)
	box(Vector3(0,ht+2.57,0),Vector3(.34,.26,12),DARK)
	lantern(Vector3(0,2.65,4.48),.87)
	for x in [-1,1]:
		box(Vector3(x*1.6,4.27,5.54),Vector3(.055,.65,.065),IRON)
		beam(Vector3(x*1.6,4.58,5.15),Vector3(x*1.6,4.58,5.58),.047,GOLD)
	for i in 15:
		box(Vector3(i*.78-5.46,.006,0),Vector3(.764,.03,9.76),OAK)
	for x in [-4.7,-2.8,2.8,4.7]:
		box(Vector3(x,1.23,-3.35),Vector3(.14,2.46,.86),DARK)
	for y in [.24,.76]:
		box(Vector3(0,y,-.485),Vector3(3.35,.09,.075),DARK)

func lamp():
	for row in [[.12,.28,.26,.24],[.31,.24,.17,.16],[.58,.18,.108,.41],[2.67,.11,.17,.32],[2.9,.19,.16,.13]]:
		lathe(Vector3.UP*row[0],row[1],row[2],row[3],IRON,8)
	for y in [.25,.75,2.53,2.88]:lathe(Vector3.UP*y,.18,.18,.055,GOLD,8)
	lantern(Vector3.UP*3.35,1.13)

func fountain():
	for row in [[.13,2.73,2.7,.26],[.31,2.59,2.49,.12],[.67,2.58,2.62,.12],[1.1,.66,.44,.74],[1.53,.61,1.47,.24],[1.72,1.49,1.49,.14],[2.08,.44,.31,.64],[2.49,.36,.92,.19],[2.66,.94,.94,.16],[2.98,.38,.16,.58]]:
		lathe(Vector3.UP*row[0],row[1],row[2],row[3],PALE,16)
	for i in 16:
		var v=Vector3(sin(TAU*i/16),0,cos(TAU*i/16))
		box(v*2.47+Vector3.UP*.8,Vector3(.968,.17,.38),PALE,TAU*i/16,Vector3.UP)
		lathe(v*.48+Vector3.UP*1.14,.087,.07,.61,GOLD,7)
	lathe(Vector3.UP*3.31,.14,.28,.26,GOLD)
	lathe(Vector3.UP*3.62,.28,.01,.4,GOLD)

func depot():
	box(Vector3(0,2.32,8.99),Vector3(6.6,.18,.21),DARK)
	for x in [-3,-1,1,3]:
		for side in [-1,1]:
			if abs(x+side)<4:
				box(Vector3(x+.26*side,2.02,9.01),Vector3(.16,.84,.16),OAK,-side*.78)
		for y in [.25,2.22]:
			box(Vector3(x,y,9.22),Vector3(.25,.2,.26),IRON)
			lathe(Vector3(x,y,9.062),.045,.04,.09,GOLD,8,Vector3.BACK)
		box(Vector3(x,.13,9.22),Vector3(.37,.26,.4),PALE)
	for j in 10:box(Vector3(-3.15+j*.7,2.39,9.06),Vector3(.14,.14,2),OAK,-.13,Vector3.RIGHT)
	for j in 6:
		for i in 14:box(Vector3(-3.12+i*.48,2.69+j*.042,8.22+j*.327),Vector3(.471,.09,.42),SLATE,-.11,Vector3.RIGHT)
	for x in [-3,3]:
		lantern(Vector3(x,1.83,8.75),.68)
		beam(Vector3(x,2.26,8.75),Vector3(x,2.26,9.16),.045,IRON)
	for i in 7:lathe(Vector3(2.94,.45+i*.058,8.94),.22,.22,.052,"ae7040",12)
	lathe(Vector3(1,2.18,8.79),.145,.145,.12,GOLD,12,Vector3.BACK)

func mill():
	# Tangential blocks follow the taper of the limestone mill.
	for row in 23:
		var y=.175+row*.346
		var radius=3.5-y*.1575
		for i in 32:
			var a=(i+.5*(row%2))*TAU/32
			var v=Vector3(sin(a),0,cos(a))
			box(v*(radius-.022)+Vector3.UP*y,Vector3(radius*.193,.334,.15),["92806c","ae9c80","a59480","998976"][rng.randi()%4],a,Vector3.UP)

	lathe(Vector3.UP*9.39,2.93,.11,3.1,SLATE,16)
	for j in 6:lathe(Vector3.UP*(7.96+j*.45),2.95-j*.416,2.59-j*.416,.45,SLATE,16)
	for y in [.27,3.7,7.86]:
		var radius=3.65-y*.157
		lathe(Vector3.UP*y,radius,radius,.23,DARK,12)
	lathe(Vector3.UP*11.16,.19,.026,.64,GOLD,8)
	arch(Vector3(0,1.64,3.16),.78,.29,.32,PALE)
	for x in [-1,1]:
		for i in 5:box(Vector3(.9*x,.17+i*.33,3.37),Vector3(.29,.31,.32),PALE)
	for i in 9:box(Vector3((i-4)*.16,.96,3.45),Vector3(.15,1.92,.1),OAK)
	for y in [.45,1.45]:box(Vector3(0,y,3.54),Vector3(1.54,.12,.08),IRON)
	for i in 12:
		var v=Vector3(sin(i*PI/6),0,cos(i*PI/6))
		if i%2==1:
			box(v*2.71+Vector3.UP*5.45,Vector3(.87,1.65,.21),DARK,i*PI/6,Vector3.UP)
			box(v*2.83+Vector3.UP*5.45,Vector3(.61,1.3,.069),"ffb551",i*PI/6,Vector3.UP)
		box(v*2.93+Vector3.UP*7.53,Vector3(.18,.7,.82),OAK,i*PI/6,Vector3.UP)

func sail():
	box(Vector3(0,2.27,0),Vector3(.19,4.52,.23),DARK)
	for x in [-.42,.42]:
		box(Vector3(x,2.83,0),Vector3(.08,3.44,.12),OAK)
	for k in 10:box(Vector3(0,1.15+k*.37,.03),Vector3(1.06,.076,.12),OAK)
	for y in [.46,1.12,4.38]:box(Vector3(0,y,.025),Vector3(.22,.12,.27),GOLD)
	lathe(Vector3(0,0,.17),.36,.3,.35,IRON,12,Vector3.BACK)

static func add(parent,kind,pos=Vector3.ZERO,variant=0.):
	var key=kind+str(variant)
	if not cache.has(key):
		var builder=new()
		if kind in ["shop","torso","sleeve"]:builder.call(kind,variant)
		else:builder.call(kind)
		cache[key]=builder.st.commit()
	if not finish:
		finish=ShaderMaterial.new()
		finish.shader=preload("res://world/craft.gdshader")
	var item=MeshInstance3D.new()
	item.mesh=cache[key]
	item.material_override=finish
	item.position=pos
	item.visibility_range_end=49. if kind in ["planter","barrel","meadow"] else 105.
	item.visibility_range_end_margin=7.
	parent.add_child(item)
	return item

func fir():
	for j in 6:
		var y=1.28+j*.78
		var r=2.2-j*.27
		lathe(Vector3.UP*(y+.93),r*.87,.035,2.54,["203c35","32513c","386044"][j%3],10)
		for k in 9:
			var v=Vector3(sin(k*TAU/9+j),0,cos(k*TAU/9+j))
			lathe(v*r*.64+Vector3.UP*(y+.21+rng.randf_range(-.21,.2)),r*.39,.04,1.38,"31543f" if k%2 else "426046",6,Vector3.UP-v*.69)

func cabin():
	for y in range(1,14):
		box(Vector3(0,y*.29,3.56),Vector3(7.23,.27,.15),OAK)
	for a in [-1,1]:
		for x in [1.,3.34]:box(Vector3(a*x,2.,3.73),Vector3(.19,4,.22),DARK)
		window(Vector3(2.16*a,2.03,3.76))
		box(Vector3(2.16*a,2.03,3.77),Vector3(1.24,1.8,.07),"efab61")
		box(Vector3(a*2.,5.,0),Vector3(4.74,.22,8.2),SLATE,-a*.52)
		for i in 6:box(Vector3(a*(i+.5)*.57,4.95-i*.15,3.61),Vector3(.54,1.9-i*.3,.16),OAK)
	box(Vector3(0,1.23,3.69),Vector3(1.82,2.46,.24),DARK)
	for i in 8:box(Vector3((i-3.5)*.19,1.16,3.84),Vector3(.18,2.28,.1),OAK)

func torso(outfit):
	var skin=["bc805e","d99a6e","996242"][outfit%3]
	var cloth=["ab522b","305068","c48b37","5a694b","865467","6d574a"][outfit%6]
	var hair=["392921","583629","753c21","382a25","815a3d","474443"][outfit%6]
	lathe(Vector3.UP*1.04,.21,.258,.49,cloth)
	lathe(Vector3.UP*1.31,.26,.136,.11,cloth)
	lathe(Vector3.UP*1.385,.106,.091,.18,skin)
	lathe(Vector3.UP*1.53,.125,.17,.22,skin)
	lathe(Vector3.UP*1.68,.17,.124,.105,hair)
	lathe(Vector3(0,1.58,-.06),.164,.188,.18,hair)
	for s in [-1,1]:
		lathe(Vector3(s*.159,1.537,0),.035,.037,.082,skin,8)
		lathe(Vector3(s*.062,1.562,.145),.024,.018,.02,"eed4af",8,Vector3.BACK)
		lathe(Vector3(s*.062,1.562,.158),.011,.011,.008,IRON,9,Vector3.BACK)
		box(Vector3(s*.063,1.60,.14),Vector3(.069,.018,.02),hair,s*.13)
		box(Vector3(s*.139,1.213,.185),Vector3(.054,.29,.043),DARK,-s*.145)
		lathe(Vector3(s*.134,1.217,.211),.017,.017,.024,GOLD,8,Vector3.BACK)
	lathe(Vector3(0,1.524,.158),.037,.013,.081,skin,6)
	if outfit%3!=1:
		lathe(Vector3(0,1.425,.052),.077,.151,.124,hair)
		for s in [-1,1]:box(Vector3(.041*s,1.472,.181),Vector3(.097,.03,.021),hair,-s*.22)
	else:box(Vector3(0,1.468,.136),Vector3(.084,.014,.023),"7d453b")
	lathe(Vector3.UP*1.673,.215,.223,.061,DARK)
	lathe(Vector3.UP*1.744,.23,.13,.112,cloth)
	lathe(Vector3.UP*1.813,.13,.025,.042,cloth)
	lathe(Vector3.UP*.805,.257,.213,.38,DARK)
	box(Vector3(0,1.057,.219),Vector3(.305,.264,.041),OAK)
	lathe(Vector3.UP*.905,.241,.248,.085,"312526")
	box(Vector3(0,.91,.257),Vector3(.119,.077,.023),GOLD)
	box(Vector3(0,.91,.272),Vector3(.074,.042,.016),DARK)
	box(Vector3(.233,.823,.096),Vector3(.14,.164,.114),OAK)

func boot():
	lathe(Vector3(0,-.18,0),.096,.113,.405,"4a4240",9)
	lathe(Vector3(0,-.51,0),.079,.096,.32,DARK,9)
	lathe(Vector3(0,-.395,0),.107,.11,.07,OAK,9)
	box(Vector3(0,-.688,.044),Vector3(.173,.118,.292),DARK)
	box(Vector3(0,-.749,.044),Vector3(.185,.043,.31),"281e1a")

func sleeve(outfit):
	var cloth=["ab522b","305068","c48b37","5a694b","865467","6d574a"][outfit%6]
	lathe(Vector3(0,-.109,0),.078,.102,.31,cloth,10)
	lathe(Vector3(0,-.247,0),.098,.097,.083,PALE,10)
	beam(Vector3(0,-.26,0),Vector3(0,-.426,.136),.074,"b57b57")
	lathe(Vector3(0,-.41,.138),.084,.086,.129,OAK,9)

func meadow():
	for i in 58:
		var v=Vector3(rng.randf_range(-1,1),0,rng.randf_range(-1,1))
		var h=rng.randf_range(.15,.43)
		lathe(v+Vector3.UP*h*.41,.05,.004,h,[MOSS,"708046","989449"][i%3],4,Vector3.UP+v*.45)
		if i%6==0:lathe(v+Vector3.UP*h*.92,.038,.06,.062,"edc47b" if i%4 else "ead9b6",6)

func ridge():
	for i in 23:
		var width=rng.randf_range(24,56)
		var h=rng.randf_range(21,51)
		var p=Vector3(i*12-132,0,rng.randf_range(-18,10))
		lathe(p+Vector3.UP*h*.41,width,.83,h*.84,"696c77",8)
		if h>37:lathe(p+Vector3.UP*h*.78,width*.18,.26,h*.18,"b6bfca",8)

func barrel():
	lathe(Vector3.UP*.28,.33,.41,.54,OAK,14)
	lathe(Vector3.UP*.81,.41,.33,.53,OAK,14)
	for y in [.12,.42,.68,.98]:
		var radius=.427-abs(.54-y)*.15
		lathe(Vector3.UP*y,radius,radius,.06,IRON,14)
	for i in 14:
		var v=Vector3(sin(TAU*i/14),0,cos(TAU*i/14))
		beam(v*.33+Vector3.UP*.03,v*.41+Vector3.UP*.54,.008,DARK)
		beam(v*.41+Vector3.UP*.54,v*.33+Vector3.UP*1.04,.008,DARK)

func planter():
	lathe(Vector3.UP*.29,.21,.38,.53,OAK,12)
	lathe(Vector3.UP*.56,.393,.393,.076,IRON,12)
	for i in 17:
		var v=Vector3(sin(TAU*i/17),0,cos(TAU*i/17))
		var y=rng.randf_range(.66,1.04)
		var stem=v*rng.randf_range(.1,.38)+Vector3.UP*y
		beam(Vector3.UP*.5,stem,.024,MOSS)
		lathe(stem,.079,.063,.099,["cb4b48","f6c361","a7538c"][i%3],7)
