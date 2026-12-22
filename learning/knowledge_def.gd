extends RefCounted

const TOPICS={
	"Materials":[],
	"Joinery":["Materials"],
	"Masonry":["Materials"],
	"Metallurgy":["Materials"],
	"Mechanics":["Joinery","Metallurgy"],
	"Rigging":["Mechanics","Masonry"]
}

static func valid(graph):
	var done={}
	for id in graph:
		if typeof(id)!=TYPE_STRING or id.is_empty() or not graph[id] is Array:return false
		var seen={}
		for dep in graph[id]:
			if not graph.has(dep) or seen.has(dep):return false
			seen[dep]=true
	while done.size()<graph.size():
		var before=done.size()
		for id in graph:
			if graph[id].all(func(d):return done.has(d)):done[id]=true
		if before==done.size():return false
	return true
