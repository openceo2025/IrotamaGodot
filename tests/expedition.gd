extends SceneTree

const Dungeon = preload("res://dungeon.gd")
const Expedition = preload("res://expedition.gd")
const Main = preload("res://main.tscn")
var failed := 0
var checked := 0
var app
var save_path := "user://expedition_test_%d.sav" % OS.get_process_id()

func _initialize(): run.call_deferred()

func check(ok: bool, reason: String):
	checked += 1
	if not ok:
		failed += 1
		printerr("FAIL ",reason)

func key(k: int,down := true):
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.pressed = down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func tap(k: int):
	key(k)
	key(k,false)

func generation():
	var g := Dungeon.new()
	var shapes := {}
	var starts := {}
	var stairs := {}
	var counts := {}
	for i in 80:
		g.start(i)
		var s := g.s
		var dist := g.distances(s.pos)
		check(dist.size()==s.walk.size() and dist.has(s.stairs),"reachable layout seed %d"%i)
		var ids := {}
		for id in s.rooms.values(): ids[id]=true
		counts[ids.size()] = true
		shapes[s.walk.hash()] = true
		starts[s.pos]=true
		stairs[s.stairs]=true
		var used := {s.pos:true,s.stairs:true}
		for e in s.enemies:
			check(not used.has(e.pos) and not s.items.has(e.pos),"monster placement")
			used[e.pos]=true
		for p in s.items: check(not used.has(p),"item placement")
	check(shapes.size()>70 and counts.size()>=3 and starts.size()>35 and stairs.size()>35,"geometry/spawn/stairs all vary")
	g.start(712)
	var first: int = g.s.walk.hash()
	g.descend()
	check(first!=g.s.walk.hash(),"floor transition rerolls shape")
	g.dungeon_rules = {"まんじゅうの洞窟":{"floors":{1:{"fixed_seed":27,"obscured":true}}}}
	g.start(1)
	var fixed := [g.s.walk.hash(),g.s.pos,g.s.stairs,g.s.items.duplicate(true)]
	g.start(2)
	check(fixed==[g.s.walk.hash(),g.s.pos,g.s.stairs,g.s.items],"explicit fixed floor is independent of run seed")
	check(g.s.obscured,"exception floor is obscured")
	g.descend()
	check(not g.s.obscured and g.vision_visible(Vector2i.ZERO),"non-exception defaults clear")
	for row in [[1,"平原"],[2,"平原"],[3,"森"],[4,"森"],[5,"洞穴"],[6,"洞穴"],[7,"雪"],[8,"雪"],
		[9,"谷"],[10,"谷"],[11,"砂漠"],[12,"砂漠"],[13,"遺跡"],[15,"遺跡"],[16,"洞窟"],[19,"洞窟"],
		[20,"海底洞窟"],[21,"海底洞窟"],[22,"ジャングル"],[23,"火山"],[25,"火山"],[26,"苔の洞窟"],
		[28,"苔の洞窟"],[29,"金鉱脈"],[30,"金鉱脈"],[31,"宝石の洞窟"],[36,"宝石の洞窟"]]:
		check(Expedition.biome_at(row[0],22)==row[1],"biome floor %d"%row[0])
	for seed_value in [1,28,900]:
		var last := ""
		for f in range(37,100,3):
			var name := Expedition.biome_at(f,seed_value)
			check(name in Expedition.DEEP and name!=last and Expedition.biome_at(f+1,seed_value)==name and Expedition.biome_at(f+2,seed_value)==name,"deep 3-floor block %d"%f)
			last = name

func arena():
	var g := Dungeon.new()
	g.start(738)
	g.s.walk.clear()
	g.s.rooms.clear()
	g.s.enemies.clear()
	g.s.items.clear()
	g.s.water.clear()
	g.s.traps.clear()
	g.nav_cache.clear()
	for x in range(2,19):
		g.s.walk[Vector2i(x,5)] = true
		if x<=5 or x>=14:
			for y in range(3,8):
				var p:=Vector2i(x,y)
				g.s.walk[p]=true
				g.s.rooms[p] = 0 if x<=5 else 1
	g.s.pos = Vector2i(12,5)
	g.s.stairs = Vector2i(18,7)
	return g

func senses():
	var g = arena()
	var s: Dictionary = g.s
	check(g.visible_from(Vector2i(2,3),Vector2i(6,5)) and not g.visible_from(Vector2i(2,3),Vector2i(7,5)),"room and one ring")
	check(g.visible_from(Vector2i(8,5),Vector2i(9,6)) and not g.visible_from(Vector2i(8,5),Vector2i(10,5)),"corridor 3x3 only")
	var e: Dictionary = g.spawn("ずんだもち",Vector2i(8,5))
	e.patrol = [Vector2i(8,5),Vector2i(6,5)]
	e.patrol_index = 1
	g.act(e)
	check(e.brain=="patrol" and e.pos==Vector2i(7,5),"does not track invisible player")
	s.scent = [{"pos":Vector2i(6,5),"step":2},{"pos":Vector2i(8,5),"step":3}]
	g.act(e)
	check(e.brain=="scent" and e.pos==Vector2i(8,5) and e.patrol_index==1,"newest visible scent, patrol destination retained")
	s.scent.clear()
	g.act(e)
	check(e.brain=="patrol" and e.pos==Vector2i(7,5),"lost scent resumes original patrol waypoint")
	s.enemies.clear()
	s.pos = Vector2i(6,5)
	for i in 6: g.move(Vector2i.RIGHT,false)
	var scent_positions := []
	for mark in s.scent: scent_positions.append(mark.pos)
	check(scent_positions==[Vector2i(8,5),Vector2i(9,5),Vector2i(10,5),Vector2i(11,5)],"last four walked tiles")
	var seq: int = s.scent_step
	g.wait_turn()
	check(s.scent_step==seq and s.scent.size()==4,"waiting lays no scent")
	g.descend()
	check(s.scent.is_empty() and s.scent_step==0 and s.floor_turns==0,"floor wipes scent and spawn clock")

func turns():
	var g := Dungeon.new()
	g.start(73)
	var s := g.s
	s.enemies.clear()
	for i in 39: g.wait_turn()
	check(s.enemies.is_empty(),"no respawn before forty turns on 1F")
	g.wait_turn()
	check(s.enemies.size()==1,"one respawn on fortieth turn")
	while s.enemies.size()<15: check(g.spawn_floor_enemy(g.rng),"able to repopulate")
	check(not g.spawn_floor_enemy(g.rng) and s.enemies.size()==15,"cap15")
	s.enemies.clear()
	s.max_hp=37
	s.hp=1
	s.regen=0
	for i in 10: g.wait_turn()
	check(s.hp==4 and s.regen==70,"fractional natural recovery")
	for i in 90:
		s.enemies.clear()
		g.wait_turn()
	check(s.hp==37,"within 100 turns reaches max")
	s.food=0
	var before: int=s.hp
	g.wait_turn()
	check(s.hp==before-1,"starvation still damages instead of healing")

func scene_route():
	app=Main.instantiate()
	app.game.save_path=save_path
	root.add_child(app)
	await process_frame
	tap(KEY_J)
	var g=app.game
	check(app.mode=="play" and g.s.area=="field" and g.s.walk.size()==100,"real title starts on 10x10 field")
	for i in 5:
		tap(KEY_E)
		app.finish_walk()
	check(g.s.area=="dungeon" and g.s.floor==1,"walking onto cave enters 1F")
	g.s.enemies.clear()
	var before: Vector2i = g.s.pos
	var t: int=g.s.turns
	key(KEY_K)
	key(KEY_J)
	check(g.s.pos==before and g.s.turns==t+1,"K+J waits, not attack/dash")
	app._process(.4)
	check(g.s.pos==before and g.s.turns==t+2,"held pair keeps passing turns")
	key(KEY_J,false)
	key(KEY_K,false)
	app._process(.4)
	check(g.s.turns==t+2,"release stops waiting")
	g.s.scent=[{"pos":g.s.pos,"step":1}]
	g.s.scent_step=1
	g.suspend()
	var saved: Dictionary=g.s.duplicate(true)
	var loaded:=Dungeon.new()
	loaded.save_path=save_path
	check(loaded.resume_run() and loaded.s==saved,"floor, RNG and scent survive resume")
	g.s.hp=1
	g.s.food=0
	g.s.bag=[{"kind":"色玉"}]
	key(KEY_K)
	tap(KEY_J)
	key(KEY_K,false)
	check(g.s.area=="dungeon" and g.s.hp==g.s.max_hp and g.s.bag.is_empty(),"orb revival stays inside dungeon")
	g.s.hp=1
	g.s.food=0
	key(KEY_K)
	tap(KEY_J)
	key(KEY_K,false)
	check(app.mode=="play" and g.s.area=="field" and g.s.walk.size()==100 and not g.has_save(),"real death returns to field; exhausted run deleted")
	check(g.s.bag.is_empty() and g.s.turns==0,"fresh run after death")
	for i in 5:
		tap(KEY_E)
		app.finish_walk()
	check(g.s.area=="dungeon" and g.s.floor==1,"can re-enter after genuine death")
	app.queue_free()
	await process_frame

func run():
	generation()
	senses()
	turns()
	await scene_route()
	print("EXPEDITION: %d checks; %d failures" % [checked,failed])
	quit(1 if failed else 0)
