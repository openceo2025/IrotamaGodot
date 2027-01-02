extends SceneTree
## 新旧セーブ・確率・階層境界・同一乱数での反撃の一致を確認する。
const Run = preload("res://dungeon.gd")
const H = preload("res://hazards.gd")
const Items = preload("res://items.gd")
const Monsters = preload("res://monsters.gd")
var checks := 0
var failures := 0
var path := "user://hazards-%d.sav" % OS.get_process_id()

func check(ok: bool, label: String):
	checks += 1
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func room(depth := 5) -> Run:
	var g := Run.new()
	g.start(3)
	g.save_path = path
	g.spread = false
	var s := g.s
	s.floor = depth
	s.hp = 500
	s.max_hp = 500
	s.atk = 8
	for key in ["items","traps","hazards","walk","rooms","enemies","water"]: s[key].clear()
	for x in range(2,30):
		for y in range(2,14):
			var p := Vector2i(x,y)
			if x > 11 and x < 18:
				if y == 8: s.walk[p] = true
			else:
				s.walk[p] = true
				s.rooms[p] = int(x>=18)
	s.pos = Vector2i(7,8)
	s.face = Vector2i.RIGHT
	s.stairs = Vector2i(28,8)
	g.reset_exploration()
	return g

func place(g: Run, kind: String, offset := Vector2i.ZERO, uses := 2) -> Dictionary:
	var trap := {"kind":kind,"uses":uses,"visible":kind == H.STAIRS}
	g.s.hazards[g.s.pos + offset] = trap
	return trap

func generation():
	var found := {}
	var g := Run.new()
	g.start_field(1)
	check(g.s.hazards.is_empty(),"no traps outdoors")
	for depth in [1,4,5,36,37,60,61,150,151,300,301]:
		for trial in 14:
			g.s.seed = 1000*trial+depth
			g.s.floor = depth
			g.generate()
			var s := g.s
			check(H.valid(s),"valid generated traps %d" % depth)
			if depth > 300:
				check(s.hazards.is_empty(),"no hazards below 300")
				continue
			check(s.hazards.size()>=3 and s.hazards.size()<=5,"count")
			var eligible := [H.SPIN,H.GLUE,H.WARP]
			if depth>=5 and depth<=150: eligible.append(H.MEOW)
			if depth>=37 and depth<=60: eligible.append(H.STAIRS)
			for p in s.hazards:
				var t: Dictionary = s.hazards[p]
				check(t.kind in eligible and t.visible==(t.kind==H.STAIRS),"depth and initial visibility")
				check(t.uses==(-1 if t.kind==H.WARP else 1) if t.kind in [H.STAIRS,H.WARP] else t.uses>=2 and t.uses<=4,"initial durability")
				check(p!=s.pos and p!=s.stairs and s.rooms.has(p) and not s.items.has(p) and g.enemy_at(p).is_empty(),"empty room tile")
				for d in g.CARDINALS:
					check(not s.walk.has(p+d) or s.rooms.has(p+d),"not a doorway")
				found[t.kind] = true
	check(found.size()==5,"all five found")
	check(not H.room_floor(room().s,Vector2i(11,8)),"room side of entrance rejected")
	for kind in H.FLOORS:
		var band: Array = H.FLOORS[kind]
		check(H.available(kind,band[0]) and H.available(kind,band[1]) and not H.available(kind,band[0]-1) and not H.available(kind,band[1]+1),"inclusive "+kind)

func healing():
	var g := room()
	var s := g.s
	var changes := []
	g.hp_changed.connect(func(_a,n): changes.append(n))
	for pair in [[1,1],[2,1],[99,1],[100,2],[150,2],[151,3],[299,3],[300,5],[999,5]]:
		s.max_hp = pair[0]
		s.hp = 1
		s.regen = 99
		g.wait_turn()
		check(Run.natural_recovery(s.max_hp)==pair[1] and s.hp==mini(s.max_hp,1+pair[1]),"HP %d" % s.max_hp)
		s.hp = maxi(1,s.max_hp-1)
		g.wait_turn()
		check(s.hp==s.max_hp and changes.is_empty(),"silent heal and cap %d" % s.max_hp)
	g.change_hp(s,-10)
	g.change_hp(s,6)
	s.food = 0
	g.wait_turn()
	check(changes==[-10,6,-1] and s.hp==994,"damage and manual healing only")

func trap_odds():
	var g := room()
	var s := g.s
	var p: Vector2i = s.pos
	var hits := 0
	for trial in 1000:
		s.timed.clear()
		s.floor_turns = 0
		s.food = 999
		s.pos = p
		var t := place(g,H.MEOW,Vector2i.RIGHT)
		check(g.move(Vector2i.RIGHT,trial%2==0),"move over trap")
		if t.visible:
			hits += 1
			check(t.uses==1 and g.effect_left("weakened")==25,"only active traps wear out")
		else:
			check(t.uses==2 and not g.timed("weakened"),"miss has no effect")
			g.wait_turn()
			check(not t.visible and t.uses==2,"waiting does not roll twice")
			check(g.step_on_hazard() and t.visible and t.uses==1 and g.effect_left("weakened")==25,"manual trigger never misses")
	check(hits>=750 and hits<=850,"80 percent auto activation: %d" % hits)
	print("Automatic triggers in 1000 steps: ",hits)

func statuses():
	var g := room()
	var s := g.s
	var t := place(g,H.SPIN,Vector2i.RIGHT,2)
	g.attack()
	check(t.visible and t.uses==2 and s.timed.is_empty(),"attack reveals but doesn't trigger")
	g.set_position(s.pos+Vector2i.RIGHT)
	g.step_on_hazard()
	check(g.effect_left("confusion")==3 and t.uses==1,"confusion starts at three")
	var facing := {}
	for i in 3:
		g.attack()
		facing[s.face] = true
	check(not g.timed("confusion") and facing.size()>1,"random attacks for three turns")
	g.step_on_hazard()
	check(not s.hazards.has(s.pos),"breaks after two")
	var wrong_turn := false
	for i in 3:
		g.move(Vector2i.DOWN,false)
		if s.face!=Vector2i.DOWN: wrong_turn = true
	check(wrong_turn and not g.timed("confusion"),"confusion also affects movement")
	g = room()
	s = g.s
	place(g,H.MEOW)
	g.step_on_hazard()
	check(g.attack_power()==6 and g.effect_left("weakened")==25,"weakened attack")
	for i in 24: g.wait_turn()
	check(g.attack_power()==6 and g.effect_left("weakened")==1,"still weak on last turn")
	g.wait_turn()
	check(g.attack_power()==8,"normal power restored")
	for fast in [false,true]:
		g = room()
		s = g.s
		if fast: g.set_effect("speed",10)
		place(g,H.GLUE)
		g.step_on_hazard()
		check(g.effect_left("stuck")==5,"all five turns, also at double speed")
		var old: Vector2i = s.pos
		check(not g.move(Vector2i.RIGHT,true) and s.pos==old,"glue blocks dash")
		check(not g.move(Vector2i.LEFT,false) and s.pos==old,"glue blocks walking")
		s.bag = [Items.make("ワープの結晶")]
		check(g.shoot(0) and s.pos!=old and g.timed("stuck"),"crystal warp bypasses glue")
		for i in 6:
			if not g.timed("stuck"): break
			g.wait_turn()
		check(not g.timed("stuck") and g.move(Vector2i.LEFT,false),"can walk again")
	g = room()
	s = g.s
	t = place(g,H.WARP,Vector2i.ZERO,-1)
	var p: Vector2i = s.pos
	for i in 10:
		g.set_position(p)
		g.step_on_hazard()
		check(s.rooms.get(s.pos,-1)==1 and t.visible and t.uses==-1 and s.hazards.has(p),"permanent warp to a different room")
	g.set_position(p)
	place(g,H.GLUE)
	s.floor_status.zunda_food = true
	g.step_on_hazard()
	check(not g.timed("stuck"),"status immunity")

func houses_and_save():
	for i in 24:
		var g := room(37 if i%2==0 else 60)
		var s := g.s
		s.seed = i*491
		if i%2: s.dungeon_id = Monsters.CASTLE
		s.exiled_family = "zunda"
		var depth: int = s.floor
		var dungeon: String = s.dungeon_id
		place(g,H.STAIRS,Vector2i.ZERO,1)
		check(g.step_on_hazard() and s.floor==depth+1 and s.dungeon_id==dungeon and s.floor_turns==0,"false stairs immediately advance once")
		var in_room := 0
		var cells := {}
		for e in s.enemies:
			if s.rooms.get(e.pos,-1)==s.house_room: in_room += 1
			check(e.pos!=s.pos and not cells.has(e.pos) and not s.items.has(e.pos) and e.pos!=s.stairs and not s.hazards.has(e.pos),"no overlap")
			check(Monsters.family_of(e.kind)!="zunda","ban respected")
			cells[e.pos] = true
		check(in_room>=10 and s.rooms[s.pos]==s.house_room and s.hp==500 and g.note.contains("モンスターハウス"),"house on arrival with no free attack")
		if i==0:
			check(g.suspend() and g.read_save(path)==s,"save monster house")
			g.descend()
			check(s.house_room==-1 and s.enemies.size()<=9,"normal floor again")
	var g := room(37)
	var s := g.s
	place(g,H.MEOW,Vector2i.ZERO,4)
	place(g,H.SPIN,Vector2i.UP)
	place(g,H.STAIRS,Vector2i.DOWN,1)
	place(g,H.WARP,Vector2i.LEFT,-1)
	s.traps[s.pos+Vector2i.RIGHT] = {"kind":"ずんだわな","uses":2}
	g.step_on_hazard()
	var next := Run.new()
	next.save_path = path
	check(g.suspend() and next.resume_run() and next.s==s and next.rng.state==g.rng.state,"remaining uses, reveal, effects, RNG and both trap types survive")
	var old := s.duplicate(true)
	old.erase("hazards")
	old.erase("house_room")
	var f := FileAccess.open(path,FileAccess.WRITE)
	f.store_var(old)
	f.close()
	check(next.resume_run() and next.s.hazards.is_empty() and next.s.house_room==-1,"pre-hazard v4 save")
	for bad in [{"kind":H.GLUE,"uses":0,"visible":false},{"kind":H.STAIRS,"uses":1,"visible":false},{"kind":"?","uses":2,"visible":true}]:
		s.hazards[s.pos] = bad
		check(not H.valid(s),"invalid hazards rejected")

func cat_and_timing():
	for name_ in ["マネキネコ","スーパーマネキネコ","ウルトラマネキネコ","レジェンダリーマネキネコ"]:
		var g := room()
		var s := g.s
		var cat := g.spawn(name_,s.pos+Vector2i.RIGHT)
		var original: int = cat.atk
		var pos: Vector2i = cat.pos
		s.gold = 3000
		var loot: int = g.spec(cat).steal
		g.delay_enemy_attacks = true
		g.wait_turn()
		check(g.response_pending() and s.gold==3000 and s.hp==500 and not g.suspend(),"no early theft, damage or mid-turn save")
		g.resolve_response()
		check(s.gold==3000-loot and cat.loot==loot and cat.atk==1.25*original and cat.pos==pos,"steals once and powers up in place")
		check(s.hp==500-g.hit_damage(original*1.25,g.defense()),"hits immediately with 1.25x")
		g.wait_turn()
		check(cat.atk==1.25*original and s.gold==3000-loot,"no stacking")
		check(g.suspend() and g.read_save(path)==s,"boost and stolen money persist")
		g.set_position(Vector2i(25,8))
		g.wait_turn()
		check(g.distance(cat.pos,s.pos)<g.distance(pos,s.pos),"pursues after theft outside sight")
		g.defeat(cat,true)
		check(s.items.values().any(func(it): return it.kind=="円" and it.amount==loot),"drops all stolen money")
	# 壁抜け・複数回行動・粉の抽選・取り巻きがあっても、即時実行と結果が同じ。
	var shots := 0
	for seed_id in 36:
		var sync := room()
		var staged := room()
		for g in [sync,staged]:
			g.spread = true
			g.rng.seed = seed_id
			g.spawn("きなこもち",g.s.pos+Vector2i(0,3))
			g.spawn("食虫くさー",g.s.pos+Vector2i.LEFT)
			g.spawn("青猫",g.s.pos+Vector2i(0,-2))
			g.spawn("スイルン",g.s.pos+Vector2i(3,3))
		staged.delay_enemy_attacks = true
		sync.attack()
		staged.attack()
		check(staged.response_pending() and not staged.move(Vector2i.RIGHT,false) and staged.s.hp==500,"staged action locked")
		staged.resolve_response()
		if not staged.effects.is_empty(): shots += 1
		check(sync.s==staged.s and sync.effects==staged.effects and sync.rng.state==staged.rng.state,"identical result after delayed counter %d" % seed_id)
		staged.resolve_response()
		check(staged.s.turns==1,"resolution is idempotent")
	check(shots>0 and shots<36,"both powder decisions covered")

func _initialize():
	generation()
	healing()
	trap_odds()
	statuses()
	houses_and_save()
	cat_and_timing()
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	print("HAZARDS / RECOVERY / DELAY: %d checks; %d failures" % [checks,failures])
	quit(int(failures>0))
