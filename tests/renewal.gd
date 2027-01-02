extends SceneTree
## 実シーンにキーを送り、設定、マス、足元、反撃待ち、偽階段を通す。
## -- visual では画面上の赤枠とマス境界も比較する。
const Main = preload("res://main.tscn")
const Art = preload("res://art.gd")
const Run = preload("res://dungeon.gd")
const H = preload("res://hazards.gd")
const Items = preload("res://items.gd")
const Options = preload("res://options.gd")
const Monsters = preload("res://monsters.gd")
var app
var g: Run
var checks := 0
var failures := 0
var visual := false
var sandbox := "user://renewal-%d" % OS.get_process_id()

var time_us := 0

func advance(seconds: float):
	time_us += roundi(seconds*1_000_000)
	app._process(seconds)

func _initialize(): run.call_deferred()

func check(value: bool, message: String):
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL ",message)

func key(code: Key, down: bool):
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func tap(code: Key):
	key(code,true)
	key(code,false)

func enter(keys: Array):
	for code in keys: tap(code)

func click(at: Vector2):
	for down in [true,false]:
		var ev := InputEventMouseButton.new()
		ev.position = at
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		root.push_input(ev,true)

func frame(label := "") -> Image:
	if not visual: return null
	app.art.queue_redraw()
	app.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	if label!="": check(im.save_png("res://preview/"+label+".png")==OK,label)
	return im

func arena() -> Dictionary:
	g.start(768)
	g.spread = false
	var s := g.s
	for k in ["enemies","items","walk","rooms","traps","hazards","water"]: s[k].clear()
	for x in range(10,25):
		for y in range(9,17):
			var p := Vector2i(x,y)
			s.walk[p] = true
			s.rooms[p] = 0
	s.pos = Vector2i(17,13)
	s.face = Vector2i.RIGHT
	s.stairs = s.pos+Vector2i(5,2)
	s.floor = 37
	s.biome = "遺跡"
	s.level = 31
	s.xp = 149320
	s.atk = 22
	s.hp = 99
	s.max_hp = 105
	g.reset_exploration()
	g.note = ""
	app.clear_numbers()
	app.finish_walk()
	app.show_mode("play")
	app.options.opacity = 0
	return s

func graphics():
	var table := Monsters.MONSTERS.merged(Monsters.PENDING)
	check(table.size()==104,"full roster")
	var by_family := {}
	var images := {}
	for name_ in table:
		var m: Dictionary = table[name_]
		var image := Art.sprite_image(name_)
		var rect := image.get_used_rect()
		check(image.get_size()==Vector2i(32,32) and rect.size.x>=12 and rect.size.y>=8,"native sprite "+name_)
		var fingerprint := hash(image.get_data())
		check(not images.has(fingerprint),"distinct "+name_)
		images[fingerprint] = true
		if not by_family.has(m.family): by_family[m.family] = {}
		by_family[m.family][m.level] = rect.size.x
		check(Art.sprite_texture(name_)==Art.sprite_texture(name_),"reuses texture "+name_)
	for f in by_family: check(by_family[f].size()==4,"four levels for "+f)
	for f in ["zunda","kinako","anko"]:
		for i in [2,3,4]: check(by_family[f][i]>by_family[f][i-1],"growing size "+f)
	for id in ["hero","protected","asleep","npcs","allies","stairs","castle","cave","plate"]+Art.ICONS+H.FLOORS.keys():
		var image := Art.sprite_image(id)
		check(image.get_size()==Vector2i(32,32) and image.get_used_rect().has_area(),"32px "+id)

func red_frame(im: Image, d: Vector2i) -> bool:
	var p := (Vector2i(224,123)+d*Art.CELL+Vector2i(3,1))*3
	return im.get_pixelv(p).is_equal_approx(Color("ff354e"))

func grid():
	var s := arena()
	var origin: Vector2i = s.pos
	var plain := await frame()
	check(not app.options.grid,"grid off by default")
	key(KEY_U,true)
	tap(KEY_E)
	check(app.turning and s.face==Vector2i(1,-1) and s.pos==origin and s.turns==0,"U aims diagonally at no cost")
	var aim := await frame()
	if visual:
		check(red_frame(aim,s.face) and not red_frame(aim,Vector2i.RIGHT),"only the facing tile is red")
		check(plain.get_pixel(576,310)!=aim.get_pixel(576,310),"grid visible while held")
	key(KEY_U,false)
	var released := await frame()
	if visual: check(released.get_data()==plain.get_data() or released.get_pixel(576,310)==plain.get_pixel(576,310),"release hides grid")
	enter([KEY_I,KEY_S,KEY_S,KEY_J,KEY_S,KEY_S])
	check(app.mode=="settings" and app.choices()[app.cursor]=="マス目表示","grid row")
	tap(KEY_J)
	check(app.options.grid,"J toggles")
	tap(KEY_A)
	check(not app.options.grid,"A off")
	click(Vector2(937,488))
	check(app.options.grid,"mouse on")
	click(Vector2(705,488))
	check(not app.options.grid,"mouse off")
	tap(KEY_D)
	var saved := Options.new()
	saved.path = app.options.path
	saved.restore()
	check(saved.grid and not saved.fast,"grid on persists")
	enter([KEY_K,KEY_K])
	var grid_on := await frame()
	if visual:
		check(not red_frame(grid_on,s.face) and grid_on.get_pixel(576,310)==aim.get_pixel(576,310),"persistent grid has no red marker")
	key(KEY_U,true)
	tap(KEY_D)
	var right := await frame()
	if visual: check(red_frame(right,Vector2i.RIGHT),"ON still highlights with U")
	key(KEY_U,false)
	check(s.pos==origin and s.turns==0 and not app.turning,"grid actions are free")
	app.options.grid = false

func underfoot():
	var s := arena()
	var p: Vector2i = s.pos+Vector2i.RIGHT
	var t := {"kind":H.GLUE,"uses":3,"visible":false}
	app.options.opacity = 100
	var empty := await frame()
	s.hazards[p] = t
	var secret := await frame()
	if visual: check(empty.get_data()==secret.get_data(),"unrevealed hazard really hidden")
	tap(KEY_J)
	check(t.visible and t.uses==3 and not g.timed("stuck"),"strike uncovers the tile")
	advance(.4)
	if visual:
		var map_view := await frame()
		var at := Vector2i(app.map_center(p))
		check(not secret.get_pixelv(at).is_equal_approx(Color("ff6d66")) and map_view.get_pixelv(at).is_equal_approx(Color("ff6d66")),"only discovered hazards on map")
		s.explored.erase(p)
		var unexplored := await frame()
		check(not unexplored.get_pixelv(at).is_equal_approx(Color("ff6d66")),"exploration required for marker")
		g.reveal_map()
	app.options.opacity = 0
	t.visible = false
	secret = await frame()
	t.visible = true
	var known := await frame()
	if visual: check(known.get_region(Rect2i(768,369,96,72)).get_data()!=secret.get_region(Rect2i(768,369,96,72)).get_data(),"trap becomes visible")
	t.visible = false
	var test_rng := RandomNumberGenerator.new()
	for i in 100:
		test_rng.seed = i
		if test_rng.randi_range(1,5)==5:
			g.rng.seed = i
			break
	tap(KEY_D)
	advance(.32)
	check(s.pos==p and not t.visible and t.uses==3,"automatic trigger misses")
	enter([KEY_I,KEY_S,KEY_J])
	check(app.mode=="foot" and app.choices()==["踏む","戻る"],"can step manually even while hidden")
	await frame("step-on-trap")
	enter([KEY_S,KEY_J])
	check(app.mode=="menu" and not t.visible and s.turns==2,"back is free")
	enter([KEY_J,KEY_J])
	check(app.mode=="play" and g.effect_left("stuck")==5 and t.uses==2 and t.visible and s.turns==3,"100% manual trigger")
	enter([KEY_I,KEY_W,KEY_J])
	check(app.mode=="title","suspend on a trap")
	tap(KEY_J)
	check(g.s.pos==p and g.s.hazards[p]==t and g.effect_left("stuck")==5 and app.status_summary().has("ねばねば 5"),"resume trap and timer")

func timing():
	for code in [KEY_J,KEY_L,KEY_D]:
		var s := arena()
		s.hp = 105
		s.bag = [Items.make("きなこ",4)]
		g.spawn("ずんだもち超",s.pos+Vector2i(2 if code==KEY_D else 1,0)).atk = 5
		tap(code)
		tap(KEY_I)
		app._process(.4) # 描画が遅れたフレームでも、入力前の時間は数えない。
		check(g.response_pending() and s.hp==105,"stale frame delta excluded")
		advance(.299)
		check(g.response_pending() and app.mode=="play" and s.hp==105 and s.turns==0,"queued menu can't preempt enemy")
		advance(.001)
		check(s.hp<105 and s.turns==1 and not g.response_pending(),"hit at 300ms")
		advance(.20)
		check(app.mode=="menu" and s.turns==1,"opens queued menu exactly once")
		tap(KEY_K)
	var s := arena()
	var start: Vector2i = s.pos
	tap(KEY_D) # 散歩の手番では待たない。
	check(s.pos==start+Vector2i.RIGHT and s.turns==1 and app.recovery==0,"no artificial pause on peaceful turns")
	advance(.4)
	g.spawn("ずんだもち超",s.pos+Vector2i.RIGHT).atk = 5
	tap(KEY_J)
	tap(KEY_K)
	check(app.mode=="play" and g.response_pending(),"quick bag waits for counter")
	advance(.31)
	advance(.20)
	check(app.mode=="bag" and s.turns==2,"quick bag after counter")
	tap(KEY_K)

	s = arena()
	s.stairs = s.pos+Vector2i.RIGHT
	g.spawn("ずんだもち超",s.pos+Vector2i(2,0)).atk = 5
	tap(KEY_D)
	check(app.mode=="play" and app.stairs_pending,"don't skip the counter by entering stairs")
	advance(.3)
	check(app.mode=="stairs" and not app.stairs_pending,"show prompt after counter")
	tap(KEY_K)
	tap(KEY_J)
	advance(.3)
	check(app.mode=="play" and not app.stairs_pending,"staying to fight doesn't reopen a canceled prompt")
	advance(.2)

func pictures():
	var s := arena()
	s.biome = "洞窟"
	var p: Vector2i = s.pos
	var places := [Vector2i(-4,-2),Vector2i(-2,-2),Vector2i(0,-2),Vector2i(2,-2),Vector2i(4,-2)]
	for i in H.FLOORS.size():
		var kind: String = H.FLOORS.keys()[i]
		s.hazards[p+places[i]] = {"kind":kind,"visible":true,"uses":-1 if kind==H.WARP else (1 if kind==H.STAIRS else 3)}
	g.spawn("ずんだもち中",p+Vector2i(-2,1))
	g.spawn("青ローン",p+Vector2i(3,0))
	g.spawn("スーパーマネキネコ",p+Vector2i(-4,0))
	g.spawn("マネキネコ",p+Vector2i(1,-1))
	g.spawn("見習いまんじゅう兵の亡骸",p+Vector2i(2,2))
	s.items[p+Vector2i(-4,2)] = Items.make("木の盾")
	s.items[p+Vector2i(-1,2)] = Items.make("ワープの結晶")
	s.items[p+Vector2i(5,0)] = Items.make("まんじゅう")
	g.note = "グルグルスイッチを見つけた！"
	await frame("hostile-traps")
	key(KEY_U,true)
	tap(KEY_E)
	await frame("grid")
	key(KEY_U,false)

func stairs():
	for manual in [true,false]:
		var s := arena()
		var trap := {"kind":H.STAIRS,"visible":true,"uses":1}
		if manual:
			s.hazards[s.pos] = trap
			enter([KEY_I,KEY_S,KEY_J,KEY_J])
		else:
			s.hazards[s.pos+Vector2i.RIGHT] = trap
			g.rng.seed = 321
			tap(KEY_D)
		check(s.floor==38 and s.house_room>=0 and s.floor_turns==0,"stairs lead to house")
		check(app.mode=="play" and not app.walking() and app.buffered==0 and app.hp_numbers.is_empty(),"no old floor animation or modal")
		if manual: await frame("monster-house")

func run():
	visual = DisplayServer.get_name()!="headless" and "visual" in OS.get_cmdline_user_args()
	app = Main.instantiate()
	g = app.game
	g.save_path = sandbox+".sav"
	app.options.path = sandbox+".cfg"
	root.add_child(app)
	await process_frame
	app.set_process(false)
	app.combat_clock = func(): return time_us
	graphics()
	await grid()
	await underfoot()
	timing()
	if visual: await pictures()
	await stairs()
	app.queue_free()
	await process_frame
	# 音声スレッドが最後の効果音とクロスフェードの参照を解放するまで待つ。
	if visual: await create_timer(.25).timeout
	for suffix in [".sav",".sav.tmp",".sav.bak",".cfg"]:
		if FileAccess.file_exists(sandbox+suffix): DirAccess.remove_absolute(sandbox+suffix)
	print("RENEWAL: %d checks; %d failures" % [checks,failures])
	quit(int(failures>0))
