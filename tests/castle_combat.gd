extends SceneTree
## 再現可能な戦闘と自然生成を分け、プレイヤーの中断ファイルに触れない。
const Run := preload("res://dungeon.gd")
const Items := preload("res://items.gd")
const Monsters := preload("res://monsters.gd")
var g := Run.new()
var checks := 0
var failures := 0

func _initialize():
	g.spread = false
	g.save_path = "user://castle-combat-%d.sav"%OS.get_process_id()
	test_tables()
	test_castle()
	test_spear_and_area()
	test_gold_and_curse()
	test_bundles()
	test_monsters()
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(g.save_path+suffix): DirAccess.remove_absolute(g.save_path+suffix)
	print("CASTLE / LEAVES / SPECIALS checks=%d failures=%d"%[checks,failures])
	quit(1 if failures else 0)

func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func arena() -> Dictionary:
	g.start(148)
	var s := g.s
	s.enemies.clear()
	s.items.clear()
	s.hazards.clear()
	s.walk.clear()
	s.rooms.clear()
	for x in range(2,36):
		s.walk[Vector2i(x,10)] = true
		if x in range(12,20): continue
		for y in range(7,14):
			var p := Vector2i(x,y)
			s.walk[p] = true
			s.rooms[p] = 1 if x<12 else 2
	s.pos = Vector2i(8,10)
	s.face = Vector2i.RIGHT
	s.stairs = Vector2i(33,10)
	g.reset_exploration()
	return s

func skip_response():
	# 倍速の最初の行動で、敵が移動・回復する前の対象を調べる。
	g.set_effect("speed",10)
	g.s.fast_phase = 0

func test_tables():
	check(Monsters.TABLE.size()==50 and Monsters.CASTLE_TABLE.size()==10,"specified table lengths")
	for zone in [Monsters.CAVE,Monsters.CASTLE]:
		var table: Array = Monsters.TABLE if zone==Monsters.CAVE else Monsters.CASTLE_TABLE
		for i in table.size():
			var roster := Monsters.roster(i+1,zone)
			check(roster==table[i] and not roster.is_empty(),"%s %d roster fully populated"%[zone,i+1])
			for kind in roster:
				var family := Monsters.family_of(kind)
				check(family!="" and not kind in Monsters.roster(i+1,zone,family),"exclude "+kind)
			for seed_value in [437,984,1990]:
				g.start(seed_value)
				g.s.dungeon_id = zone
				g.s.floor = i+1
				g.generate()
				var s := g.s
				check(s.enemies.size() in range(6,10),"initial count")
				var count := 0
				for item in s.items.values():
					if item.kind!="円": count+=1
					if g.is_castle(): check(item.kind not in Items.STAPLE_FOODS,"no staple in castle")
				check(count in range(5,8),"item slots")
				for e in s.enemies: check(e.kind in roster,"initial %s floor %d"%[zone,i+1])
				var excluded := Monsters.family_of(s.enemies.front().kind)
				s.exiled_family = excluded
				g.generate()
				for e in s.enemies: check(Monsters.family_of(e.kind)!=excluded,"no exiled species in initial spawns")
				s.enemies.clear()
				s.floor_turns = Run.spawn_interval(i+1)-1
				g.wait_turn()
				check(s.enemies.size()==1 and Monsters.family_of(s.enemies[0].kind)!=excluded,"no exiled species in periodic spawns")
	check(Monsters.roster(11,Monsters.CASTLE)==Monsters.roster(11),"unspecified castle floors retain normal table")
	var families := {}
	for kind in Monsters.MONSTERS.keys()+Monsters.PENDING.keys():
		var family := Monsters.family_of(kind)
		var m: Dictionary = Monsters.MONSTERS.get(kind,Monsters.PENDING.get(kind,{}))
		families[family] = int(families.get(family,0)) | (1 << (m.level-1))
	check(families.size()==26,"26 families")
	for mask in families.values(): check(mask==15,"four levels in each family")

func test_castle():
	var s := arena()
	s.dungeon_id = Monsters.CASTLE
	for f in [8,9,10,19,29,39,49,99]:
		s.floor = f
		var e := g.spawn("ずんだもち",s.pos+Vector2i.RIGHT)
		g.enemy_harmed(e,999,false)
		if f%10==9:
			check(e.hp==1 and e in s.enemies,"enemy grit %d"%f)
			g.enemy_harmed(e,1,false)
		check(not e in s.enemies,"kill after grit %d"%f)
	s.dungeon_id = Monsters.CAVE
	var normal := g.spawn("ずんだもち",s.pos+Vector2i.RIGHT)
	g.enemy_harmed(normal,999,false)
	check(s.enemies.is_empty(),"normal dungeon has no enemy grit")
	s.dungeon_id = Monsters.CASTLE
	var survived := 0
	for i in 5000:
		s.hp = s.max_hp
		g.note = ""
		g.receive_damage(999,{},"melee")
		if s.hp==1: survived+=1
	check(survived>1380 and survived<1620,"30 percent grit over 5000 hits (%d)"%survived)
	s.hp = 1
	g.receive_damage(1,{},"melee")
	check(s.hp==0,"no infinite grit at 1 HP")
	s.hp = 3
	g.receive_damage(3,{},"hunger")
	check(s.hp==0,"hunger is not an attack")
	for i in 600:
		var item := Items.magic_result(g.rng,Items.make("木の刃"),true)
		check(item.kind not in Items.STAPLE_FOODS,"castle magic respects food rules")

func test_spear_and_area():
	for full in [false,true]:
		var s := arena()
		s.bag = [Items.make("ロングスピア")]
		s.gear["剣"] = 0
		if not full: s.hp-=1
		var front := g.spawn("ずんだもち大",s.pos+Vector2i.RIGHT)
		var back := g.spawn("ずんだもち大",s.pos+Vector2i.RIGHT*2)
		skip_response()
		g.attack()
		check(front.hp<100 and (back.hp<100)==full,"spear second target only at full health")
	for leaf in ["ローンの葉っぱ","ほろらるの葉っぱ"]:
		for room in [true,false]:
			var s := arena()
			if not room: g.set_position(Vector2i(14,10))
			var near := g.spawn("ずんだもち大",Vector2i(3,7) if room else Vector2i(13,10))
			var edge := g.spawn("ずんだもち大",Vector2i(12,10) if room else Vector2i(15,10))
			var out := g.spawn("ずんだもち大",Vector2i(13,10) if room else Vector2i(16,10))
			var other := g.spawn("ずんだもち大",Vector2i(22,10))
			s.bag = [Items.make(leaf)]
			skip_response()
			check(g.read_leaf(0) and s.bag.is_empty(),leaf+" consumed")
			for target in [near,edge,out,other]:
				var in_range: bool = target in [near,edge]
				if leaf=="ローンの葉っぱ": check(target.hp==(55 if in_range else 100),"45 damage area")
				else: check(target.conditions.get("frozen",false)==in_range,"ice area")

func test_gold_and_curse():
	var s := arena()
	s.bag = [Items.make("木の刃",2),Items.make("木の盾",1),Items.make("鉄の盾")]
	s.gear = {"剣":0,"盾":1}
	var triples := 0
	for i in 3000:
		skip_response()
		var before: int = s.bag[0].plus
		s.bag.append(Items.make("黄金の葉っぱ"))
		g.read_leaf(3)
		var boost: int = s.bag[0].plus-before
		if boost==3: triples+=1
		check(boost in [1,3] and s.bag[1].plus==s.bag[0].plus-1 and s.bag[2].plus==0,"boost only the two equipped items")
	check(triples>520 and triples<680,"20 percent triple over 3000 reads (%d)"%triples)
	var rare := 0
	var counts := {}
	for i in 6000:
		var before := Items.random_floor_item(g.rng,19,"leaf")
		var after := Items.random_floor_item(g.rng,20,"leaf")
		check(before.kind!="呪いの葉っぱ","curse cannot drop before floor 20")
		if after.kind=="呪いの葉っぱ": rare+=1
		counts[after.kind] = counts.get(after.kind,0)+1
	check(rare>10 and rare<100 and counts["ローンの葉っぱ"]>counts["黄金の葉っぱ"]*2 and counts["ほろらるの葉っぱ"]>1000,"leaf rarity "+str(counts))
	s = arena()
	s.bag = [Items.make("呪いの葉っぱ"),Items.make("呪いの葉っぱ"),Items.make("呪いの葉っぱ")]
	g.read_leaf(0)
	check(not s.has("exiled_family") and s.bag.size()==2,"read curse does nothing")
	var enemy := g.spawn("ずんだもち",s.pos+Vector2i.RIGHT*2)
	skip_response()
	check(g.throw_item(0) and s.exiled_family=="zunda" and enemy in s.enemies,"throw bans future spawns only")
	check(g.suspend() and g.resume_run() and g.s.exiled_family=="zunda","ban survives save")
	s = g.s
	for i in range(1,100):
		for kind in Monsters.roster(i,s.dungeon_id,s.exiled_family):
			check(Monsters.family_of(kind)!="zunda","all four levels are banned")
	s.enemies.clear()
	g.spawn("きなこもち中",s.pos+Vector2i.RIGHT*3)
	skip_response()
	check(g.throw_item(0) and s.exiled_family=="kinako","replace curse family")
	check("ずんだもち" in Monsters.roster(1,s.dungeon_id,s.exiled_family),"first family returns")
	g.descend()
	check(s.exiled_family=="kinako" and s.enemies.all(func(e): return Monsters.family_of(e.kind)!="kinako"),"ban follows player downstairs")
	g.start_field()
	check(not g.s.has("exiled_family"),"new run clears curse")

func test_bundles():
	for kind in ["バンドル","大きなバンドル","識別のバンドル","魔法のバンドル","合成のバンドル"]:
		var s := arena()
		var b := Items.make(kind)
		b.contents = [Items.make("木の刃",3),Items.make("氷の結晶",5)]
		b.used = 2
		s.bag = [b,Items.make("木の盾",2)]
		s.gear["盾"] = 1
		g.ready_ammo(0,1)
		var old_walk: Dictionary = s.walk
		s.walk = {s.pos:true}
		check(not g.pry_bundle(0) and s.bag[0].contents.size()==2 and s.turns==0,"abort pry without losing contents")
		s.walk = old_walk
		check(g.pry_bundle(0) and s.bag.size()==1 and s.items.size()==2 and s.turns==1,kind+" pry")
		check(s.gear["盾"]==0 and g.gear_item("盾").plus==2,"remap worn gear")
		for item in s.items.values():
			check(not item.has("quick") and ((item.kind=="木の刃" and item.plus==3) or (item.kind=="氷の結晶" and item.count==5)),"exact contents")

func test_monsters():
	var s := arena()
	for f in [32,37,38,50]:
		s.floor = f
		var e := g.spawn("ずんだねこる",s.pos+Vector2i.RIGHT)
		var growth := maxi(0,f-37)
		check([e.hp,e.max_hp,e.atk,e.xp]==[150+5*growth,150+5*growth,30+growth,1500+200*growth],"growth %d"%f)
		var old_xp: int = s.xp
		g.enemy_harmed(e,999,true)
		check(s.xp-old_xp==1500+200*growth,"actual scaled XP")
	s = arena()
	var mole := g.spawn("モグルン",s.pos+Vector2i.RIGHT*3)
	s.traps[mole.pos] = {"kind":"きなこわな","uses":3}
	g.enemy_harmed(mole,60,true)
	g.fire(Items.spec("きなこ"),"きなこ")
	g.apply_crystal("ice",mole)
	g.apply_crystal("flame",mole)
	check(g.buried(mole) and not g.trigger_enemy_trap(mole) and mole.hp==40 and mole.conditions.is_empty(),"buried mole immune")
	mole.pos = s.pos+Vector2i.RIGHT
	g.enemy_harmed(mole,7,true)
	check(not g.buried(mole) and mole.hp==33,"adjacent mole emerges")
	s = arena()
	for kind in ["木甲ワラジ","鉄甲ワラジ"]:
		var target := g.spawn(kind,s.pos+Vector2i.RIGHT*3)
		g.apply_crystal("flame",target)
		check(not target in s.enemies,"fire defeats "+kind)
	var daruma := g.spawn("スパークダルマ",s.pos+Vector2i.LEFT)
	s.max_hp = 100
	for shield in ["木の盾","鉄の盾","バトルシールド"]:
		s.hp = 100
		s.bag = [Items.make(shield,7)]
		s.gear["盾"] = 0
		var expected := g.hit_damage(daruma.atk,g.defense() if shield=="木の盾" else s.def)
		g.melee(daruma)
		check(s.hp==100-expected,"only wood blocks daruma "+shield)
	s = arena()
	var shell := g.spawn("カイルン",Vector2i(32,10))
	g.wait_turn()
	check(shell.pos==Vector2i(32,10),"slow first turn")
	g.wait_turn()
	check(shell.pos.x<32 and shell.brain=="visible","infinite sight")
	s = arena()
	s.gold = 3000
	var cat := g.spawn("レジェンダリーマネキネコ",s.pos+Vector2i.RIGHT)
	s.hp = 150
	s.max_hp = 150
	g.wait_turn()
	g.wait_turn()
	check(cat.loot==2500 and s.gold==500 and cat.pos==s.pos+Vector2i.RIGHT and s.hp<150,"cat steals then fights")
	g.enemy_harmed(cat,999,false)
	check(s.items[cat.pos].amount==2500,"money returned")
	s = arena()
	var smith := g.spawn("火山",s.pos+Vector2i.RIGHT*3)
	s.bag = [Items.make("木の刃",2),Items.make("ロングスピア",3),Items.make("木の盾",4),Items.make("鉄の盾",1)]
	for i in 3:
		skip_response()
		check(g.throw_item(0),"volcano accepts gear")
	check(smith.forge_count==3 and smith.forge["剣"].kind=="木の刃" and smith.forge["剣"].plus==5 and smith.forge["盾"].plus==4,"two equipment channels")
	check(not g.catch_throw(smith,s.bag[0]),"cannot add fourth")
	check(g.suspend() and g.resume_run(),"forge save")
	s = g.s
	check(s.enemies.front().forge==smith.forge,"forge state restored")
	g.enemy_harmed(s.enemies.front(),999,false)
	check(s.items.size()==2 and s.items.values().has(Items.make("木の刃",5)) and s.items.values().has(Items.make("木の盾",4)),"recover merged equipment")
