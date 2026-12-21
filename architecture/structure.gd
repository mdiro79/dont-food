extends RefCounted

# Coordinates in metres. Drawing Y is world Z. Forces below are kN.
const HEIGHT = 3.2
const LIMIT = 600
const KINDS = ["Wall","Door","Window","Post","Beam","Deck","Roof","Stair","Measure"]
var lines = []
var soil = {}
var damage = {}
var removed = {}
var footing = true
var live_load = 1.5
var supply = 4500
var committed = false
var built = 0
var spoil = 0
var budget = 0
var errors = []
var peak = 0.0

func cell(v):
	return Vector2i(floori(v.x),floori(v.y))

func item(kind,a,b,level=0,width=0.28):
	return {"kind":kind,"a":a,"b":b,"level":level,"width":width}

func example():
	lines.clear()
	for l in [0]:
		var p = [Vector2(-4,-3),Vector2(4,-3),Vector2(4,3),Vector2(-4,3)]
		for i in 4:
			lines.append(item(["Wall","Window","Door","Window"][i],p[i],p[(i+1)%4],l))
		lines.append(item("Wall",Vector2(0,-3),Vector2(0,1),l))
		lines.append(item("Roof",p[0],p[2],l))

func part(kind,center,size,yaw,level,rank,probes,src):
	var volume=size.x*size.y*size.z
	var timber=kind in ["Beam","Deck","Roof"]
	return {"kind":kind,"at":center,"size":size,"yaw":yaw,"rank":level*5+rank,
		"probes":probes,"src":src,"cost":ceili(volume*(36 if timber else 23)+2),
		"load":volume*(5.2 if timber else 21.0),"ratio":0.0}

func compile():
	errors.clear()
	var parts=[]
	budget=0
	for i in lines.size():
		var e=lines[i]
		var a=e.a
		var b=e.b
		var k=e.kind
		var l=e.level
		var w=e.width
		var h=l*HEIGHT
		var length=a.distance_to(b)
		var rot=-(b-a).angle()
		if k=="Measure": continue
		for other in lines.slice(0,i):
			if l!=other.level or other.kind=="Measure":continue
			if (a==other.a and b==other.b) or (a==other.b and b==other.a):
				if (k in ["Deck","Roof"])==(other.kind in ["Deck","Roof"]):
					errors.append("Duplicate geometry")
		if k=="Roof" and lines.any(func(q):return q.level>l and q.kind!="Measure"):
			errors.append("Roof must be on the top level")
		if max(abs(a.x),abs(b.x),abs(a.y),abs(b.y))>9 or (length<.25 and k!="Post"):
			errors.append("Outside site or too short")
			continue
		if k in ["Deck","Roof"]:
			var rect=Rect2(a,b-a).abs()
			if min(rect.size.x,rect.size.y)<.5:
				errors.append("Deck needs two dimensions")
				continue
			# One-way joists span the shorter side.
			var dir=Vector2.RIGHT if rect.size.x<=rect.size.y else Vector2.DOWN
			var span=rect.size.dot(dir)
			var wide=rect.size.dot(dir.abs().orthogonal().abs())
			var count=ceili(wide)
			for j in count:
				var p=rect.get_center()+dir.orthogonal()*wide*((j+.5)/count-.5)
				var d=dir*span*.5
				parts.append(part(k,Vector3(p.x,h+3.1,p.y),Vector3(span,.20 if k=="Deck" else .25,wide/count),-dir.angle(),l,4,[p-d,p+d],i))
		elif k=="Stair":
			# Eighteen masonry risers. A separate clear opening is needed in the deck.
			if length<4.86 or length>7.2:
				errors.append("Stair run must be 4.86 to 7.20 m")
				continue
			for j in 18:
				var v=a.lerp(b,(j+.5)/18.)
				var rise=HEIGHT*(j+1)/18.
				if l==0 and footing:
					parts.append(part("Base",Vector3(v.x,-.14,v.y),Vector3(length/18.,.32,1.52),rot,l,0,[v],i))
				parts.append(part(k,Vector3(v.x,h+rise*.5,v.y),Vector3(length/18.,rise,1.14),rot,l,1,[v],i))
		elif k=="Beam":
			parts.append(part(k,Vector3((a.x+b.x)/2,h+2.86,(a.y+b.y)/2),Vector3(length,.28,w),rot,l,3,[a,b],i))
		else:
			var runs=[[a,b]]
			var gap=1.2 if k=="Door" else 1.6
			if k in ["Door","Window"]:
				if length<gap+.6:
					errors.append("Opening needs 0.30 m jambs")
					continue
				var half=(b-a).normalized()*gap*.5
				var mid=(a+b)*.5
				runs=[[a,mid-half],[mid+half,b]]
				parts.append(part("Lintel",Vector3(mid.x,h+2.65,mid.y),Vector3(gap,.7,w),rot,l,2,[mid-half,mid+half],i))
				if k=="Window":
					parts.append(part("Sill",Vector3(mid.x,h+.48,mid.y),Vector3(gap,.96,w),rot,l,2,[mid-half,mid+half],i))
			for run in runs:
				var n=1 if k=="Post" else ceili(run[0].distance_to(run[1]))
				var width=w if k=="Post" else run[0].distance_to(run[1])/n
				for j in n:
					var v=run[0].lerp(run[1],(j+.5)/n)
					if footing and l==0:
						parts.append(part("Base",Vector3(v.x,-.14,v.y),Vector3(width,.32,w+.38),rot,l,0,[v],i))
					parts.append(part("Post" if k=="Post" else "Wall",Vector3(v.x,h+1.5,v.y),Vector3(width,3,w),rot,l,1,[v],i))
		if parts.size()>LIMIT:
			errors.append("600 piece limit")
			return []
	# Persist damage by deterministic part index, even for equal construction ranks.
	for i in parts.size():parts[i].serial=i
	parts.sort_custom(func(a,b):return a.rank<b.rank or (a.rank==b.rank and a.serial<b.serial))
	for i in parts.size():
		parts[i].id=i
		budget+=parts[i].cost
	return parts

func contains(p,v):
	var local=(v-Vector2(p.at.x,p.at.z)).rotated(p.yaw)
	return abs(local.x)<=p.size.x*.5+.035 and abs(local.y)<=p.size.z*.5+.035

func supports(top,bottom):
	var r=top.rank%5
	if bottom.kind=="Stair":return false
	var diff=top.rank-bottom.rank
	if r==1: return diff==1 if top.rank==1 else diff in [2,3,4,5] and bottom.kind!="Sill"
	if r==2: return diff==1
	if r==3: return diff in [1,2] and bottom.kind!="Sill"
	if r==4: return diff in [1,2,3] and bottom.kind!="Sill"
	return false

func analyse(parts):
	# Acyclic, downward load paths. Remove failed members and re-evaluate next tick.
	var failures={}
	var forces={}
	peak=0.0
	for i in range(parts.size()-1,-1,-1):
		var p=parts[i]
		if removed.has(i): continue
		var force=p.load+forces.get(i,0.0)
		var span=p.size.x
		var area=span*p.size.z
		var remaining=maxf(.01,1.0-damage.get(i,0.0))
		var capacity=area*1800.0*remaining
		var ground=p.rank==0 or (p.rank==1 and not footing)
		var reason="Compression"
		if p.kind in ["Post","Wall"]:
			var thin=min(p.size.z,p.size.x)
			var inertia=area*thin*thin/12.
			var buckling=PI*PI*2200000.0*inertia*remaining*remaining/pow(1.5*p.size.y,2)
			if buckling<capacity:
				capacity=buckling
				reason="Buckling"
		if p.kind=="Deck": force+=area*live_load
		if p.kind=="Roof": force+=area*.85
		if p.probes.size()==2:
			# UDL moment wL²/8 versus bending strength × section modulus.
			var strength=8500.0 if p.kind in ["Beam","Deck","Roof"] else 650.0
			capacity=8.0*strength*p.size.z*p.size.y*p.size.y*remaining/6.0/span
			reason="Bending"
		if ground:
			var c=cell(p.probes[0])
			var depth=-soil.get(c,0)*.35
			var factor=1.0
			for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				factor-=.12*maxf(0,-soil.get(c+d,0)-1)
			var bearing=area*145.0*maxf(.14,factor)*remaining
			if bearing<capacity:
				capacity=bearing
				reason="Bearing"
			if depth>.30: failures[i]="Undermined"
		else:
			for v in p.probes:
				var contacts=[]
				for j in range(i-1,-1,-1):
					if removed.has(j): continue
					var q=parts[j]
					if supports(p,q) and contains(q,v):
						contacts.append(j)
						if p.rank%5==1 or q.kind=="Beam": break
				if contacts.is_empty():
					failures[i]="No support"
				else:
					for j in contacts:
						forces[j]=forces.get(j,0.0)+force/p.probes.size()/contacts.size()
		p.force=force
		p.capacity=capacity
		p.ratio=force/capacity
		if p.ratio>1.0: failures[i]=reason
		if damage.get(i,0.0)>=1.0: failures[i]="Fracture"
		if failures.has(i): p.ratio=maxf(p.ratio,1.01)
		peak=maxf(peak,p.ratio)
	return failures

func approve():
	if committed: return false
	var parts=compile()
	if parts.is_empty() or not errors.is_empty() or budget>supply: return false
	supply-=budget
	committed=true
	return true

func dig(c,fill):
	if abs(c.x+.5)>10 or abs(c.y+.5)>10: return false
	var h=soil.get(c,0)
	if fill and (spoil<=0 or h>=0): return false
	if not fill and h<=-8: return false
	soil[c]=h+(1 if fill else -1)
	spoil+=-1 if fill else 1
	return true

func settle():
	# One 0.35 m parcel per unstable interface. Conserve total soil.
	var changed={}
	for c in soil.keys():
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var q=c+d
			if max(abs(q.x+.5),abs(q.y+.5))>10: continue
			if (soil.get(q,0)-soil[c])*.35>tan(deg_to_rad(36.0))+.20:
				soil[q]=soil.get(q,0)-1
				soil[c]+=1
				changed[c]=true
				changed[q]=true
	return changed.keys()
