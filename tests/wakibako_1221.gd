extends SceneTree
## 2026-12-21 の要望：バンドルの「のぞく」、探索済みだけの小地図、湧きの間隔、
## 初期の敵6〜9体、床落ち5〜7個、ダメージ・回復の数値。
const Run = preload("res://dungeon.gd")
const Items = preload("res://items.gd")
const Main = preload("res://main.tscn")
var failures := 0
var cases := 0
var test_save := "user://wakibako_1221_%d.sav" % OS.get_process_id()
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

## 部屋0（x1〜10）と部屋1（x20〜30）を、y=4の通路（x11〜19）でつないだ固定マップ。
func fixture() -> RefCounted:
	var g := Run.new()
	g.save_path = test_save
	g.rng.seed = 1221
	g.spread = false
	g.start(17)
	var s: Dictionary = g.s
	for key in ["items","enemies","walk","rooms","water","traps"]: s[key].clear()
	for x in range(1,31):
		for y in range(1,9):
			var p := Vector2i(x,y)
			if x <= 10:
				s.walk[p] = true
				s.rooms[p] = 0
			elif x >= 20:
				s.walk[p] = true
				s.rooms[p] = 1
			elif y == 4:
				s.walk[p] = true
	s.pos = Vector2i(3,4)
	s.stairs = Vector2i(28,7)
	s.face = Vector2i.RIGHT
	s.scent = []
	s.max_hp = 500
	s.hp = 500
	s.regen = -10000000
	s.water[Vector2i(13,3)] = true
	g.nav_cache.clear()
	g.reset_exploration()
	return g

func pop(at: Vector2i, amount: int, heal := false) -> Dictionary:
	return {"pos":at, "amount":amount, "heal":heal}

func spawn_pace():
	var floors := [1,2,3,36,37,38,39,40,99]
	eq(floors.map(func(f): return Run.spawn_interval(f)),[40,40,30,30,50,50,50,30,30],"spawn interval by floor")
	for row in [[1,40],[3,30],[37,50],[40,30]]:
		var g := fixture()
		g.s.floor = row[0]
		for i in row[1]-1: g.wait_turn()
		expect(g.s.enemies.is_empty(),"floor %d: no spawn before turn %d" % row)
		g.wait_turn()
		eq(g.s.enemies.size(),1,"floor %d: one spawn on turn %d" % row)
	var full := fixture()
	while full.s.enemies.size() < 15: expect(full.spawn_floor_enemy(full.rng),"fill to the cap")
	expect(not full.spawn_floor_enemy(full.rng) and full.s.enemies.size() == 15,"cap stays 15")

func generation():
	var g := Run.new()
	var enemy_counts := {}
	var tool_counts := {}
	var total := 0
	var floors := 300
	for i in floors:
		g.start(i)
		if i % 3 == 1:
			g.s.floor = 5 + i % 40
			g.generate()
		var tools := 0
		var coins := 0
		for item in g.s.items.values():
			if item.kind == "円": coins += 1
			else: tools += 1
		enemy_counts[g.s.enemies.size()] = true
		tool_counts[tools] = true
		total += tools
		expect(g.s.enemies.size() >= 6 and g.s.enemies.size() <= 9,"6-9 starting enemies, seed %d: %d" % [i,g.s.enemies.size()])
		expect(tools >= 5 and tools <= 7,"5-7 floor tools, seed %d: %d" % [i,tools])
		expect(coins >= 1 and coins <= 3,"money stays a separate 1-3, seed %d: %d" % [i,coins])
	eq(enemy_counts.size(),4,"6, 7, 8 and 9 enemies all occur")
	eq(tool_counts.size(),3,"5, 6 and 7 tools all occur")
	var mean := float(total) / floors
	expect(mean > 5.7 and mean < 6.3,"floor tool average near 6: %.2f" % mean)

func exploration():
	var g := fixture()
	var s: Dictionary = g.s
	expect(g.s.explored.has(Vector2i(1,1)) and g.s.explored.has(Vector2i(10,8)),"whole starting room is known on arrival")
	expect(g.s.explored.has(Vector2i(11,4)),"room entrance is known with the room")
	expect(not g.s.explored.has(Vector2i(12,4)) and not g.s.explored.has(Vector2i(20,4)),"corridor and far room are unknown")
	s.pos = Vector2i(11,4)
	for i in 2: expect(g.move(Vector2i.RIGHT,false),"walk the corridor")
	expect(g.s.explored.has(Vector2i(14,4)) and g.s.explored.has(Vector2i(13,3)),"corridor reveals one tile around")
	expect(not g.s.explored.has(Vector2i(15,4)),"corridor reveals no further")
	s.items[Vector2i(14,4)] = Items.make("まんじゅう")
	s.items[Vector2i(25,2)] = Items.make("まんじゅう")
	expect(g.s.explored.has(Vector2i(14,4)) and not g.s.explored.has(Vector2i(25,2)),"tools show only on explored tiles")
	expect(not g.s.explored.has(s.stairs),"stairs hidden until explored")
	expect(g.map_in_sight(Vector2i(14,4)) and not g.map_in_sight(Vector2i(15,4)),"corridor sight is one tile")
	expect(not g.map_in_sight(Vector2i(5,4)),"explored room behind is not in sight")
	s.pos = Vector2i(19,4)
	expect(g.move(Vector2i.RIGHT,false),"enter the far room")
	expect(g.s.explored.has(Vector2i(30,8)) and g.s.explored.has(Vector2i(25,1)) and g.s.explored.has(s.stairs),"room is known on entry")
	expect(g.map_in_sight(Vector2i(30,8)) and g.map_in_sight(Vector2i(19,4)),"sight covers the room and its entrance")
	expect(not g.map_in_sight(Vector2i(17,4)) and not g.map_in_sight(Vector2i(5,4)),"sight stops outside the room")
	expect(g.s.explored.has(Vector2i(5,4)),"earlier rooms stay on the map")
	# 中断・再開で残り、記録のないversion 4のセーブも現在地から作り直して読める。
	expect(g.suspend(),"save with exploration")
	var other := Run.new()
	other.save_path = test_save
	expect(other.resume_run() and other.s.explored == s.explored,"exploration survives resume")
	var old: Dictionary = s.duplicate(true)
	old.erase("explored")
	var f := FileAccess.open(test_save,FileAccess.WRITE)
	f.store_var(old)
	f.close()
	expect(other.resume_run(),"save without exploration still loads")
	expect(other.s.explored.has(Vector2i(30,8)) and not other.s.explored.has(Vector2i(5,4)),"missing exploration is rebuilt from the current room")
	DirAccess.remove_absolute(test_save)
	g.s.pos = g.s.stairs
	expect(g.descend() and g.s.explored.has(g.s.pos),"new floor starts with its first room")
	var cells := 0
	for p in g.s.walk:
		if g.s.explored.has(p): cells += 1
	expect(cells < g.s.walk.size(),"new floor forgets the last one")
	var field := Run.new()
	field.start_field(3)
	expect(field.s.explored.has(Vector2i(9,9)) and field.map_in_sight(Vector2i(9,9)),"field map stays fully shown")
	field.save_path = test_save
	field.s.explored.clear()
	expect(field.suspend() and field.resume_run() and field.s.explored.size()==100,"restore the field from an older empty exploration record")
	DirAccess.remove_absolute(test_save)

func numbers():
	var g := fixture()
	var changes := []
	g.hp_changed.connect(func(actor: Dictionary, delta: int):
		changes.append(pop(actor.pos,absi(delta),delta > 0)))
	var s: Dictionary = g.s
	var e: Dictionary = g.spawn("ずんだもち",s.pos+Vector2i.RIGHT)
	g.enemy_harmed(e,3,true)
	eq(changes,[pop(e.pos,3)],"enemy damage number")
	changes.clear()
	g.enemy_harmed(e,99,true)
	eq(changes,[pop(e.pos,2)],"overkill shows the HP actually lost")
	changes.clear()
	eq(g.receive_damage(7,{},"fire"),7,"player takes 7")
	eq(changes,[pop(s.pos,7)],"player damage number")
	s.hp = 490
	s.bag = [Items.make("小さなまんじゅう"),Items.make("小さなまんじゅう")]
	changes.clear()
	expect(g.eat(0),"eat while hurt")
	eq(changes,[pop(s.pos,10,true)],"healing number is clipped at max HP")
	changes.clear()
	expect(g.eat(0) and changes.is_empty(),"no number when nothing was healed")
	s.hp = 100
	s.regen = 0
	for i in 3: g.wait_turn()
	eq(s.hp,115,"natural recovery heals five per turn")
	eq(changes,[pop(s.pos,5,true),pop(s.pos,5,true),pop(s.pos,5,true)],"natural recovery shows each actual gain")
	changes.clear()
	s.food = 0
	g.wait_turn()
	eq(changes,[pop(s.pos,1)],"hunger damage number")
	s.food = 500
	s.max_hp = 15
	s.hp = 10
	s.xp = 9
	e = g.spawn("ずんだもち",s.pos+Vector2i.RIGHT)
	changes.clear()
	g.enemy_harmed(e,99,true)
	eq(changes,[pop(e.pos,5),pop(s.pos,3,true)],"level-up recovery number")
	s.allies = [{"pos":Vector2i(5,5),"hp":10,"max_hp":10,"conditions":{}}]
	changes.clear()
	g.hurt_actor({"group":"allies","actor":s.allies[0]},4,{},"fire",true)
	eq(changes,[pop(Vector2i(5,5),4)],"ally damage number")
	s.allies.clear()
	s.bag = [{"kind":"色玉"}]
	s.max_hp = 15
	s.hp = 3
	changes.clear()
	g.receive_damage(50,{},"fire")
	eq([s.hp,changes],[15,[pop(s.pos,3),pop(s.pos,15,true)]],"orb revival shows loss, then full recovery")


func stock(kind: String, contents: Array) -> Dictionary:
	var bundle := Items.make(kind)
	bundle.contents = contents
	bundle.used = contents.size()
	return bundle

func bundle_rules():
	var g := fixture()
	var s: Dictionary = g.s
	s.hp = 450
	var big := stock("大きなバンドル",[Items.make("小さなまんじゅう"),Items.make("きなこ",2),Items.make("ずんだわな"),
		Items.make("木の刃",1),Items.make("力のまんじゅう")])
	s.bag = [big]
	var t: int = s.turns
	expect(g.eat(0,0),"eat inside a bundle")
	eq([s.hp,big.used,big.contents[0].kind,s.bag.size()],[475,4,"きなこ",1],"eaten item leaves the bundle, bag untouched")
	expect(g.shoot(0,0),"shoot from inside a bundle")
	eq([big.contents[0].count,big.used],[1,4],"stack shrinks in place")
	expect(g.shoot(0,0),"shoot the last one")
	eq([big.used,big.contents[0].kind],[3,"ずんだわな"],"spent stack frees its slot")
	expect(g.drop_bag(0,0) and s.traps.has(s.pos),"trap is set straight from the bundle")
	eq([big.used,big.contents.size()],[2,2],"set trap leaves the bundle")
	expect(g.throw_item(0,0),"throw from inside a bundle")
	var thrown := []
	for item in s.items.values(): thrown.append(item.kind)
	eq([thrown,big.used],[["木の刃"],1],"thrown item lands on the floor")
	expect(not g.equip(0) and not g.ready_ammo(0,0) and big.used == 1,"no equipping inside a bundle")
	expect(g.get_bundle(0,0),"take out")
	eq([s.bag.size(),s.bag[1].kind,big.used,big.contents.size()],[2,"力のまんじゅう",0,0],"taken item returns to the bag")
	eq(s.turns,t+6,"each use costs one turn")
	expect(not g.eat(0,0) and not g.eat(1,0),"nothing there, or not a bundle")
	# 持ち物が満杯でも、中の道具はそのまま使える。
	big = stock("バンドル",[Items.make("小さなまんじゅう")])
	s.bag = [big]
	while s.bag.size() < Run.BAG_LIMIT: s.bag.append(Items.make("木の刃"))
	s.hp = 450
	expect(g.eat(0,0) and s.hp == 475 and big.used == 0,"full bag does not block using stored items")
	# 変化・識別・合成後の中身も、選択したバンドルから直接使える。
	s.traps.clear()
	for kind in ["識別のバンドル","魔法のバンドル","合成のバンドル"]:
		var bundle := stock(kind,[Items.make("小さなまんじゅう"),Items.make("氷の結晶",2)])
		s.bag = [bundle]
		expect(g.shoot(0,1) and bundle.contents[1].count == 1,kind+" shoot")
		expect(g.eat(0,0) and bundle.used == 1,kind+" eat")
		expect(g.get_bundle(0,0) and bundle.used == 0 and s.bag[1].count == 1,kind+" retrieve")
		var gear := stock(kind,[Items.make("鉄の盾",1),Items.make("木の刃",2)])
		s.bag = [gear]
		s.items.clear()
		expect(not g.equip(0) and s.gear["盾"] == -1,kind+" cannot equip from inside")
		expect(g.drop_bag(0,0) and s.items[s.pos].plus == 1,kind+" drop")
		expect(g.throw_item(0,0) and gear.used == 0 and s.items.size() == 2,kind+" throw")
	s.bag = [stock("バンドル",[Items.make("小さなまんじゅう"),Items.make("氷の結晶",2)])]
	expect(g.name_item(0,"こおり",1) and g.item_name(Items.make("氷の結晶",3)) == "こおり ×3","naming from inside a bundle is per kind")
	expect(not g.name_item(0,"x",0) and not g.name_item(0,"x",5),"known or missing items cannot be named")

func labels(rows: Array) -> Array:
	return rows.map(func(row): return row[0])

func screens():
	app = Main.instantiate()
	app.game.save_path = test_save
	root.add_child(app)
	await process_frame
	var g: RefCounted = app.game
	g.start(50)
	app.show_mode("play")
	var s: Dictionary = g.s
	s.enemies.clear()
	s.items.clear()
	for kind in ["バンドル","大きなバンドル","魔法のバンドル","識別のバンドル","合成のバンドル"]:
		s.bag = [Items.make(kind)]
		app.item_index = 0
		app.show_mode("item")
		eq(labels(app.actions()),["のぞく","入れる","投げる","置く","名づけ","こじ開ける"],kind+" command order")
	s.bag = [stock("バンドル",[Items.make("小さなまんじゅう"),Items.make("氷の結晶",2)]),Items.make("木の刃")]
	s.hp = 4
	app.item_index = 0
	app.show_mode("item")
	app.choose()
	eq(app.mode,"bundle_contents","のぞく opens the contents")
	eq(app.choices(),["小さなまんじゅう",g.item_name(s.bag[0].contents[1]),"戻る"],"contents and back")
	app.cursor = 1
	app.choose()
	eq([app.mode,app.content_index],["bundle_item",1],"picking a stored item opens its commands")
	eq(labels(app.actions()),["取り出す","撃つ","装填する（L）","置く","投げる","名づけ"],"stored crystal commands")
	app.back()
	eq([app.mode,app.cursor],["bundle_contents",1],"back returns to the same row")
	app.cursor = 0
	app.choose()
	eq(labels(app.actions()),["取り出す","食べる","置く","投げる"],"stored food commands")
	app.cursor = 1
	app.choose()
	eq([app.mode,s.hp,s.bag[0].used,s.bag[0].contents.size(),s.bag.size()],["play",15,1,1,2],"eats inside the bundle from the UI")
	expect(app.hp_numbers.size() == 1 and app.hp_numbers[0].delta == 11 and is_same(app.hp_numbers[0].actor,s),"green +11 reaches the screen layer")
	app.after_turn()
	eq(app.hp_numbers.size(),1,"numbers are handed over once")
	app.item_index = 0
	app.show_mode("bundle_contents",1)
	app.choose()
	eq([app.mode,app.cursor],["item",0],"back goes to the bundle commands")
	app.choose()
	eq(app.mode,"bundle_contents","peek returns to the contents")
	app.choose()
	app.cursor = labels(app.actions()).find("名づけ")
	app.choose()
	eq(app.mode,"name","name a stored item")
	app.submit_name("こおり")
	eq([app.mode,g.item_name(s.bag[0].contents[0])],["bundle_contents","こおり ×2"],"stored item takes the name")
	s.pos = s.stairs
	app.show_mode("stairs")
	app.choose()
	expect(s.floor==2 and app.hp_numbers.is_empty(),"numbers are cleared between floors")
	app.queue_free()
	await process_frame

func run():
	spawn_pace()
	generation()
	exploration()
	numbers()
	bundle_rules()
	await screens()
	DirAccess.remove_absolute(test_save)
	print("WAKIBAKO 1221 checks=",cases," failures=",failures)
	quit(1 if failures else 0)
