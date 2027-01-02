extends SceneTree
## 新仕様のデータ、実戦と全ての被ダメージ入口を固定状態で照合。各テストのセーブは一時領域。
const Run = preload("res://dungeon.gd")
const Items = preload("res://items.gd")
const Monsters = preload("res://monsters.gd")
const Main = preload("res://main.tscn")
const ROSTER = [["ずんだもち",5,2,1,2],
	["ずんだもち中",8,4,3,3],
	["ずんだもち大",100,35,20,500],
	["ずんだもち超",400,120,40,1200],
	["きなこもち",10,3,2,5],
	["きなこもち中",23,6,8,50],
	["きなこもち大",80,20,23,400],
	["きなこもち超",300,30,50,2000],
	["あんこもち",20,12,7,45],
	["あんこもち中",34,18,15,125],
	["あんこもち大",125,47,25,600],
	["あんこもち超",450,150,60,6000],
	["くさー",5,7,0,5],
	["くさくさ",40,20,10,200],
	["枯れクサー",111,30,14,250],
	["食虫くさー",500,100,20,4000],
	["うーきーさー",15,9,4,15],
	["うーさーきー",75,21,14,500],
	["ハージーキー",123,33,23,900],
	["フーセンニャン",400,100,30,3000],
	["パイナップルン",18,5,6,30],
	["ブルーパイナップルン",50,30,30,200],
	["枯れパイナップルン",60,34,30,500],
	["腐れパイナップルン",300,80,50,3000],
	["ローン",30,10,5,40],
	["青ローン",40,15,12,80],
	["黄ローン",100,28,22,1000],
	["赤ローン",250,71,33,5000],
	["スイルン",20,6,0,30],
	["パシャルン",80,25,0,450],
	["ドロルン",120,40,0,1002],
	["バチャルン",350,69,2,20000],
	["見習いまんじゅう兵の亡骸",25,18,10,80],
	["まんじゅう兵の亡骸",100,35,25,400],
	["上級まんじゅう兵の亡骸",250,65,50,8000],
	["達人まんじゅう兵の亡骸",600,160,60,100000],
	["やまー子分",25,10,6,100],
	["イエローやまー",33,18,10,200],
	["レッドやまー",60,22,16,400],
	["火山",250,50,30,1000],
	["餅小魚",11,5,0,50],
	["餅魚",26,40,9,600],
	["餅青魚",30,70,10,1000],
	["餅ザメ",255,120,20,8000],
	["カイルン",125,40,20,500],
	["オイルン",130,50,30,600],
	["オウルン",200,70,40,2500],
	["ハマルン",300,300,50,15000],
	["マネキネコ",25,9,12,60],
	["スーパーマネキネコ",50,26,15,200],
	["ウルトラマネキネコ",130,36,25,1300],
	["レジェンダリーマネキネコ",350,65,40,8000],
	["青猫",40,14,10,80],
	["緑猫",80,23,19,200],
	["紫猫",130,33,26,900],
	["ずんだねこる",150,30,30,1500],
	["爆弾まんじゅう",20,10,10,50],
	["TNTまんじゅう",75,17,15,500],
	["ダイナマイトまんじゅう",180,45,38,7000],
	["地雷まんじゅう",400,80,50,30000],
	["フンスト",45,20,10,100],
	["エンスト",70,28,19,300],
	["カエスト",110,36,24,700],
	["スリープキャット",100,20,40,300],
	["スイミンキャット",140,35,22,2000],
	["スネーク",30,15,15,120],
	["スーパースネーク",45,25,20,200],
	["ハイパースネーク",160,45,35,4000],
	["ドリンク",20,5,7,80],
	["ブラウンドリンク",30,10,10,120],
	["グリーンドリンク",35,15,20,500],
	["ストーン",36,17,17,100],
	["ロック",50,25,25,200],
	["アイアン",160,60,36,2900],
	["ダイヤ",200,70,40,4000],
	["モグルン",40,17,10,100],
	["モグラン",107,31,19,300],
	["セン",10,60,60,1000],
	["ボウ",10,100,100,2000],
	["スティック",10,200,200,3000],
	["レインボーまんじゅう",150,40,30,1600],
	["ライトニングまんじゅう",150,55,36,3000],
	["スパークダルマ",120,20,28,1500],
	["ファイアーダルマ",150,30,32,3000],
	["木甲ワラジ",50,10,49,0],
	["鉄甲ワラジ",80,12,60,0],
	["静電気",120,30,25,800],
	["電気",150,45,25,4500]]
var checks := 0
var failures := 0

func _initialize(): run.call_deferred()

func expect(actual: Variant, expected: Variant, label: String):
	checks += 1
	if actual != expected:
		failures += 1
		printerr("FAIL ",label," actual=",actual," expected=",expected)

func arena():
	var g := Run.new()
	g.save_path = "user://combat_dummy_%d.sav" % OS.get_process_id()
	g.start(505)
	var s: Dictionary = g.s
	s.pos = Vector2i(3,7)
	s.face = Vector2i.RIGHT
	s.stairs = Vector2i(35,17)
	s.hazards.clear()
	s.walk = {}
	s.water = {}
	s.rooms = {}
	s.items = {}
	s.enemies = []
	s.traps = {}
	s.allies = []
	s.npcs = []
	s.max_hp = 200
	s.hp = 200
	s.def = 100
	g.rng.seed = 5555
	g.spread = false
	for x in range(1,Run.SIZE.x-1):
		for y in range(1,Run.SIZE.y-1):
			var at := Vector2i(x,y)
			s.walk[at] = true
			s.rooms[at] = 0 if x < 18 else 1
	return g

func stand_in(g, kind: String, p: Vector2i, hp: int) -> Dictionary:
	# 未指定行はテストの合成人形だけに能力を持たせる。自然出現はさせない。
	var e := {"kind":kind,"id":g.s.next_id,"pos":p,"hp":hp,"max_hp":hp,"atk":1,"def":0,"conditions":{}}
	g.s.next_id += 1
	g.s.enemies.append(e)
	return e

func mobile_actor(p: Vector2i, hp: int) -> Dictionary:
	return {"pos":p,"kind":"テスト役","hp":hp,"max_hp":hp,"conditions":{}}

func hit(g, kind: String):
	return g.fire(Items.spec(kind),kind)

func check_catalog():
	expect(Monsters.MONSTERS.size(),88,"completed rows")
	expect(Monsters.PENDING.size(),16,"incomplete rows")
	var found := {}
	for f in range(1,100):
		for name in Monsters.roster(f): found[name]=true
	for row in ROSTER:
		var m: Dictionary = Monsters.MONSTERS.get(row[0],{})
		expect([m.get("hp"),m.get("atk"),m.get("def"),m.get("xp")],row.slice(1),"原表 "+row[0])
		expect(found.has(row[0]),true,"roster "+row[0])
	for name in Monsters.PENDING: expect(found.has(name),false,"no natural spawn "+name)
	for row in [["きなこ",10,20],["大きなきなこ",20,40],["くさ",20,0]]:
		expect([Items.spec(row[0]).damage,Items.spec(row[0]).range],row.slice(1),"damage/range "+row[0])
	for row in [["きなこもち","きなこ",0.02],["きなこもち中","きなこ",0.02],["きなこもち大","大きなきなこ",0.02],["きなこもち超","大きなきなこ",0.02],["食虫くさー","くさ",0.05],["くさー","くさ",0.05]]:
		var loot: Dictionary = Monsters.MONSTERS[row[0]].loot
		expect([loot.kind,loot.count,loot.chance],[row[1],6,row[2]],"drop "+row[0])
	for row in [["魔法の結晶",10,1],["氷の結晶",5,1],["入れ替えの結晶",6,1],["毒の結晶",7,10],["炎の結晶",8,1],["ワープの結晶",6,1]]:
		var stack := Items.make(row[0])
		expect([Items.valid(stack),stack.count,Items.spec(row[0]).min],[true,row[1],row[2]],"stack/gate "+row[0])
	for row in [["ずんだわな",3,1],["きなこわな",5,6],["あんこわな",3,15]]:
		expect([Items.valid(Items.make(row[0])),Items.spec(row[0]).uses,Items.spec(row[0]).min],[true,row[1],row[2]],"trap gear "+row[0])

func check_shield():
	var g = arena()
	g.s.bag = [Items.make("まんじゅうの宝盾")]
	g.s.gear["盾"] = 0
	var shield: Dictionary = g.s.bag[0]
	var other := {"kind":"ストーン"}
	var z := {"kind":"ずんだもち"}
	var k := {"kind":"きなこもち"}
	var a := {"kind":"あんこもち"}
	g.receive_damage(30,z,"melee")
	g.receive_damage(30,other,"melee")
	g.receive_damage(19,a,"melee")
	expect([shield.charge,g.treasure_element(shield)],[49,""],"only specified types count")
	g.receive_damage(3,k,"powder")
	expect([shield.charge,g.treasure_element(shield)],[2,"kinako"],"50 crossing, surplus and last type")
	g.s.turns += 15
	expect(g.treasure_element(shield),"kinako","15 following turns")
	g.s.turns += 1
	expect(g.treasure_element(shield),"","false after 15 full turns")
	g.s.bag[0] = Items.make("ライオットシールド")
	expect(g.receive_damage(10,k,"powder"),0,"riot protects")
	g.s.bag[0] = Items.make("色玉の盾",100)
	for i in 12: expect(g.receive_damage(4,k,"powder"),4,"ordinary shield cannot guard powder")
	g.s.hp = 200
	var shooter: Dictionary = g.spawn("きなこもち超",g.s.pos + Vector2i(3,0))
	g.s.rooms.erase(shooter.pos)
	for i in 8: expect(g.powder(shooter),false,"corridor never fires")

func check_rays():
	var g = arena()
	var s: Dictionary = g.s
	var far: Dictionary = g.spawn("ずんだもち超",s.pos+Vector2i(21,0))
	expect(hit(g,"きなこ"),false,"normal stops at 20")
	hit(g,"大きなきなこ")
	expect(far.hp,380,"large shot reaches farther")
	s.walk.erase(s.pos+Vector2i(1,0))
	var immune: Dictionary = g.spawn("カエスト",s.pos+Vector2i(3,0))
	hit(g,"くさ")
	expect([immune.hp,far.hp],[110,360],"grass pierces wall and immune foe to hit next")
	var reflector: Dictionary = g.spawn("ハージーキー",s.pos+Vector2i(10,0))
	hit(g,"くさ")
	expect([reflector.hp,far.hp],[123,360],"deflector stops even grass")
	s.walk[s.pos+Vector2i(1,0)] = true
	s.enemies = [far]
	s.bag = [Items.make("大きなきなこ",2),Items.make("氷の結晶",2),Items.make("ナイフ",3)]
	s.ammo_equipped = "氷の結晶"
	s.shot_kind = "大きなきなこ"
	expect(g.selected_shot(),1,"readied crystal beats last shot")
	g.throw_item(0)
	expect([s.bag[0].count,far.hp],[1,360],"throw vs shoot: large stack loses one and range 20")
	s.enemies.clear()
	var origin: Vector2i = s.pos
	g.throw_item(2)
	expect([s.items[origin+Vector2i(20,0)].kind,s.items[origin+Vector2i(20,0)].plus],["ナイフ",3],"normal item lands exactly at 20, preserves enhancement")
	# 1発で倒した場合の経験値・消費・ターンはそれぞれ1回。
	s.bag=[Items.make("魔法の結晶",2)]
	var target: Dictionary = g.spawn("ずんだもち",s.pos+Vector2i.RIGHT)
	var before: int = s.turns
	g.shoot(0)
	expect([s.bag[0].count,s.xp,s.enemies.has(target),s.turns-before],[1,2,false,1],"single crystal defeat has one XP credit, charge and action")

func check_crystals():
	var g = arena()
	var s: Dictionary = g.s
	var e: Dictionary = g.spawn("ずんだもち超",s.pos+Vector2i(2,0))
	hit(g,"魔法の結晶")
	expect(e.hp,385,"magic fixed damage")
	hit(g,"氷の結晶")
	s.turns = 21
	expect(g.enemy_can_act(e),false,"ice indefinitely freezes even past slow duration")
	g.enemy_harmed(e,1,true)
	expect([g.enemy_can_act(e),g.is_enemy_slow(e)],[true,false],"damage thaws after 15 without residual slow")
	hit(g,"氷の結晶")
	var before: Vector2i = s.pos
	var target: Vector2i = e.pos
	hit(g,"入れ替えの結晶")
	expect([s.pos,e.pos,e.conditions.has("frozen"),g.is_enemy_slow(e)],[target,before,false,true],"swap thaws, keeps initial slow")
	s.turns += 14
	expect(g.is_enemy_slow(e),true,"slow at age14")
	s.turns += 1
	expect(g.is_enemy_slow(e),false,"slow ends at age15")
	s.pos = before
	e.pos = target
	hit(g,"毒の結晶")
	for i in 10:
		expect(g.is_enemy_slow(e),true,"poison slow turn "+str(i))
		g.process_world_status()
		s.turns += 1
	g.process_world_status()
	expect([e.hp,g.is_enemy_slow(e)],[284,false],"100 poison damage, 10 ticks")
	s.face = Vector2i.DOWN
	s.walk.erase(s.pos+Vector2i(0,4))
	var pre_warp: Vector2i = s.pos
	g.s.bag = [Items.make("ワープの結晶",2)]
	g.shoot(0)
	expect([s.pos,s.bag[0].count],[pre_warp+Vector2i(0,3),1],"warp before wall and consumes exactly one")
	var g2 = arena()
	var b: Dictionary = g2.s
	var seed_enemy: Dictionary = g2.spawn("ずんだもち超",b.pos+Vector2i(1,0))
	# プレイヤー→仲間→NPC→敵という折れた鎖。孤立した敵に飛び火しない。
	var ally := mobile_actor(b.pos+Vector2i(0,1),100)
	var npc := mobile_actor(b.pos+Vector2i(-1,2),100)
	b.allies = [ally]
	b.npcs = [npc]
	var end: Dictionary = g2.spawn("ずんだもち超",b.pos+Vector2i(0,3))
	var apart: Dictionary = g2.spawn("ずんだもち大",b.pos+Vector2i(5,5))
	hit(g2,"炎の結晶")
	expect([seed_enemy.hp,b.hp,ally.hp,npc.hp,end.hp,apart.hp],[380,180,80,80,380,100],"transitive chain once including non-enemy actors")
	for i in 12:
		g2.process_world_status()
		b.turns += 1
	expect([seed_enemy.hp,b.hp,ally.hp,npc.hp,end.hp,apart.hp],[330,130,30,30,330,100],"all receive exactly ten later burn ticks")

func check_monsters():
	for row in [["爆弾まんじゅう",75],["TNTまんじゅう",67],["ダイナマイトまんじゅう",50],["地雷まんじゅう",10]]:
		var g = arena()
		var s: Dictionary = g.s
		s.hp = 100
		var bomb := stand_in(g,row[0],s.pos+Vector2i.RIGHT,20)
		var other: Dictionary = g.spawn("ずんだもち大",bomb.pos+Vector2i(1,1))
		var npc := mobile_actor(bomb.pos+Vector2i.UP,100)
		var ally := mobile_actor(bomb.pos+Vector2i.DOWN,100)
		s.allies=[ally]
		s.npcs=[npc]
		g.enemy_harmed(bomb,15,false)
		expect([bomb.hp,other.hp],[5,100],"no burst above threshold")
		g.enemy_harmed(bomb,1,false)
		expect([s.enemies.has(bomb),s.hp,other.hp,npc.hp,ally.hp],[false,row[1],row[1],row[1],row[1]],"20% blast "+row[0])
	var g = arena()
	var c: Vector2i = g.s.pos+Vector2i(2,0)
	var victim: Dictionary = g.spawn("ずんだもち超",c)
	var healer: Dictionary = g.spawn("ドリンク",c+Vector2i.ONE)
	g.enemy_harmed(victim,85,false)
	expect(victim.hp,335,"20 aura actual hit at diagonal")
	g.enemy_harmed(healer,5,false)
	expect(healer.hp,15,"doesn't heal self")
	healer.kind = "ブラウンドリンク"
	g.enemy_harmed(victim,70,false)
	expect(victim.hp,325,"60 aura")
	healer.kind = "グリーンドリンク"
	healer.pos = c+Vector2i(7,2)
	g.enemy_harmed(victim,100,false)
	expect(victim.hp,305,"same room +80")
	g.s.rooms[healer.pos] = 99
	g.enemy_harmed(victim,20,false)
	expect(victim.hp,285,"different room no heal")
	healer.kind = "ヒールドリンク"
	g.enemy_harmed(victim,200,false)
	expect(victim.hp,400,"entire floor full heal")
	g.enemy_harmed(victim,600,false)
	expect(g.s.enemies.has(victim),false,"lethal hits not revived")

func check_traps():
	var g = arena()
	var s: Dictionary = g.s
	var p: Vector2i = s.pos
	s.items[p] = Items.make("きなこわな")
	expect(g.take(),true,"pickup inert trap")
	expect([s.traps.size(),s.items.size(),s.bag.size()],[0,0,1],"pickup never arms")
	g.set_effect("speed",10)
	expect(g.drop_bag(0),true,"place trap")
	expect([s.turns,s.traps[p].uses,s.bag.size(),s.items.has(p)],[1,5,0,false],"placement exactly one full turn even with speed")
	s.timed.clear()
	g.move(Vector2i.UP,false)
	g.move(Vector2i.DOWN,false)
	expect([s.hp,s.traps[p].uses],[200,5],"player walks over without spending a charge")
	s.pos = p+Vector2i.UP
	for i in 5:
		var enemy: Dictionary = g.spawn("ずんだもち超",p)
		g.trigger_enemy_trap(enemy)
		expect(enemy.hp,350,"kinako trap 50 even vs defense")
		s.enemies.erase(enemy)
	expect(s.traps.has(p),false,"five uses then gone")
	s.traps[p]={"kind":"ずんだわな","uses":3}
	for i in 3:
		var prey: Dictionary = g.spawn("ずんだもち大",p)
		g.trigger_enemy_trap(prey)
		expect(s.enemies.has(prey),false,"turn to food")
	expect([s.traps.has(p),s.items.size()],[false,3],"three zunda uses produce three distinct food")
	for item in s.items.values(): expect(item.kind,"ずんだもち","edible kind")
	s.items = {}
	s.traps[p] = {"kind":"きなこわな","uses":1}
	expect(g.free_drop_cells(p).has(p),false,"bundle/loot never hides armed trap")
	s.bag = [{"kind":"識別のバンドル","used":1,"contents":[Items.make("ナイフ",2)]}]
	s.pos = p
	expect(g.drop_bag(0,0),false,"cannot drop a stored item onto an armed trap")
	expect(g.throw_item(0,0),true,"can throw a stored item past the trap")
	expect([s.items.has(p),s.traps.has(p),s.items.size(),s.bag[0].used],[false,true,1,0],"throw lands elsewhere and frees one slot")
	s.pos = p+Vector2i.UP
	s.traps[p]={"kind":"あんこわな","uses":3}
	var fast: Dictionary = g.spawn("青猫",p)
	g.trigger_enemy_trap(fast)
	var t: int = s.turns
	for i in 20:
		expect([g.enemy_can_act(fast),g.enemy_move_budget(fast)],[i%2==1,1],"permanent slow even for fast enemy")
		s.turns += 1
	s.enemies.clear()
	var boss: Dictionary = g.spawn("あんこもち大",p)
	boss.boss = true
	g.trigger_enemy_trap(boss)
	s.turns += 14
	expect(g.is_enemy_slow(boss),true,"boss slow turn 15")
	s.turns += 1
	expect(g.is_enemy_slow(boss),false,"boss recovers")
	expect(s.turns,t+35,"world turn clock")

func tap(key: Key):
	var ev := InputEventKey.new()
	ev.keycode=key
	ev.pressed=true
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	var up := InputEventKey.new()
	up.keycode=key
	Input.parse_input_event(up)
	Input.flush_buffered_events()

func scene_input():
	var app = Main.instantiate()
	var g = arena()
	app.game = g
	root.add_child(app)
	await process_frame
	app.show_mode("play")
	var s: Dictionary = g.s
	var target: Dictionary = g.spawn("ずんだもち超",s.pos+Vector2i(2,0))
	var original_pos: Vector2i = target.pos
	s.bag = [Items.make("氷の結晶",3)]
	s.ammo_equipped = "氷の結晶"
	var known_before: bool = g.item_known(s.bag[0])
	tap(KEY_L)
	expect([s.turns,s.bag[0].count,target.pos,g.enemy_can_act(target),g.item_known(s.bag[0])],[1,2,original_pos,false,known_before],"actual scene L freezes in place, consumes one, does not identify")
	s.bag = [Items.make("きなこわな")]
	s.ammo_equipped = ""
	s.enemies.clear()
	var origin: Vector2i = s.pos
	tap(KEY_I)
	tap(KEY_J)
	tap(KEY_J)
	expect([app.mode,app.actions()[0][1]],["item","drop"],"I→持ち物→未識別罠の設置")
	tap(KEY_J)
	expect([app.mode,s.traps.has(origin),s.turns],["play",true,2],"scene confirms trap and spends one turn")
	target = g.spawn("ずんだもち超",origin+Vector2i.RIGHT)
	# 次の押下は前のアイテム演出を終えた後（実プレイのキー間隔）。
	await create_timer(app.walk_len+.08).timeout
	tap(KEY_A)
	expect([s.pos,target.pos,target.hp,s.traps[origin].uses],[origin+Vector2i.LEFT,origin,350,4],"player leaves safely, pursuing monster steps onto trap exactly once")
	# 棘で相討ちした場合、撃破経験値によるレベルアップで死を打ち消さない。
	s.enemies.clear()
	var thorn: Dictionary = g.spawn("パイナップルン",s.pos+Vector2i.RIGHT)
	thorn.hp = 1
	s.hp = 2
	s.atk = 300
	s.face = Vector2i.RIGHT
	tap(KEY_J)
	expect([s.hp,s.enemies.has(thorn),app.game.s.area,app.mode],[0,false,"field","play"],"actual J double knockout returns to field once")
	app.queue_free()
	await process_frame

func safe_save_resume():
	var g = arena()
	var s: Dictionary = g.s
	s.regen = 0
	s.traps[s.pos+Vector2i.LEFT] = {"kind":"きなこわな","uses":2}
	var e: Dictionary = g.spawn("ずんだもち超",s.pos+Vector2i(2,0))
	g.apply_crystal("poison",e)
	g.apply_crystal("ice",e)
	g.apply_crystal("flame",e)
	g.process_world_status()
	s.turns += 1
	expect(g.suspend(),true,"save partly used trap and timed effects")
	var second := Run.new()
	second.save_path = g.save_path
	if second.resume_run():
		expect([second.s.traps,second.s.enemies[0].conditions],[s.traps,e.conditions],"save preserves exact charges and elapsed turns")
		second.process_world_status()
		expect(second.s.enemies[0].hp,e.hp-15,"next turn after resume applies one burn and one poison tick")
	else: expect(false,true,"resume saved battle")
	if FileAccess.file_exists(g.save_path): DirAccess.remove_absolute(g.save_path)

func run():
	check_catalog()
	check_shield()
	check_rays()
	check_crystals()
	check_monsters()
	check_traps()
	safe_save_resume()
	await scene_input()
	print("EXPEDITION COMBAT checks=",checks," failures=",failures)
	quit(1 if failures else 0)
