extends SceneTree
const Model=preload("res://architecture/structure.gd")
func _initialize():
	var m=Model.new()
	m.example()
	var parts=m.compile()
	assert(parts.size()==77)
	assert(m.analyse(parts).is_empty())
	var balance=m.supply
	assert(m.approve() and not m.approve())
	assert(m.supply==balance-m.budget)
	var hole=Vector2i(-4,2)
	assert(m.dig(hole,false))
	var failures=m.analyse(parts)
	assert("Undermined" in failures.values())
	for i in failures:m.removed[i]=true
	assert("No support" in m.analyse(parts).values())
	for j in 5:m.dig(hole,false)
	assert(m.settle().size()>0)
	var volume=m.spoil
	for level in m.soil.values():volume+=level
	assert(volume==0)
	m=Model.new()
	m.lines=[m.item("Wall",Vector2(-1,0),Vector2(1,0),1)]
	assert(not m.analyse(m.compile()).is_empty())
	m.lines=[m.item("Wall",Vector2(-8,-8),Vector2(8,-8)),m.item("Wall",Vector2(-8,8),Vector2(8,8)),m.item("Deck",Vector2(-8,-8),Vector2(8,8))]
	m.live_load=6.
	assert("Bending" in m.analyse(m.compile()).values())
	m.lines=[m.item("Wall",Vector2.ZERO,Vector2.ZERO)]
	assert(not m.approve())
	m.example()
	m.supply=1
	assert(not m.approve() and m.supply==1)
	print("PASS: bearing, collapse chain, volume, span, budget, replay")
	quit()
