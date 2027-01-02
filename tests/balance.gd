extends SceneTree

const Run = preload("res://dungeon.gd")
const Items = preload("res://items.gd")
const Monsters = preload("res://monsters.gd")
const Main = preload("res://main.tscn")
var failures := 0
var cases := 0
var test_save := "user://balance_%d.sav" % OS.get_process_id()
var app

func _initialize():
	run.call_deferred()

func eq(actual: Variant, expected: Variant, label: String):
	cases += 1
	if actual != expected:
		failures += 1
		printerr("FAIL %s: %s != %s" % [label,actual,expected])

func expect(value: bool, label: String):
	eq(value,true,label)

func fixture() -> RefCounted:
	var g := Run.new()
	g.save_path = test_save
	g.rng.seed = 390942
	g.spread = false
	g.start(17)
	g.s.items.clear()
	g.s.enemies.clear()
	g.s.hazards.clear()
	g.s.walk.clear()
	g.s.rooms.clear()
	g.s.pos = Vector2i(2,3)
	g.s.stairs = Vector2i(35,14)
	g.s.face = Vector2i.RIGHT
	for x in range(1,38):
		for y in range(1,20):
			var p := Vector2i(x,y)
			g.s.walk[p] = true
			g.s.rooms[p] = 0 if x < 16 else 1
	g.s.max_hp = 500
	g.s.hp = 500
	return g

func gear(g, weapon := "", shield := ""):
	g.s.bag.clear()
	g.s.gear = {"剣":-1,"盾":-1}
	for pair in [[weapon,"剣"],[shield,"盾"]]:
		if pair[0] != "":
			g.s.gear[pair[1]] = g.s.bag.size()
			g.s.bag.append(Items.make(pair[0]))

func one(g, kind: String, offset := Vector2i.RIGHT) -> Dictionary:
	g.s.enemies.clear()
	return g.spawn(kind,g.s.pos+offset)

func catalog():
	var weapons := {"木の刃":[4,8],"ナイフ":[7,12],"ずんだもちの剣":[12,8],"ダブルソード":[10,4],"あんこの斧":[30,12],
		"ピコピコハンマー":[4,15],"ロングスピア":[10,10],"きね":[15,2],"まんじゅうの宝刀":[20,4]}
	var shields := {"木の盾":[3,10],"鉄の盾":[6,6],"バトルシールド":[11,12],"ライオットシールド":[3,5],
		"パイナップルンの盾":[4,4],"ずんだの盾":[8,9],"あんこの盾":[10,6],"うす":[15,5],"まんじゅうの宝盾":[20,6],"色玉の盾":[20,10]}
	for table in [weapons,shields]:
		for kind in table:
			var d := Items.spec(kind)
			eq([d.power,d.marks],table[kind],kind + " power & marks")
	for row in [["ずんだもち大",100,35,20,500],["くさくさ",40,20,10,200],["レッドやまー",60,22,16,400],
		["カエスト",110,36,24,700],["セン",10,60,60,1000],["餅魚",26,40,9,600],["スリープキャット",100,20,40,300]]:
		var m: Dictionary = Monsters.MONSTERS[row[0]]
		eq([m.hp,m.atk,m.def,m.xp],row.slice(1),row[0]+" stats")
	eq(Monsters.MONSTERS.size(),88,"complete stat blocks from the updated table")
	eq(Monsters.PENDING.size(),16,"unfinished rows preserved")
	eq(Monsters.MONSTERS["上級まんじゅう兵の亡骸"].moves,12,"literal upper-soldier speed")
	eq(Monsters.MONSTERS["上級まんじゅう兵の亡骸"].attacks,1,"literal upper-soldier attack limit")
	eq(Monsters.MONSTERS["赤ローン"].attacks,2,"red dragon attack limit")
	var discovered := {}
	var g := Run.new()
	var seen := {}
	for floor_number in [1,3,4,5,9,10,14,15,17,18,19,20,23,26,30,42,50,51,60,61,79,80,81,100]:
		for name in Monsters.roster(floor_number): discovered[name] = true
		for i in 16:
			g.start(floor_number*99+i)
			g.s.floor = floor_number
			g.generate()
			for p in g.s.items:
				var item: Dictionary = g.s.items[p]
				if item.kind == "円": continue
				var d := Items.spec(item.kind)
				expect(floor_number >= d.min and floor_number <= d.get("max",99999999),"floor gate %s on %d" % [item.kind,floor_number])
				seen[item.kind] = true
			for e in g.s.enemies:
				expect(Monsters.MONSTERS.has(e.kind) and e.kind in Monsters.roster(floor_number),"spawn is complete and on table")
				var swim: bool = Monsters.MONSTERS[e.kind].get("swim",false)
				expect(g.s.walk.has(e.pos) or (swim and g.s.water.has(e.pos)),"spawn on usable tile")
		expect(g.s.water.is_empty() == (floor_number < 18),"water only in deeper floors")
	# 試行階が離れている場合も、すべての確定個体が制限されたテーブルに出る。
	for f in range(1,100):
		for name in Monsters.roster(f): discovered[name] = true
	eq(discovered.size(),Monsters.MONSTERS.size(),"every statted family is reachable through roster")
	for name in ["ずんだもちの剣","あんこの斧","きなこ","大きなきなこ","くさ","識別のバンドル","バンドル"]:
		expect(seen.has(name),"sampled floor item "+name)

func weapon_and_food():
	var g := fixture()
	var s: Dictionary = g.s
	gear(g,"ずんだもちの剣")
	var e := one(g,"ずんだもち超")
	var dealt: int = g.hit_damage(g.attack_power(),e.def)
	g.attack()
	eq(e.hp,400-2*dealt,"zunda slayer")
	gear(g,"きね")
	e = one(g,"きなこもち大")
	dealt = g.hit_damage(g.attack_power(),e.def)
	g.attack()
	eq(e.hp,80-2*dealt,"kine kinako slayer")
	gear(g,"ピコピコハンマー")
	e = one(g,"火山")
	g.attack()
	expect(e.hp<=0 and not e in s.enemies,"hammer one-hit")
	gear(g,"ロングスピア")
	s.hp = s.max_hp
	e = one(g,"見習いまんじゅう兵の亡骸")
	var behind: Dictionary = g.spawn("きなこもち大",s.pos+Vector2i(2,0))
	g.attack()
	expect(e.hp<e.max_hp and behind.hp<behind.max_hp,"spear hits both")
	gear(g,"ダブルソード")
	var doubled := 0
	for i in 128:
		e = one(g,"ずんだもち超")
		e.atk = 0
		s.hp = s.max_hp
		var base: int = g.hit_damage(g.attack_power(),e.def)
		g.attack()
		var delta: int = e.max_hp-e.hp
		expect(delta in [base,base+floori(.5*base)],"double damage amount")
		doubled += int(delta > base)
	expect(doubled >= 16 and doubled <= 50,"double probability %d/128" % doubled)
	s.enemies.clear()
	s.food = 1000
	s.hunger_fraction = 0
	gear(g,"ナイフ","木の盾")
	for i in 9: g.end_turn()
	eq(s.food,997,"knife hunger thirds")
	s.bag.append(Items.make("あんこの斧"))
	g.equip(2)
	eq(s.gear["盾"],-1,"axe auto unequips shield")
	eq(s.food,995,"axe two hunger units on equip")
	expect(not g.equip(1),"shield blocked by axe")
	g.equip(2)
	expect(g.equip(1),"shield allowed after axe removal")

	g = fixture()
	s = g.s
	gear(g,"まんじゅうの宝刀")
	for i in 3:
		e = one(g,"ずんだもち")
		s.hp = 50
		g.attack()
	eq(s.hp,s.max_hp,"treasure sword third zunda full heal")
	for i in 3:
		e = one(g,"きなこもち")
		g.attack()
	eq(s.sword_kills.kinako,3,"sword kinako progress")
	e = one(g,"きなこもち大",Vector2i(3,0))
	e.atk = 0 # Test the sword aura, not a lethal countershot from a later-floor monster.
	g.attack()
	eq(e.hp,e.max_hp-10,"sword kinako launches fixed free powder")
	for i in 3:
		e = one(g,"あんこもち")
		e.hp = 1
		g.attack()
	eq(g.effect_left("sword_anko"),30,"sword anko exact rounds")
	var expected: int = (s.atk + 20)*2
	eq(g.attack_power(),expected,"sword anko doubles attack")
	g.descend()
	expect(s.sword_kills.is_empty() and g.effect_left("sword_anko")==30,"reset floor counters, keep timed anko")

	g = fixture()
	s = g.s
	for row in [["小さなまんじゅう",30,25],["まんじゅう",50,100],["大きなまんじゅう",100,200]]:
		s.food = 0
		s.hp = 100
		s.bag = [Items.make(row[0])]
		g.eat(0)
		eq(s.food,row[1]*10-1,row[0]+" satiety gauge")
		eq(s.hp,100+row[2]+5,row[0]+" HP with turn recovery")
	s.bag = [Items.make("力のまんじゅう")]
	g.eat(0)
	eq([s.strength,s.max_strength,g.attack_power()],[9,9,5],"strength refill cap and attack")
	s.bag = [Items.make("スピードアップのまんじゅう")]
	g.eat(0)
	var t: int = s.turns
	eq(g.effect_left("speed"),10,"speed activation starts with 10 rounds")
	for i in 19: g.attack()
	eq(s.turns,t+9,"speed 19 actions 9 rounds")
	g.attack()
	eq(s.turns,t+10,"speed 20 actions 10 rounds")
	g.attack()
	eq(s.turns,t+11,"speed expired")
	s.bag = [Items.make("すいみんまんじゅう")]
	g.eat(0)
	eq(g.effect_left("sleep"),5,"sleep food 5 turns")
	var sleep_pos: Vector2i = s.pos
	for i in 5:
		expect(not g.move(Vector2i.RIGHT,false),"asleep cannot move")
	eq(s.pos,sleep_pos,"no sleep movement")
	expect(g.move(Vector2i.RIGHT,false),"moves when sleep up")
	s.bag = [Items.make("ずんだもち"),Items.make("すいみんまんじゅう")]
	g.eat(0)
	g.eat(0)
	expect(not g.timed("sleep"),"zunda food prevents sleep")
	s.bag = [Items.make("きなこもち"),Items.make("あんこもち")]
	g.eat(0)
	g.eat(0)
	s.hp = s.max_hp
	e = one(g,"ずんだもち大",Vector2i(3,0))
	g.attack()
	eq(e.hp,e.max_hp-10,"food kinako projectile")
	eq(g.receive_damage(30,e,"melee"),20,"anko food reduces to 2/3")
	s.bag = [Items.make("ワープまんじゅう")]
	s.enemies.clear()
	g.eat(0)
	eq(s.rooms[s.pos],1,"warp chooses another room, not hall")
	g.descend()
	expect(s.floor_status.is_empty(),"floor food effects expire on descent")

func shield_and_status():
	var g := fixture()
	var s: Dictionary = g.s
	var z := one(g,"ずんだもち")
	var k := one(g,"きなこもち")
	var a := one(g,"あんこもち")
	s.enemies.clear()
	gear(g,"","あんこの盾")
	eq(g.receive_damage(30,a,"melee"),15,"anko shield family resist")
	eq(g.receive_damage(30,z,"melee"),30,"anko shield other family")
	gear(g,"","うす")
	eq(g.receive_damage(30,z,"melee"),20,"usu family resist")
	eq(g.receive_damage(30,k,"powder"),30,"powder pierces normal shield")
	gear(g,"","ライオットシールド")
	eq(g.receive_damage(30,k,"ranged"),0,"riot ordinary projectile immunity")
	eq(g.receive_damage(30,k,"powder"),0,"riot explicit powder exception")
	gear(g,"","パイナップルンの盾")
	z = one(g,"ずんだもち超")
	var hp: int = z.hp
	g.receive_damage(11,z,"melee")
	eq(z.hp,hp-5,"pine shield reflects floor half")
	gear(g,"","ずんだの盾")
	var saved := 0
	for i in 200:
		s.hp = 2
		g.receive_damage(3,z,"melee")
		saved += int(s.hp == 1)
	expect(saved>25 and saved<77,"zunda shield grit sampled %d/200" % saved)
	s.hp = 1
	g.receive_damage(3,z,"melee")
	eq(s.hp,0,"zunda won't save HP1")
	gear(g,"","バトルシールド")
	var halved := 0
	for i in 200:
		s.hp = s.max_hp
		halved += int(g.receive_damage(30,z,"melee") == 15)
	expect(halved>8 and halved<35,"battle shield half sampled %d/200" % halved)
	gear(g,"","色玉の盾")
	var avoided := 0
	for i in 200:
		s.hp = s.max_hp
		avoided += int(g.receive_damage(30,z,"melee") == 0)
	expect(avoided>25 and avoided<77,"orb shield avoids element %d/200" % avoided)
	eq(g.receive_damage(30,{"kind":"カイルン"},"melee"),30,"orb shield no other family")
	gear(g,"","まんじゅうの宝盾")
	s.hp = s.max_hp
	var treasure: Dictionary = g.gear_item("盾")
	g.receive_damage(30,z,"melee")
	g.receive_damage(19,a,"melee")
	eq([treasure.charge,g.treasure_element(treasure)],[49,""],"treasure not active below 50")
	g.receive_damage(1,k,"powder")
	eq([treasure.charge,g.treasure_element(treasure)],[0,"kinako"],"50 crossing hit sets element")
	hp = z.hp
	g.receive_damage(20,z,"melee")
	eq(z.hp,hp-10,"kinako treasure reflection")
	g.receive_damage(80,a,"melee")
	eq([g.treasure_element(treasure),g.defense()],["anko",1+20+Run.TREASURE_SHIELD_ANKO_DEFENSE],"new element switches and adds defense")
	s.hp = 500
	g.receive_damage(100,z,"melee")
	eq(g.treasure_element(treasure),"zunda","zunda element triggers")
	s.hp = 2
	g.receive_damage(14,z,"melee")
	eq(s.hp,1,"treasure grit guaranteed while active")
	s.enemies.clear()
	# receive_damage was called directly: consume trigger round, then exactly 15 future rounds.
	g.end_turn()
	for i in 14: g.end_turn()
	eq(g.treasure_element(treasure),"zunda","shield fifteen future rounds")
	g.end_turn()
	eq(g.treasure_element(treasure),"","shield expires")

	g = fixture()
	s = g.s
	s.bag = [Items.make("保護のまんじゅう")]
	g.eat(0)
	eq(g.effect_left("protection"),19,"protected including immediate enemy round")
	eq(g.receive_damage(100,z,"melee"),0,"protection immune attack")
	eq(g.receive_damage(100,z,"recoil"),0,"protection immune reflection")
	eq(g.receive_damage(1,{},"hunger"),1,"protection does not block hunger")
	s.hp = 3
	s.food = 0
	s.strength = 1
	s.timed.clear()
	s.bag = [Items.make("色玉")]
	g.receive_damage(100,z,"melee")
	eq([s.hp,s.food,s.strength,s.bag.size()],[s.max_hp,s.max_food,s.max_strength,0],"orb consumes itself and fully restores")
	s.bag = [Items.make("色玉")]
	s.food = 0
	g.eat(0)
	expect(s.bag.is_empty() and s.food==s.max_food-1,"orb can be eaten as food")

func shots_and_enemies():
	var g := fixture()
	var s: Dictionary = g.s
	s.bag = [Items.make("きなこ",2),Items.make("大きなきなこ",2),Items.make("くさ",2)]
	var e := one(g,"ずんだもち超",Vector2i(20,0))
	g.shoot(0)
	eq([e.hp,s.bag[0].count],[390,1],"normal projectile 20 tiles fixed damage")
	e = one(g,"ずんだもち超",Vector2i(21,0))
	g.shoot(0)
	eq(e.hp,400,"normal projectile has range 20")
	eq(s.bag.size(),2,"consumed stack removed")
	e = one(g,"ずんだもち超",Vector2i(25,0))
	g.shoot(0)
	eq(e.hp,380,"big kinako reaches 25 and fixed damage")
	e = one(g,"ずんだもち超",Vector2i(2,0))
	var beyond: Dictionary = g.spawn("きなこもち超",s.pos+Vector2i(30,0))
	s.walk.erase(s.pos+Vector2i(1,0))
	s.walk.erase(s.pos+Vector2i(6,0))
	g.shoot(1)
	eq([e.hp,beyond.hp],[380,280],"grass pierces two walls and two enemies")
	s.walk[s.pos+Vector2i(1,0)] = true
	e = one(g,"ハージーキー",Vector2i(2,0))
	g.shoot(1)
	eq(e.hp,e.max_hp,"haajiki deflects shot")
	gear(g,"","木の盾")
	for i in 25: g.rust_gear({"amount":2,"chance":1.0,"slots":["盾"]})
	eq(g.gear_item("盾").plus,0,"wood immune to rust")
	gear(g,"","鉄の盾")
	g.rust_gear({"amount":2,"chance":1.0,"slots":["盾"]})
	eq(g.gear_item("盾").plus,-2,"metal rust applies")
	s.floor_status["zunda_food"] = true
	g.rust_gear({"amount":2,"chance":1.0,"slots":["盾"]})
	eq(g.gear_item("盾").plus,-2,"zunda guards rust status")
	s.floor_status.clear()
	e = one(g,"きなこもち",Vector2i(3,0))
	s.rooms.erase(e.pos)
	for i in 10: expect(not g.powder(e),"no powder while shooter in corridor")
	s.rooms[e.pos] = 0
	var pow_count := 0
	for i in 50: pow_count += int(g.powder(e))
	expect(pow_count>8 and pow_count<42,"powder while shooter in room %d/50" % pow_count)
	var dragon := one(g,"ローン")
	g.spawn("ずんだもち",s.pos+Vector2i(2,0))
	expect(g.flank(dragon) and dragon.pos == s.pos-Vector2i.RIGHT,"dragon flanks from front")
	g.s.enemies.clear()
	var cat := one(g,"スリープキャット")
	s.hp = s.max_hp
	var sleep_seen := false
	for i in 20:
		g.end_turn()
		if g.timed("sleep"):
			sleep_seen = true
			break
	expect(sleep_seen and g.effect_left("sleep")==5,"sleep enemy applies exactly five turns")
	# 地上の敵は水路を使えず、餅魚は水路を移動できる。
	g = fixture()
	s = g.s
	var channel: Vector2i = s.pos+Vector2i.RIGHT
	s.walk.erase(channel)
	s.rooms.erase(channel)
	s.water[channel]=true
	e = one(g,"餅魚",Vector2i(2,0))
	expect(not g.passable(e.pos,Vector2i.LEFT) and g.passable(e.pos,Vector2i.LEFT,true),"water walk flags")
	g.end_turn()
	eq(e.pos,channel,"fish moves through water")
	g = fixture()
	s = g.s
	var predator := one(g,"火山",Vector2i(5,0))
	var prey: Dictionary = g.spawn("餅小魚",predator.pos+Vector2i.RIGHT)
	g.end_turn()
	expect(not prey in s.enemies and s.hp==s.max_hp,"monsters treat small fish as prey")
	g = fixture()
	s = g.s
	# Clone the pending soldier only for a scheduler fixture: no guessed catalogue stats.
	var soldier := {"id":999,"kind":"上級まんじゅう兵の亡骸","pos":s.pos+Vector2i(12,0),"hp":999,"max_hp":999,"atk":10,"def":0,"conditions":{}}
	s.enemies = [soldier]
	var before_hp: int = s.hp
	g.end_turn()
	eq(soldier.pos,s.pos+Vector2i.RIGHT,"pending soldier scheduler can travel eleven cells")
	eq(s.hp,before_hp-g.hit_damage(10,g.defense()),"12-action fixture attacks only once")
	for row in [["きなこもち","きなこ",6,0,12],["きなこもち中","きなこ",6,0,12],
		["きなこもち大","大きなきなこ",6,0,12],["きなこもち超","大きなきなこ",6,0,12],
		["くさー","くさ",6,2,22],["食虫くさー","くさ",6,2,22]]:
		var drops := 0
		for i in 200:
			s.items.clear()
			e = one(g,row[0])
			g.defeat(e,false)
			for cell in s.items:
				drops += 1
				eq([s.items[cell].kind,s.items[cell].count],[row[1],row[2]],row[0]+" exact drop stack")
		expect(drops>=row[3] and drops<=row[4],row[0]+" drop frequency %d/200" % drops)

func bundles_and_save():
	var g := fixture()
	var s: Dictionary = g.s
	s.bag = [Items.make("木の刃",2),Items.make("大きなバンドル"),Items.make("ナイフ"),Items.make("バンドル")]
	s.gear["剣"] = 2
	expect(not g.put_bundle(1,2) and not g.put_bundle(1,3),"no equipped or nested bundles")
	expect(g.put_bundle(1,0),"bundle store")
	eq([s.bag[0].contents[0].kind,s.bag[0].used,s.gear["剣"]],["木の刃",1,1],"bundle insertion shifts gear index safely")
	expect(not g.get_bundle(0,1),"cannot remove a missing item")
	expect(g.get_bundle(0,0),"normal bundle retrieve")
	eq([s.bag[-1].plus,s.bag[0].used],[2,0],"removing restores capacity")
	s.bag = [Items.make("識別のバンドル"),{"kind":"ロングスピア","plus":1,"known":false}]
	s.gear["剣"] = -1
	eq(g.item_name(s.bag[1]),"ロングスピア","unknown weapon shows species, not enhancement")
	expect(g.put_bundle(0,1),"identify put")
	eq(g.item_name(s.bag[0].contents[0]),"ロングスピア+1","identify reveals name and enhancement")
	expect(g.get_bundle(0,0),"identify can retrieve directly")
	eq([s.bag.size(),s.bag[0].used,g.item_name(s.bag[1])],[2,0,"ロングスピア+1"],"identification and container survive retrieval")
	s.bag = [Items.make("合成のバンドル"),Items.make("木の刃",2),Items.make("ナイフ",-1),Items.make("木の盾",3),
		Items.make("バトルシールド",2),Items.make("ずんだもちの剣",4),Items.make("鉄の盾",8)]
	for i in 5: expect(g.put_bundle(0,1),"five synth inserts")
	expect(not g.put_bundle(0,1),"fusion capacity stops after five insertions")
	var inner: Array = s.bag[0].contents
	eq([inner.size(),inner[0].kind,inner[0].plus,inner[1].kind,inner[1].plus],[2,"木の刃",5,"木の盾",5],"fusion power and first base")
	expect(g.get_bundle(0,0) and s.bag[0].used==2 and not s.bag[-1].has("merge_slots"),"free all three fused sword slots")
	expect(g.get_bundle(0,0) and s.bag[0].used==0,"free both fused shield slots")
	eq([s.bag[-2].plus,s.bag[-1].plus,s.bag[0].contents.size()],[5,5,0],"first bases retain their fused power")
	s.bag = [Items.make("魔法のバンドル"),Items.make("まんじゅう")]
	expect(g.put_bundle(0,1),"magic insert")
	expect(s.bag[0].contents[0].kind != "まんじゅう" and Items.type_of(s.bag[0].contents[0]) != "bundle","magic changes item")
	var rare := false
	for i in 500:
		var item := Items.magic_result(g.rng,Items.make("まんじゅう"))
		rare = rare or item.kind == "まんじゅうの宝刀"
	expect(rare,"magic can roll floor-15 ultra-rare sword at floor 1")
	s.bag = [Items.make("バンドル"),Items.make("きなこ",4),Items.make("色玉"),Items.make("木の盾",2)]
	g.put_bundle(0,2)
	g.equip(2)
	s.floor_status["kinako_food"] = true
	g.set_effect("protection",19)
	s.sword_kills["zunda"] = 2
	s.items[s.pos] = Items.make("まんじゅう")
	var original: Dictionary = s.duplicate(true)
	expect(g.suspend(),"save new item inventory")
	var g2 := Run.new()
	g2.save_path = test_save
	expect(g2.resume_run(),"resume new inventory")
	eq(g2.s,original,"save bundle/ammo/armor/timers roundtrip")
	expect(g2.drop_bag(1)==false,"occupied floor cannot overwrite loot")
	g2.s.timed.clear()
	g2.s.hp = 2
	g2.receive_damage(66,{"kind":"スイルン"},"melee")
	expect(g2.s.hp==g2.s.max_hp and g2.s.bag[0].contents.is_empty(),"carried orb inside bundle revives")
	var legacy := original.duplicate(true)
	legacy.version = 2
	legacy.bag = [{"kind":"剣","plus":4},{"kind":"盾","plus":3}]
	legacy.gear = {"剣":0,"盾":1}
	legacy.items = {legacy.pos+Vector2i.DOWN: {"kind":"円","amount":40}}
	for key in ["rooms","water","strength","max_strength","hunger_fraction","fast_phase","shot_kind","timed","floor_status","sword_kills"]:
		legacy.erase(key)
	var file := FileAccess.open(test_save,FileAccess.WRITE)
	file.store_var(legacy)
	file.close()
	expect(g2.resume_run() and g2.s.version==Run.VERSION and not g2.s.rooms.is_empty(),"v2 save conversion")
	eq([g2.attack_power(),g2.defense()],[11,6],"legacy generic weapon and shield keep power")
	var legacy1 := legacy.duplicate(true)
	legacy1.version = 1
	legacy1.bag = ["剣","盾"]
	legacy1.items.clear()
	legacy1.hp = 10
	legacy1.max_hp = 15
	file = FileAccess.open(test_save,FileAccess.WRITE)
	file.store_var(legacy1)
	file.close()
	expect(g2.resume_run() and g2.s.version==Run.VERSION,"v1 save conversion")

func tap(key: Key):
	var ev := InputEventKey.new()
	ev.keycode = key
	ev.pressed = true
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	var up := InputEventKey.new()
	up.keycode = key
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()

func open_item(row: int):
	tap(KEY_I)
	eq(app.mode,"menu","I opens menu")
	tap(KEY_J)
	eq(app.mode,"bag","J opens bag")
	for i in row: tap(KEY_S)
	tap(KEY_J)
	eq(app.mode,"item","J opens item commands")

func maybe_capture(name: String):
	if not OS.get_cmdline_user_args().has("visual") or DisplayServer.get_name() == "headless": return
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	eq(image.save_png("user://"+name+".png"),OK,"rendered "+name)

func entrypoint():
	app = Main.instantiate()
	app.game.save_path = test_save + ".entry"
	root.add_child(app)
	await process_frame
	tap(KEY_J)
	eq(app.mode,"play","main.tscn title to play")
	var g: RefCounted = app.game
	eq(g.s.area,"field","start outdoors before the inventory fixture")
	g.start(50)
	var s: Dictionary = g.s
	s.enemies.clear()
	s.items.clear()
	s.pos = Vector2i(6,5)
	s.food = 500
	s.hp = 4
	s.bag = [Items.make("ロングスピア"),Items.make("小さなまんじゅう"),Items.make("きなこ",2),Items.make("識別のバンドル"),{"kind":"鉄の盾","plus":1,"known":false}]
	open_item(0)
	expect("装備する" in app.choices(),"equipment action UI")
	await maybe_capture("irotama-actions")
	tap(KEY_J)
	eq([app.mode,g.gear_item("剣").kind],["play","ロングスピア"],"equips from UI")
	open_item(1)
	tap(KEY_J)
	eq([app.mode,s.hp,s.food],["play",15,798],"eats from UI")
	tap(KEY_L)
	eq(s.bag[1].count,1,"quick-shoot via L")
	open_item(2)
	eq(app.actions().map(func(a): return a[0]),["のぞく","入れる","投げる","置く","名づけ","こじ開ける"],"bundle command order")
	tap(KEY_S)
	tap(KEY_J)
	eq(app.mode,"bundle_put","put opens filter")
	eq(app.choices(),[g.item_name(s.bag[1]),"鉄の盾","戻る"],"excludes equipment and bundles, conceals true ammo name and enhancement")
	tap(KEY_S)
	tap(KEY_J)
	eq(s.bag[2].contents[0].kind,"鉄の盾","identifies through input UI")
	open_item(2)
	tap(KEY_J)
	eq([app.mode,app.cursor,app.choices()],["bundle_contents",0,["鉄の盾+1","戻る"]],"peek opens stored list")
	tap(KEY_J)
	expect("取り出す" in app.choices() and not "装備する" in app.choices(),"stored shield can be retrieved but not equipped")
	await maybe_capture("irotama-contents")
	tap(KEY_J)
	eq([app.mode,s.bag[-1].kind,s.bag[2].used],["play","鉄の盾",0],"retrieve without breaking container")
	open_item(3)
	tap(KEY_S)
	tap(KEY_J)
	eq([app.mode,s.items[s.pos].kind],["play","鉄の盾"],"drop from GUI")
	tap(KEY_I)
	tap(KEY_S)
	tap(KEY_J)
	tap(KEY_J)
	eq([app.mode,s.bag[-1].kind,s.bag[-1].plus],["play","鉄の盾",1],"picks dropped item back up through GUI")
	tap(KEY_I)
	tap(KEY_W)
	tap(KEY_J)
	expect(app.mode=="title" and g.has_save(),"actual menu suspends updated run")
	tap(KEY_J)
	expect(app.mode=="play" and app.game.s.bag[-1].kind=="鉄の盾","actual title resumes exact run")
	DirAccess.remove_absolute(g.save_path)
	app.queue_free()
	await process_frame

func run():
	catalog()
	weapon_and_food()
	shield_and_status()
	shots_and_enemies()
	bundles_and_save()
	await entrypoint()
	DirAccess.remove_absolute(test_save)
	print("BALANCE checks=",cases," failures=",failures)
	quit(1 if failures else 0)
