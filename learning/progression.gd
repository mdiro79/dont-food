extends RefCounted

const Def=preload("res://learning/knowledge_def.gd")
const BOOKS={
	"Site desk":"Materials","Joiner":"Joinery","Kiln":"Masonry",
	"Forge":"Metallurgy","Library":"Mechanics","Mill":"Rigging"
}
const LESSONS={
	"Materials":"Firing shaped clay makes brick.",
	"Joinery":"Cut a tenon to fit its mortise.",
	"Masonry":"Set a lintel above an opening.",
	"Metallurgy":"Grip hot iron with tongs.",
	"Mechanics":"A pulley redirects rope tension.",
	"Rigging":"Balance a suspended load with a counterweight."
}
const PLANS={
	"Cottage":[["Materials"],1,10],
	"Upper floors":[["Joinery","Masonry"],3,40],
	"Hoist":[["Rigging"],5,80]
}
const EXAMS={
	"Materials":["Which material fires into brick?","Clay","Timber",1],
	"Joinery":["Which joint fits a mortise?","Rivet","Tenon",2],
	"Masonry":["What spans the top of a doorway?","Lintel","Footing",1],
	"Metallurgy":["What tool grips hot iron?","Plane","Tongs",2],
	"Mechanics":["What changes the direction of a rope's pull?","Pulley","Axle alone",1],
	"Rigging":["What balances a crane load?","Roof tile","Counterweight",2]
}
var known={}
var solved={}
var drills={}
var capacity=0
var xp=0

func _init():
	assert(Def.valid(Def.TOPICS))

func read(place):
	var topic=BOOKS.get(place,"")
	if topic=="":return "No document"
	if known.has(topic):return "Already read"
	for dep in Def.TOPICS[topic]:
		if not known.has(dep):return "First study "+dep+" at "+BOOKS.find_key(dep)
	known[topic]=true
	return "Learned "+topic

func answer(topic,choice):
	if not known.has(topic) or solved.has(topic):return false
	if EXAMS[topic][3]!=choice:return false
	solved[topic]=true
	capacity+=1
	return true

func practice(topic):
	if not known.has(topic) or drills.get(topic,0)>=3:return false
	drills[topic]=drills.get(topic,0)+1
	xp+=10
	return true

func missing(plan):
	var rule=PLANS[plan]
	var reasons=[]
	for topic in rule[0]:
		if not known.has(topic):reasons.append("Study "+topic+" at "+BOOKS.find_key(topic))
	if capacity<rule[1]:reasons.append("Capacity %d/%d"%[capacity,rule[1]])
	if xp<rule[2]:reasons.append("XP %d/%d"%[xp,rule[2]])
	return reasons

func plan_for(lines):
	for line in lines:
		if line.level>0 or line.kind=="Stair":return "Upper floors"
	return "Cottage"

func snapshot():
	return {"known":known.keys(),"solved":solved.keys(),"drills":drills.duplicate()}

func restore(data):
	if not data is Dictionary or not data.get("known") is Array or not data.get("solved") is Array or not data.get("drills") is Dictionary:return false
	var fresh=get_script().new()
	for topic in data.known:
		if not Def.TOPICS.has(topic):return false
		fresh.read(BOOKS.find_key(topic))
		if not fresh.known.has(topic):return false
	for topic in data.solved:
		if not fresh.known.has(topic) or not fresh.answer(topic,EXAMS[topic][3]):return false
	for topic in data.drills:
		var n=data.drills[topic]
		if not n is int or n<1 or n>3 or not fresh.known.has(topic):return false
		for i in n:fresh.practice(topic)
	known=fresh.known
	solved=fresh.solved
	drills=fresh.drills
	capacity=fresh.capacity
	xp=fresh.xp
	return true
