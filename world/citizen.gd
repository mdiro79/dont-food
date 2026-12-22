extends RefCounted

const NAMES=["Ada","Bran","Cora","Dorian","Edda","Felix","Greta","Hugo","Iris","Jon","Kira","Leon","Mara","Nils","Orla","Pavel","Quin","Rosa","Silas","Tess","Una","Vera","Will","Xenia","Yuri","Zara","Otto","Emil","Nora","Bea"]
const JOBS=["Trader","Smith","Carpenter","Mason","Porter","Innkeeper","Builder","Scholar","Clerk","Healer","Groom","Guard"]
var id
var title
var role
var work
var home
var pos
var route=PackedVector2Array()
var destination=""
var purpose=""
var hunger=0.
var fatigue=0.
var trust=0
var memory=[]
var next_choice=0
var next_work=0
var partner=""
var cart
var wheels=[]
var appointment=""
var blocked_until=0
var carried=""
var social=0.
var gait=0.
var facing=0.
var avatar
var parcel
var legs=[]
var tool
var last_help=-1
var last_gossip=0
var earnings=0
var sent_day=-1

func setup(i,map):
	id=i
	title=NAMES[i]
	role=JOBS[i%12]
	work=map.NAMES[i%12]
	home=map.NAMES[(i*5+5)%12]
	pos=map.towns[home]+Vector3(i%3-1,0,0)
	hunger=(i*13)%70
	fatigue=i%20
	social=(i*19)%72
	avatar=map.node(map,Vector3.ZERO)
	var cloth=["844930","486060","936735","45516a","5b3547","484136"][i%6]
	map.shape(avatar,Vector3(0,1.04,0),Vector3(.58,.8,.42),cloth,false,8,.78)
	map.shape(avatar,Vector3(0,1.6,0),Vector3(.35,.38,.34),"b7805d",false,9,.89)
	map.shape(avatar,Vector3(0,1.82,0),Vector3(.44,.16,.46),cloth,false,8,.7)
	for s in [-1,1]:
		var leg=map.node(avatar,Vector3(.14*s,.73,0))
		map.shape(leg,Vector3(0,-.35,0),Vector3(.18,.7,.21),"332f36")
		legs.append(leg)
		map.shape(avatar,Vector3(.31*s,1.04,0),Vector3(.14,.6,.18),cloth,false,6)
	parcel=map.shape(avatar,Vector3(0,1,.41),Vector3(.62,.44,.49),map.timber)
	tool=map.node(avatar,Vector3(.32,1.1,.2))
	map.shape(tool,Vector3(0,.27,0),Vector3(.06,.55,.06),map.timber)
	map.shape(tool,Vector3(0,.54,0),Vector3(.1,.14,.32),map.slate)
	if role=="Porter":
		cart=map.node(avatar,Vector3(0,0,-1.15))
		map.shape(cart,Vector3(0,.52,0),Vector3(1,.17,1.3),map.timber)
		for a in [-1,1]:
			var wheel=map.shape(cart,Vector3(.54*a,.4,0),Vector3(.78,.15,.78),map.slate,false,12)
			wheel.rotation.z=PI/2
			wheels.append(wheel)
			map.shape(cart,Vector3(.45*a,.72,0),Vector3(.14,.35,1.3),map.timber)
			map.shape(cart,Vector3(.35*a,.72,.9),Vector3(.09,.12,.87),map.timber)
		parcel.reparent(cart,false)
		parcel.position=Vector3(0,.8,0)
	avatar.position=pos

func remember(fact):
	if memory.has(fact):memory.erase(fact)
	memory.push_front(fact)
	if memory.size()>5:memory.pop_back()

func choose(city,now):
	var hour=(now%1440)/60.
	var danger=city.weather=="Storm"
	var hungry=hunger>72
	var off=hour<6+id%3 or hour>=18+id%4
	# Critical needs take priority over promises. Unfinished errands survive a break.
	var goals=[[10,work,"Working"],[12 if off else 0,home,"Resting"],
		[95 if hungry else 0,"Tavern","Eating"],
		[90 if fatigue>85 else 0,home,"Resting"],
		[80 if danger and role!="Guard" else 0,"Chapel","Sheltering"],
		[60 if social>78 else 0,"Market","Talking"]]
	if appointment!="":goals.append([73,appointment,"On request"])
	if role=="Groom" and not off and sent_day!=int(now/1440) and carried=="":
		goals.append([55,"Mill","Fetching grain"])
	if role=="Guard":
		var patrol=["Castle","Market","Warehouse","Town Hall"]
		if not city.gate_closed:patrol.append("North gate")
		goals.append([33,patrol[int(now/45+id)%patrol.size()],"Patrolling"])
	if role=="Healer":
		var patient=null
		for other in city.residents:
			if other!=self and other.fatigue>82 and (patient==null or other.fatigue>patient.fatigue):patient=other
		if patient and patient.destination!="":
			partner=patient.title
			goals.append([74,patient.destination,"Treating "+partner])
	if carried!="":goals.append([68,"Warehouse","Delivering "+carried])
	elif role in ["Porter","Builder"] and not off:
		var low="Kiln" if city.stock.Kiln<=city.stock.Joiner else "Joiner"
		if city.output[low]==0:low="Joiner" if low=="Kiln" else "Kiln"
		if city.output[low]>0:goals.append([50,low,"Collecting"])
	if now<blocked_until:goals=[[100,"Tavern","Waiting"]]
	goals.sort_custom(func(a,b):return a[0]>b[0])
	var goal=goals[0]
	if city.gate_closed and pos.z< -149:
		goal=[100,"Mill","Waiting for gate"]
	elif goal[1] in ["North gate","Mill"] and city.gate_closed:
		remember("The north gate is closed")
		goal=[100,"Town Hall","Reporting"]
		blocked_until=now+15
	purpose=goal[2]
	next_choice=now+5+id%4
	if destination==goal[1]:return
	destination=goal[1]
	var target=city.towns[destination]
	var a=Vector2i(roundi(pos.x),roundi(pos.z))
	if city.gate_closed and a.y== -150:a.y= -151
	var b=Vector2i(target.x+id%5-2,target.z)
	if destination in city.NAMES and purpose not in ["Patrolling","Talking"]:
		b.y+=(-1 if target.z< -55 else 1)*(4+int(id/5)%2)
	route=city.grid.get_point_path(a,b)
	if route.is_empty() and a!=b:
		remember("Road to "+destination+" closed")
		blocked_until=now+25
		destination=""
		next_choice=now+1

func tick(city,now):
	hunger=minf(100,hunger+.17)
	fatigue=minf(100,fatigue+.11)
	social=minf(100,social+.13)
	if now>=next_choice:choose(city,now)
	if not route.is_empty() or destination=="":return
	if purpose=="Fetching grain":
		carried="Grain"
		sent_day=int(now/1440)
		next_choice=now+1
	if purpose=="Eating":hunger=maxf(0,hunger-8)
	if purpose=="Resting":fatigue=maxf(0,fatigue-3)
	if purpose=="Talking":social=0
	if purpose.begins_with("Treating"):
		var patient=city.residents[NAMES.find(partner)]
		if pos.distance_to(patient.pos)<5:
			patient.fatigue=maxf(0,patient.fatigue-45)
			patient.remember(title+" treated me")
			remember("Helped "+partner)
			next_choice=now+1
	if purpose=="On request":
		remember("Helped at "+destination)
		city.aid[destination]=now+120
		city.output[destination]=mini(12,city.output[destination]+2)
		city.tell(title+" delivered two extra batches to "+destination)
		appointment=""
		next_choice=now+1
	if now<next_work:return
	if purpose=="Working":
		earnings+=1
		if city.output.has(work):city.output[work]=mini(12,city.output[work]+1)
		next_work=now+(12 if city.aid.get(destination,0)>now else 25)
	elif purpose=="Collecting" and city.output[destination]>0:
		carried=destination
		city.output[carried]-=1
		next_choice=now+1
	elif carried!="" and destination=="Warehouse":
		if carried=="Grain":
			for person in city.residents:person.hunger=maxf(0,person.hunger-8)
		else:city.stock[carried]+=1
		remember("Delivered "+carried+" goods")
		carried=""
		next_choice=now+1

func advance(dt,player_pos):
	var moving=not route.is_empty()
	if moving:
		var distance=dt*(1.15+id%4*.11)
		while distance>0 and not route.is_empty():
			var p=Vector3(route[0].x,0,route[0].y)
			var d=p-pos
			if d.length()>.01:facing=atan2(d.x,d.z)
			pos=pos.move_toward(p,distance)
			distance-=d.length()
			if pos.is_equal_approx(p):route.remove_at(0)
		gait+=dt*8
		for wheel in wheels:wheel.rotate_object_local(Vector3.UP,dt*3.2)
	avatar.visible=pos.distance_squared_to(player_pos)<85*85
	if not avatar.visible:return
	avatar.position=pos
	avatar.rotation.y=facing
	parcel.visible=carried!=""
	tool.visible=not moving and purpose=="Working" and role in ["Carpenter","Smith","Mason"]
	if tool.visible:tool.rotation.x=.8+.75*sin(Time.get_ticks_msec()*.008)
	legs[0].rotation.x=.52*sin(gait) if moving else 0.
	legs[1].rotation.x=-legs[0].rotation.x

func snapshot():
	return [pos,hunger,fatigue,social,trust,memory,appointment,carried,last_help,earnings,next_work,sent_day]

func restore(data,city):
	if not data is Array or data.size()!=12 or not data[0] is Vector3:return
	if not data[0].is_finite() or not city.grid.is_in_bounds(roundi(data[0].x),roundi(data[0].z)):return
	if not data[5] is Array or (data[6]!="" and not city.towns.has(data[6])) or (data[7] not in ["","Grain"] and not city.stock.has(data[7])):return
	for i in [1,2,3,4,8,9,10,11]:
		if typeof(data[i]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(data[i]):return
	pos=data[0]
	hunger=data[1]
	fatigue=data[2]
	social=data[3]
	trust=data[4]
	memory=data[5].filter(func(f):return f is String)
	appointment=data[6]
	carried=data[7]
	last_help=data[8]
	earnings=data[9]
	next_work=data[10]
	sent_day=data[11]
