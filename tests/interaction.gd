extends SceneTree
## 実シーンの入力、セーブ、数字の寿命を検証。-- visual では描画された小地図と数字の色も確認。
const Main = preload("res://main.tscn")
const Dungeon = preload("res://dungeon.gd")
const Items = preload("res://items.gd")
var app
var g: Dungeon
var failures := 0
var checks := 0
var path := "user://bundle-map-%d.sav" % OS.get_process_id()
var visual := false

func _initialize(): run.call_deferred()

func check(ok: bool, reason: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",reason)

func tap(code: Key):
	for pressed in [true,false]:
		var e := InputEventKey.new()
		e.pressed = pressed
		e.keycode = code
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func click(pos: Vector2):
	for pressed in [true,false]:
		var e := InputEventMouseButton.new()
		e.position = pos
		e.pressed = pressed
		e.button_index = MOUSE_BUTTON_LEFT
		root.push_input(e,true)

func select(label: String):
	var i: int = app.choices().find(label)
	check(i >= 0,"command present: "+label)
	if i < 0: return
	for step in posmod(i-app.cursor,app.choices().size()): tap(KEY_S)
	tap(KEY_J)

func screen(label := "") -> Image:
	app.art.queue_redraw()
	app.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if label != "": check(image.save_png("res://preview/"+label+".png")==OK,"capture "+label)
	return image

func scene_setup():
	g.start(238)
	var s := g.s
	s.hazards.clear()
	s.walk = {}
	s.rooms = {}
	s.water = {}
	s.items = {}
	s.enemies.clear()
	s.pos = Vector2i(11,12)
	s.stairs = Vector2i(26,13)
	s.face = Vector2i.RIGHT
	for x in range(5,32):
		s.walk[Vector2i(x,12)] = true
		if x in range(16,23): continue
		for y in range(8,17):
			var p := Vector2i(x,y)
			s.walk[p] = true
			s.rooms[p] = 0 if x < 16 else 1
	s.items[Vector2i(8,10)] = Items.make("きなこ")
	s.items[Vector2i(29,14)] = Items.make("木の盾")
	g.reset_exploration()
	g.nav_cache.clear()
	app.finish_walk()
	app.clear_numbers()
	app.show_mode("play")

func peek(i: int):
	tap(KEY_I)
	tap(KEY_J)
	tap(KEY_J)
	check(app.choices()==["のぞく","入れる","投げる","置く","名づけ","こじ開ける","戻る"],"six bundle commands in order")
	tap(KEY_J)
	check(app.mode=="bundle_contents","peek opens the contents")
	for j in i: tap(KEY_S)
	tap(KEY_D)
	check(app.mode=="bundle_item" and app.content_index==i,"selected stored item")

func bundles():
	scene_setup()
	var s := g.s
	var bag := Items.make("大きなバンドル")
	bag.contents = [Items.make("鉄の盾",2),Items.make("小さなまんじゅう"),Items.make("魔法の結晶",3),
		Items.make("きなこわな"),Items.make("ロングスピア",1),Items.make("きなこ",4)]
	bag.used = 6
	s.bag = [bag,Items.make("きなこ",7),Items.make("ナイフ",2)]
	s.gear["剣"] = 2
	while s.bag.size() < Dungeon.BAG_LIMIT: s.bag.append(Items.make("まんじゅう"))
	s.hp = 6
	s.food = 500
	g.identify_item(bag.contents[3])
	g.identify_item(bag.contents[5])
	g.name_item(0,"旅のおとも")
	peek(0)
	check(app.choices()==["取り出す","置く","投げる","戻る"],"no shield equip from container")
	click(app.content_rect(4).get_center())
	check(app.content_index==4 and not "装備する" in app.choices(),"mouse switches directly to stored sword")
	tap(KEY_K)
	check(app.mode=="bundle_contents" and app.cursor==4,"K restores the contents cursor")
	tap(KEY_W)
	tap(KEY_W)
	tap(KEY_J)
	check(app.choices()==["取り出す","撃つ","装填する（L）","置く","投げる","名づけ","戻る"],"crystal command list")
	select("名づけ")
	app.name_field.text = "あおい結晶"
	tap(KEY_ENTER)
	check(app.mode=="bundle_contents" and app.cursor==2 and g.item_name(bag.contents[2]).begins_with("あおい結晶"),"stored rename uses Japanese text and keeps selection")
	tap(KEY_W)
	tap(KEY_J)
	tap(KEY_S)
	if visual: await screen("bundle-commands")
	select("取り出す")
	check(s.turns==0 and app.mode=="bundle_item" and app.error.contains("いっぱい") and bag.used==6,"full bag retrieval is safe")
	tap(KEY_S)
	tap(KEY_J)
	check(app.mode=="play" and bag.used==5 and s.hp==15 and s.turns==1 and s.bag.size()==24,"eat directly at capacity costs one turn")
	check(app.hp_numbers.size()==1 and app.hp_numbers[0].delta==9,"food displays actual gain, capped by max HP")
	peek(2)
	select("設置する（置く）")
	check(bag.used==4 and s.traps.has(s.pos) and s.turns==2,"deploy trap inside bundle")
	peek(0)
	select("置く")
	check(s.turns==2 and bag.used==4 and app.mode=="bundle_item","failed drop does not remove or consume a turn")
	select("投げる")
	check(bag.used==3 and s.turns==3 and s.items[Vector2i(31,12)].plus==2 and g.gear_item("剣").kind=="ナイフ","stored throw preserves sword, enhancement and gear index")
	peek(0)
	select("撃つ")
	check(bag.contents[0].count==2 and bag.used==3,"single shot from stored crystal")
	peek(0)
	select("投げる")
	check(bag.contents[0].count==1 and bag.used==3,"throw one of a stored stack")
	peek(2)
	select("装填する（L）")
	check(g.shot_source()==Vector2i(0,2),"select exact stored ammo even with a duplicate in inventory")
	tap(KEY_K)
	tap(KEY_K)
	tap(KEY_K)
	tap(KEY_K)
	tap(KEY_L)
	check(bag.contents[2].count==3 and s.bag[1].count==7,"L uses stored stack")
	peek(0)
	select("撃つ")
	check(bag.used==2 and g.shot_source()==Vector2i(0,1),"last crystal frees one slot, readied ammo follows index shift")
	peek(1)
	select("取り出す")
	check(s.bag.size()==24 and s.bag[1].count==10 and bag.used==1 and g.shot_source()==Vector2i(1,-1),"merge into full bag and transfer L")
	s.traps.clear()
	peek(0)
	select("置く")
	check(s.items[s.pos].kind=="ロングスピア" and s.items[s.pos].plus==1 and bag.used==0,"place stored gear intact")
	peek_empty()
	for kind in ["バンドル","大きなバンドル","魔法のバンドル","識別のバンドル","合成のバンドル"]:
		s.gear["剣"] = -1
		s.bag = [Items.make(kind),Items.make("まんじゅう")]
		check(g.put_bundle(0,1),kind+" insert")
		peek(0)
		select("取り出す")
		check(s.bag.size()==2 and s.bag[0].kind==kind and s.bag[0].contents.is_empty(),kind+" retrieve and keep container")

func peek_empty():
	for code in [KEY_I,KEY_J,KEY_J,KEY_J]: tap(code)
	check(app.mode=="bundle_contents" and app.choices()==["戻る"],"empty contents navigable")
	for code in [KEY_K,KEY_K,KEY_K,KEY_K]: tap(code)
	check(app.mode=="play","return from empty bundle")

func marker(image: Image, p: Vector2i) -> String:
	return image.get_pixelv(Vector2i(app.map_center(p))).to_html(false)

func map_and_save():
	scene_setup()
	app.options.opacity = 100
	var s := g.s
	var door := Vector2i(16,12)
	var hall := Vector2i(17,12)
	var near_item := Vector2i(8,10)
	var far_item := Vector2i(29,14)
	var enemy := g.spawn("ずんだもち",door)
	s.npcs = [{"hp":10,"max_hp":10,"pos":Vector2i(7,10)}]
	s.allies = [{"hp":10,"max_hp":10,"pos":Vector2i(12,15)}]
	if visual:
		var image := await screen()
		check(marker(image,door)=="bade72","enemy at room entrance is green")
		check(marker(image,s.npcs[0].pos)=="ff9871" and marker(image,s.allies[0].pos)=="bea4ff","NPC and ally in current room")
		check(marker(image,s.stairs)!="ffcf77" and marker(image,far_item)!="72dce6","unexplored stairs and items absent")
		check(marker(image,near_item)=="72dce6","explored item is cyan")
	enemy.pos = hall
	g.set_position(Vector2i(24,12))
	g.set_position(Vector2i(18,12))
	s.items[s.pos] = Items.make("木の刃")
	if visual:
		var image := await screen()
		check(marker(image,hall)=="bade72","corridor neighbor visible")
		check(marker(image,s.npcs[0].pos)=="385373" and marker(image,s.allies[0].pos)=="385373","previous room occupants hidden")
		check(marker(image,s.stairs)=="ffcf77" and marker(image,near_item)=="72dce6" and marker(image,far_item)=="72dce6","remembered items and stairs persist")
		check(marker(image,s.pos)=="72dce6","feet marker does not obscure item")
		enemy.pos = door
		s.items.erase(near_item)
		image = await screen()
		check(marker(image,door)=="385373" and marker(image,near_item)=="385373","no stale enemy or picked-up item marker")
		s.npcs[0].pos = Vector2i(17,12)
		s.allies[0].pos = Vector2i(19,12)
		image = await screen()
		check(marker(image,s.npcs[0].pos)=="ff9871" and marker(image,s.allies[0].pos)=="bea4ff","corridor NPC and ally within one tile")
		g.set_position(s.stairs)
		image = await screen()
		check(marker(image,s.stairs)=="ffcf77","stair marker remains under hero")
		g.set_position(Vector2i(18,12))
	s.bag = [Items.make("バンドル"),Items.make("ナイフ",1),Items.make("きなこ",6)]
	s.bag[0].contents = [Items.make("氷の結晶",4),Items.make("きなこ",3)]
	s.bag[0].used = 2
	g.ready_ammo(0,1)
	g.sort_bag()
	var old := s.duplicate(true)
	check(g.suspend() and g.resume_run() and old==g.s,"map and exact readied stack survive sort and resume")
	check(g.item_at(g.shot_source().x,g.shot_source().y).count==3,"readied duplicate recovered")
	var legacy := old.duplicate(true)
	legacy.erase("explored")
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_var(legacy)
	file.close()
	check(g.resume_run() and g.s.explored.size()==3 and g.s.explored.has(hall),"old save reveals only the current corridor")
	check(not g.s.explored.has(g.s.stairs),"old save does not expose unvisited rooms")

func amounts() -> Array:
	return app.hp_numbers.map(func(n): return n.delta)

func has_ink(image: Image, area: Rect2i, color: Color) -> bool:
	var n := 0
	for x in range(area.position.x,area.end.x):
		for y in range(area.position.y,area.end.y):
			if image.get_pixel(x,y).is_equal_approx(color): n += 1
	return n > 8

func feedback():
	scene_setup()
	var s := g.s
	var zunda := g.spawn("ずんだもち",s.pos+Vector2i.RIGHT)
	g.spawn("ドリンク",s.pos+2*Vector2i.RIGHT)
	s.npcs = [{"hp":10,"max_hp":10,"pos":s.pos+Vector2i(-3,1)}]
	s.allies = [{"hp":4,"max_hp":10,"pos":s.pos+Vector2i(2,-2)}]
	g.enemy_harmed(zunda,3,true)
	check(amounts()==[-3,3] and zunda.hp==5,"separate hit and instant heal on one target")
	g.receive_damage(4,zunda,"melee")
	g.hurt_actor({"group":"npcs","actor":s.npcs[0]},2,{},"blast",false)
	g.change_hp(s.allies[0],9)
	check(amounts()==[-3,3,-4,-2,6],"all four actor types have independently capped amounts")
	if visual:
		app._process(.18)
		var image := await screen("combat-feedback")
		check(has_ink(image,Rect2i(683,326,67,75),Color("ff605c")),"red loss above player")
		check(has_ink(image,Rect2i(782,294,67,101),Color("ff605c")) and has_ink(image,Rect2i(782,294,67,101),Color("65f692")),"both red and green above enemy")
		check(has_ink(image,Rect2i(398,393,67,75),Color("ff605c")) and has_ink(image,Rect2i(877,177,70,80),Color("65f692")),"correct colors at NPC and ally positions")
	app._process(1.1)
	check(app.hp_numbers.is_empty(),"numbers expire")
	g.set_effect("protection",2)
	g.receive_damage(4,zunda,"melee")
	g.change_hp(s.allies[0],1)
	check(app.hp_numbers.is_empty(),"blocked hit and zero gain produce no numbers")
	s.timed.clear()
	g.enemy_harmed(zunda,99,false)
	check(amounts()==[-5] and not s.enemies.has(zunda),"defeated enemy remains anchored for the actual lost HP")
	s.enemies.clear()
	s.regen = 99
	g.wait_turn()
	check(amounts()==[-5],"natural recovery has no popup")
	s.bag = [Items.make("色玉")]
	s.hp = 2
	g.receive_damage(99,{},"fire")
	check(amounts().slice(-2)==[-2,15],"revival does not cancel fatal damage")
	app.show_mode("stairs")
	tap(KEY_J)
	check(app.hp_numbers.is_empty() and s.floor==2,"no numbers from old floor")
	s.enemies.clear()
	s.hp = 1
	s.food = 0
	app.do_wait()
	check(g.s.area=="field" and app.display_game.s.area=="dungeon" and amounts()==[-1],"fatal hunger stays in old scene")
	app._process(.8)
	check(app.display_game.s.area=="field" and app.hp_numbers.is_empty(),"fresh field free of numbers")

func run():
	visual = "visual" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	app = Main.instantiate()
	app.options.path = ""
	g = app.game
	g.save_path = path
	root.add_child(app)
	await process_frame
	app.set_process(false)
	await bundles()
	await map_and_save()
	app.options.opacity = 25
	await feedback()
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	app.queue_free()
	await process_frame
	if visual: await create_timer(.15).timeout # let the audio thread release the final cues
	print("BUNDLE / MAP / FEEDBACK: %d checks; %d failures" % [checks,failures])
	quit(1 if failures else 0)
