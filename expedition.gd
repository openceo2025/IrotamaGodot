extends RefCounted
## フロアテーマと地形の生成。戦闘、ドロップ、描画の乱数を流用しない。
const DEEP := ["洞穴","洞窟","空域洞窟","赤い洞窟","苔の洞窟"]
const ZONES := [[2,"平原"],[4,"森"],[6,"洞穴"],[8,"雪"],[10,"谷"],[12,"砂漠"],
	[15,"遺跡"],[19,"洞窟"],[21,"海底洞窟"],[22,"ジャングル"],[25,"火山"],
	[28,"苔の洞窟"],[30,"金鉱脈"],[36,"宝石の洞窟"]]
# 例外は指定されるまで登録しない。階設定はダンジョン設定を上書きする。
# {id: {"obscured":true, "fixed_seed":int, "floors":{3:{"obscured":false,"fixed_seed":int}}}}
const RULES := {}
const CASTLE_GATE := Vector2i(2,2)

static func rules(dungeon_id: String, floor_number: int, definitions: Dictionary = RULES) -> Dictionary:
	var all_rules: Dictionary = definitions.get(dungeon_id,{})
	var result: Dictionary = all_rules.duplicate()
	result.erase("floors")
	result.merge(all_rules.get("floors",{}).get(floor_number,{}),true)
	return result

static func biome_at(floor_number: int, run_seed: int) -> String:
	for row in ZONES:
		if floor_number <= row[0]: return row[1]
	var generator := RandomNumberGenerator.new()
	generator.seed = run_seed ^ 0x35701e8
	var idx := -1
	for i in 1 + floori((clampi(floor_number,37,99)-37)/3.0):
		var pick := generator.randi_range(0,DEEP.size() - (2 if idx >= 0 else 1))
		if idx >= 0 and pick >= idx: pick += 1
		idx = pick
	return DEEP[idx]

static func split_rooms(gen: RandomNumberGenerator, size: Vector2i) -> Array:
	var leaves := [Rect2i(Vector2i.ONE,size - Vector2i(2,2))]
	var target := gen.randi_range(5,9)
	while leaves.size() < target:
		var choices := []
		for i in leaves.size():
			var r: Rect2i = leaves[i]
			if r.size.x >= 16 or r.size.y >= 14: choices.append(i)
		if choices.is_empty(): break
		# Split a larger leaf first, breaking ties with this floor's RNG.
		var slot: int = choices[gen.randi_range(0,choices.size()-1)]
		var alternative: int = choices[gen.randi_range(0,choices.size()-1)]
		if leaves[alternative].get_area() > leaves[slot].get_area(): slot = alternative
		var r: Rect2i = leaves.pop_at(slot)
		var vertical := r.size.y < 14 or (r.size.x >= 16 and
			(r.size.x > r.size.y * 1.55 or (r.size.x > r.size.y * .85 and gen.randf() < .5)))
		var n: int = r.size.x if vertical else r.size.y
		var minimum := 8 if vertical else 7
		var k := gen.randi_range(maxi(minimum,floori(n*.33)), mini(n-minimum,ceili(n*.67)))
		if vertical:
			leaves.append(Rect2i(r.position,Vector2i(k,r.size.y)))
			leaves.append(Rect2i(r.position+Vector2i(k,0),Vector2i(n-k,r.size.y)))
		else:
			leaves.append(Rect2i(r.position,Vector2i(r.size.x,k)))
			leaves.append(Rect2i(r.position+Vector2i(0,k),Vector2i(r.size.x,n-k)))
	return leaves

static func carve(g, gen: RandomNumberGenerator) -> Array:
	var centers := []
	var groups := []
	for leaf: Rect2i in split_rooms(gen,g.SIZE):
		var w := gen.randi_range(4,mini(12,leaf.size.x-2))
		var h := gen.randi_range(4,mini(9,leaf.size.y-2))
		var ox := gen.randi_range(leaf.position.x+1,leaf.end.x-w-1)
		var oy := gen.randi_range(leaf.position.y+1,leaf.end.y-h-1)
		var cut := gen.randi_range(0,3) if gen.randf() < .65 else -1
		var notch_w := gen.randi_range(1,maxi(1,floori(w*.33)))
		var notch_h := gen.randi_range(1,maxi(1,floori(h*.33)))
		var cells := []
		for x in w:
			for y in h:
				if cut >= 0 and (x if cut%2==0 else w-1-x)<notch_w and (y if cut<2 else h-1-y)<notch_h: continue
				var cell := Vector2i(ox+x,oy+y)
				g.s.walk[cell] = true
				g.s.rooms[cell] = groups.size()
				cells.append(cell)
		groups.append(cells)
		centers.append(Vector2i(ox+floori(w*.5),oy+floori(h*.5)))
	# Minimum spanning corridors + occasional extra loops; every room keeps a cardinal path.
	var linked := [gen.randi_range(0,centers.size()-1)]
	while linked.size() < centers.size():
		var best := INF
		var a := -1
		var b := -1
		for u in linked:
			for v in centers.size():
				if v in linked: continue
				var gap: float = Vector2(centers[u]).distance_squared_to(Vector2(centers[v])) + gen.randf()*25.0
				if gap < best:
					best = gap
					a = u
					b = v
		g.tunnel(centers[a],centers[b],gen.randf()<.5)
		linked.append(b)
	if gen.randf()<.65:
		var a := gen.randi_range(0,centers.size()-1)
		var b := (a+gen.randi_range(1,centers.size()-1))%centers.size()
		g.tunnel(centers[a],centers[b],gen.randf()<.5)
	return groups

static func choose_entrance_and_stairs(g, groups: Array, gen: RandomNumberGenerator):
	var i := gen.randi_range(0,groups.size()-1)
	var floor_cells: Array = groups[i]
	g.s.pos = floor_cells[gen.randi_range(0,floor_cells.size()-1)]
	var other := []
	for n in groups.size():
		if n == i: continue
		for cell in groups[n]:
			if g.distance(cell,g.s.pos)>=8: other.append(cell)
	if other.is_empty():
		other = groups[(i+1)%groups.size()]
	g.s.stairs = other[gen.randi_range(0,other.size()-1)]

static func build_field(s: Dictionary):
	s.area = "field"
	s.floor = 0
	s.biome = "平原"
	s.obscured = false
	s.pos = Vector2i(2,7)
	s.face = Vector2i.UP
	s.stairs = Vector2i(7,2)
	s.rooms = {}
	s.walk = {}
	s.water = {}
	s.enemies = []
	s.items = {}
	s.traps = {}
	s.npcs = []
	s.allies = []
	s.scent = []
	s.scent_step = 0
	s.floor_turns = 0
	s.explored = {}
	for x in 10:
		for y in 10:
			s.walk[Vector2i(x,y)] = true
			s.rooms[Vector2i(x,y)] = 0
