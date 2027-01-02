extends SceneTree

const Run = preload("res://dungeon.gd")
const Monsters = preload("res://monsters.gd")
const Main = preload("res://main.tscn")
var app
var failures := 0
var save_file := "user://test_%s.sav" % OS.get_process_id()

func _initialize():
	run.call_deferred()

func check(ok: bool, detail: String):
	if not ok:
		failures += 1
		printerr("FAIL ", detail)

func key(k, down=true):
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(k):
	key(k)
	key(k,false)

func shot(id):
	if DisplayServer.get_name()=="headless": return
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image.save_png("res://preview/"+id+".png")==OK,"save preview")

func launch():
	app = Main.instantiate()
	app.game.save_path = save_file
	app.options.path = ""
	root.add_child(app)
	await process_frame

func maps():
	var game := Run.new()
	game.save_path = save_file
	for i in 100:
		game.start(i)
		var s = game.s
		var reached := {s.pos:true}
		var q := [s.pos]
		while not q.is_empty():
			var p = q.pop_back()
			for d in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]:
				if not reached.has(p+d) and s.walk.has(p+d):
					q.append(p+d)
					reached[p+d] = true
		check(reached.size()==s.walk.size() and reached.has(s.stairs),"reachability")
		var used := {s.pos:true, s.stairs:true}
		for e in s.enemies:
			check(reached.has(e.pos) and not used.has(e.pos),"enemy spawn")
			used[e.pos] = true
		for p in s.items: check(reached.has(p) and not used.has(p),"loot spawn")
	# 深い階も含めて、出現テーブルどおりに生成されるか。
	for f in range(1, 21):
		game.start(f * 7)
		game.s.floor = f
		game.generate()
		var allowed := Monsters.roster(f)
		for e in game.s.enemies:
			check(e.kind in allowed, "table floor %d: %s" % [f, e.kind])
			check(game.s.walk.has(e.pos) or (game.s.water.has(e.pos) and Monsters.MONSTERS[e.kind].get("swim",false)), "spawn on usable terrain")
	check(Monsters.roster(1) == ["ずんだもち","ずんだもち中","きなこもち","くさー"], "roster 1")
	check("やまー子分" in Monsters.roster(4) and "ドリンク" in Monsters.roster(6), "updated roster names")
	check(Monsters.roster(17) == ["緑猫","スーパースネーク","エンスト","まんじゅう兵の亡骸","レッドやまー","うーさーきー","火山","ブルーパイナップルン","スリープキャット"] and "餅小魚" in Monsters.roster(18), "completed roster and deep roster")
	print("100 maps + tables checked")

## An explicit open training room for combat/input regressions; generation is tested separately.
func training_room(g):
	var s: Dictionary = g.s
	s.hazards.clear()
	s.walk.clear()
	s.water.clear()
	s.rooms.clear()
	s.items.clear()
	s.enemies.clear()
	g.nav_cache.clear()
	for x in range(1,28):
		for y in range(1,16):
			var p:=Vector2i(x,y)
			s.walk[p]=true
			s.rooms[p]=0
	s.pos=Vector2i(6,6)
	s.stairs=Vector2i(21,8)

func fight(g, kind: String, at: Vector2i) -> Dictionary:
	g.s.enemies.clear()
	var e: Dictionary = g.spawn(kind, at)
	g.s.face = at - g.s.pos
	return e

func monsters():
	var g := Run.new()
	g.save_path = save_file
	g.spread = false
	g.rng.seed = 390572
	g.start(3)
	training_room(g)
	var s = g.s
	# レベルとHP：Lv1=15、以後+3。
	check(s.max_hp == 15 and s.hp == 15, "lv1 hp")
	s.xp = 29
	var e := fight(g, "ずんだもち", s.pos + Vector2i.RIGHT)
	e.hp = 1
	g.attack()
	check(s.level == 3 and s.max_hp == 21, "lv3 hp 21: lv %d max %d" % [s.level, s.max_hp])
	for lv in [1,2,3,4,10]: check(Run.max_hp_for(lv) == 12 + 3*lv, "hp formula")
	# 掛け算式のダメージ
	check(g.hit_damage(4, 1) == 4 and g.hit_damage(7, 7) == 4 and g.hit_damage(1, 50) == 1, "damage")
	# パイナップルン：与えたダメージの1/4（切り捨て）を受ける
	s.hp = 21
	s.atk = 20
	e = fight(g, "パイナップルン", s.pos + Vector2i.RIGHT)
	var dealt := g.hit_damage(g.attack_power(), 6)
	e.hp = 999
	g.s.enemies[0].atk = 0
	g.attack()
	check(s.hp == 21 - dealt/4 + 1 - 1, "thorns hp %d dealt %d" % [s.hp, dealt])
	# スイルン：攻撃すると25%で装備中の剣が-1
	s.bag = [{"kind":"剣","plus":3}]
	s.gear["剣"] = 0
	s.hp = 999
	var drops := 0
	for i in 40:
		s.bag[0].plus = 3
		e = fight(g, "スイルン", s.pos + Vector2i.RIGHT)
		e.hp = 999
		e.atk = 0
		g.attack()
		if s.bag[0].plus == 2: drops += 1
	check(drops >= 4 and drops <= 20, "rust chance %d/40" % drops)
	# スイルンは壁の中を抜けて寄ってくる
	s.hp = 99
	s.max_hp = 99
	var wall := Vector2i(-1, -1)
	for c in s.walk:
		for d in [Vector2i(2,0), Vector2i(-2,0), Vector2i(0,2), Vector2i(0,-2)]:
			if s.walk.has(c) and not s.walk.has(c + d/2) and Run.new().in_bounds(c + d) and not s.walk.has(c+d):
				s.pos = c
				wall = c + d
	if wall.x >= 0:
		e = fight(g, "スイルン", wall)
		# A corridor monster no longer knows an unseen player two tiles away. Test only traversal here.
		g.approach(e,s.pos,g.nav(s.pos))
		check(g.distance(e.pos, s.pos) == 1, "float through wall toward known destination")

	# ローン：背後に仲間がいると、地面を潜ってプレイヤーの反対側へ。
	s.pos = s.stairs
	e = fight(g, "ローン", s.pos + Vector2i.RIGHT)
	g.spawn("ずんだもち", s.pos + Vector2i(2,0))
	check(g.flank(e) and e.pos == s.pos + Vector2i.LEFT, "dragon flank")
	# きなこもち：一直線上から盾を貫通する粉
	s.bag = [{"kind":"盾","plus":10}]
	s.gear = {"剣": -1, "盾": 0}
	s.pos = g.s.stairs
	var line := Vector2i.ZERO
	for d in Run.DIRS:
		if g.passable(s.pos,d) and g.passable(s.pos+d,d) and g.passable(s.pos+d*2,d) and s.rooms.has(s.pos+d*3): line = d
	check(line != Vector2i.ZERO, "line for powder")
	var hits := 0
	for i in 30:
		s.hp = 99
		e = fight(g, "きなこもち", s.pos + line*3)
		g.end_turn()
		if s.hp == 99 - g.hit_damage(3, s.def): hits += 1
	check(hits > 5, "powder ignores shield %d/30" % hits)
	# マネキネコ：お金を盗んで攻撃、倒すと落とす
	s.gold = 300
	s.pos = g.s.stairs
	e = fight(g, "マネキネコ", s.pos + Vector2i.LEFT)
	g.end_turn()
	check(s.gold == 100 and e.loot == 200 and g.distance(e.pos, s.pos) == 1, "cat steals and stays")
	e.pos = s.pos + Vector2i.LEFT
	e.hp = 1
	s.face = Vector2i.LEFT
	g.attack()
	var dropped := 0
	for p in s.items:
		if s.items[p].kind == "円" and s.items[p].amount == 200: dropped += 1
	check(s.enemies.is_empty() and dropped == 1, "steal drop")
	# 速度：2倍速2回攻撃は1ターンに2回、鈍足は2ターンに1回
	s.hp = 999
	s.max_hp = 999
	s.gear = {"剣": -1, "盾": -1}
	e = fight(g, "食虫くさー", s.pos + Vector2i.RIGHT)
	e.atk = 10
	g.end_turn()
	check(s.hp == 999 - 2*g.hit_damage(10, s.def), "fast2 hits twice")
	e = fight(g, "枯れクサー", s.pos + Vector2i.RIGHT)
	e.atk = 10
	s.hp = 999
	g.end_turn()
	check(s.hp == 999 - g.hit_damage(10, s.def), "fast1 hits once")
	e = fight(g, "カイルン", s.pos + Vector2i.RIGHT)
	e.atk = 10
	s.hp = 500
	for i in 4: g.end_turn()
	check(s.hp == 500 + 4*5 - 2*g.hit_damage(10, s.def), "slow hits every other turn %d" % s.hp)
	print("MONSTERS checked")

func walk_anim():
	# 押しっぱなしで歩くとき、マスの間で止まらずに進む。
	var g = app.game
	g.start(14)
	training_room(g)
	g.s.enemies.clear()
	g.s.items.clear()
	var start = g.s.pos
	key(KEY_D)
	check(g.s.pos == start + Vector2i.RIGHT and app.walking(), "walk starts")
	var between := false
	for i in 20:
		await process_frame
		var v: Vector2 = app.view_pos()
		if fmod(v.x, 1.0) > .05 and fmod(v.x, 1.0) < .95: between = true
	check(between, "drawn between tiles")
	await create_timer(app.WALK_TIME * 2.5).timeout
	check(g.s.pos.x >= start.x + 2, "kept walking without gap")
	key(KEY_D, false)
	await create_timer(app.WALK_TIME * 2).timeout
	check(not app.walking(), "walk stops")
	print("WALK checked")

func run():
	DirAccess.make_dir_recursive_absolute("res://preview")
	maps()
	monsters()
	await launch()
	await shot("title")
	tap(KEY_J)
	check(app.mode=="play","play")
	await walk_anim()
	var g = app.game
	g.spread = false
	g.start(14)
	training_room(g)
	app.art.queue_redraw()
	await shot("dungeon")
	var s = g.s
	var start = s.pos
	key(KEY_U)
	tap(KEY_D)
	key(KEY_U,false)
	check(s.pos==start and s.face==Vector2i.RIGHT and s.turns==0,"face")
	s.enemies.clear()
	s.items = {start+Vector2i(2,0): {"kind":"剣","plus":0}}
	key(KEY_K)
	key(KEY_D)
	await create_timer(.45).timeout
	check(s.pos==start+Vector2i(2,0) and s.turns==2 and s.bag.is_empty(),"dash stop")
	key(KEY_D,false)
	key(KEY_K,false)
	tap(KEY_I)
	await shot("menu")
	tap(KEY_S)
	tap(KEY_J)
	tap(KEY_J)
	check(s.bag==[{"kind":"剣","plus":0}] and app.mode=="play","underfoot")
	s.items[s.pos+Vector2i.LEFT]={"kind":"盾","plus":0}
	tap(KEY_A)
	await create_timer(app.WALK_TIME+.08).timeout
	check(s.bag.size()==2 and s.bag[1].kind=="盾","walk pickup")

	tap(KEY_I)
	tap(KEY_J)
	tap(KEY_J)
	tap(KEY_J)
	tap(KEY_I)
	tap(KEY_J)
	tap(KEY_S)
	tap(KEY_J)
	tap(KEY_J)
	check(g.attack_power()==7 and g.defense()==3,"gear")
	tap(KEY_I)
	tap(KEY_J)
	await shot("bag")
	s.bag.append({"kind":"剣","plus":1})
	tap(KEY_S)
	tap(KEY_S)
	tap(KEY_J)
	tap(KEY_J)
	check(s.gear["剣"]==2 and g.attack_power()==8,"swap")
	s.enemies.clear()
	var z = g.spawn("ずんだもち中", s.pos+Vector2i.LEFT)
	s.hp = 15
	tap(KEY_J)
	check(s.hp==15 and z.hp==1 and g.response_pending(),"hit hp %d enemy %d" % [s.hp, z.hp])
	tap(KEY_J)
	check(s.xp==0 and z.hp==1,"second attack waits for recovery")
	await create_timer(app.ATTACK_PAUSE+.06).timeout
	check(s.hp==15-g.hit_damage(4,g.defense()),"enemy hit after the player")
	await create_timer(.24).timeout
	check(s.xp==3 and s.enemies.is_empty(),"kill")
	s.gold = 0
	s.items[s.pos+Vector2i.RIGHT] = {"kind":"円","amount":80}
	tap(KEY_D)
	await create_timer(app.ATTACK_PAUSE+app.WALK_TIME+.12).timeout
	check(s.gold==80,"gold pickup")
	s.pos=s.stairs-Vector2i.RIGHT
	s.enemies.clear()
	tap(KEY_D)
	check(app.mode=="stairs","stairs mode=%s pos=%s stairs=%s note=%s" % [app.mode, s.pos, s.stairs, g.note])
	await shot("stairs")
	tap(KEY_K)
	check(s.floor==1 and app.mode=="play","cancel")
	tap(KEY_I)
	tap(KEY_S)
	tap(KEY_J)
	tap(KEY_J)
	tap(KEY_J)
	check(s.floor==2 and s.gear["剣"]==2,"descend")
	s.food=0
	s.face=Vector2i.UP
	tap(KEY_J)
	check(s.conditions.has("空腹"),"hunger")
	s.enemies[0].hp=2
	s.enemies[0].atk=5
	var snapshot = s.duplicate(true)
	tap(KEY_I)
	tap(KEY_W)
	tap(KEY_J)
	check(app.mode=="title" and g.has_save(),"suspend")
	await create_timer(.25).timeout
	app.queue_free()
	await process_frame
	await launch()
	tap(KEY_J)
	check(app.game.s==snapshot,"new scene resume")
	app.game.s.hp=6
	check(app.game.suspend() and app.game.read_save(save_file).hp==6,"overwrite")
	app.game.s.hp=1
	tap(KEY_J)
	check(app.mode=="play" and app.game.s.area=="field" and not app.game.has_save(),"death returns outside")
	for i in 5:
		tap(KEY_E)
		app.finish_walk()
	check(app.mode=="play" and app.game.s.floor==1 and app.game.s.hp==15,"re-enter from field")
	await create_timer(.25).timeout
	app.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless": await create_timer(.18).timeout
	print("INPUT / COMBAT / STAIRS / SAVE failures=",failures)
	quit(1 if failures else 0)
