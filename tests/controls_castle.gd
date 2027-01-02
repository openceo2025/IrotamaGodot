extends SceneTree
## 実際のメインシーンにキーの押下・解放を送る。セーブと設定は検証専用ファイル。
const Main := preload("res://main.tscn")
const Items := preload("res://items.gd")
const Options := preload("res://options.gd")
const Music := preload("res://music.gd")
const Terrain := preload("res://terrain_art.gd")
const Run := preload("res://dungeon.gd")
const Monsters := preload("res://monsters.gd")
var app
var g: Run
var checks := 0
var failures := 0
var visual := false
var sandbox := "user://castle-input-%d" % OS.get_process_id()

var time_us := 0

func advance(seconds: float):
	time_us += roundi(seconds*1_000_000)
	app._process(seconds)

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func key(code: Key, pressed: bool):
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func tap(code: Key):
	key(code,true)
	key(code,false)

func enter(keys: Array):
	for code in keys: tap(code)

func mouse(pos: Vector2, pressed: bool):
	var ev := InputEventMouseButton.new()
	ev.position = pos
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	app.get_viewport().push_input(ev,true)

func frame(label := "") -> Image:
	if not visual: return null
	app.art.queue_redraw()
	app.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	if label != "": check(im.save_png("res://preview/"+label+".png")==OK,label)
	return im

func settle():
	advance(app.walk_len+.01)

func menus():
	tap(KEY_J)
	check(g.s.area=="field" and app.mode=="play","start outdoors")
	check(app.options.opacity==25 and not app.options.fast,"new settings defaults")
	check(app.music.current=="meadow","outdoor track")
	await frame("expedition-field")
	key(KEY_K,true)
	advance(.11)
	check(app.mode=="play","K down alone never opens bag")
	key(KEY_K,false)
	check(app.mode=="bag","K tap goes straight to bag")
	tap(KEY_K)
	check(app.mode=="play","cancel direct bag goes straight back")
	key(KEY_K,true)
	advance(.45)
	key(KEY_K,false)
	check(app.mode=="play","held K is not a tap")
	tap(KEY_I)
	check(app.choices()==["持ち物","足元","設定","中断"],"menu options")
	enter([KEY_S,KEY_S,KEY_J])
	check(app.mode=="settings","settings reachable")
	await frame("settings")
	enter([KEY_D,KEY_E])
	check(app.options.opacity==31,"coarse and precise opacity steps")
	var left: Vector2 = app.SLIDER.position+Vector2(0,4)
	mouse(left,true)
	mouse(left,false)
	tap(KEY_A)
	check(app.options.opacity==0,"zero opacity supported")
	var right := left+Vector2(app.SLIDER.size.x,0)
	mouse(right,true)
	mouse(right,false)
	tap(KEY_D)
	check(app.options.opacity==100,"full opacity supported")
	for i in 15: tap(KEY_A)
	enter([KEY_S,KEY_D,KEY_K])
	check(app.mode=="menu" and app.cursor==2,"settings returns to previous column")
	var copy := Options.new()
	copy.path = app.options.path
	copy.restore()
	check(copy.fast and copy.opacity==25 and copy.duration()==.16,"saved fast option")
	enter([KEY_J,KEY_S,KEY_A,KEY_K,KEY_K])
	check(app.mode=="play" and not app.options.fast and g.s.turns==0,"options cost no turns")
	var origin: Vector2i = g.s.pos
	key(KEY_O,true)
	key(KEY_W,true)
	check(g.s.pos==origin,"diagonal modifier waits for second axis")
	key(KEY_D,true)
	check(g.s.pos==origin+Vector2i(1,-1),"O + W + D")
	key(KEY_D,false)
	key(KEY_W,false)
	key(KEY_O,false)
	settle()
	tap(KEY_O)
	settle()
	check(g.s.pos==origin+Vector2i(2,-2),"O repeats diagonal heading")
	key(KEY_U,true)
	tap(KEY_Z)
	key(KEY_U,false)
	check(g.s.face==Vector2i(-1,1) and g.s.pos==origin+Vector2i(2,-2),"U turns without moving")
	for i in 2:
		tap(KEY_Z)
		settle()
	check(g.s.pos==origin,"original diagonal keys remain available")
	for i in 5:
		tap(KEY_W)
		settle()
	check(app.mode=="castle" and g.at_castle_gate(),"western gate")
	await frame("castle-gate")
	tap(KEY_K)
	check(app.mode=="play" and g.s.area=="field","cancel castle entry")
	enter([KEY_I,KEY_S,KEY_J,KEY_J,KEY_J])
	check(app.mode=="play" and g.is_castle() and g.s.floor==1,"enter from underfoot")
	check(g.s.enemies.size() in range(6,10),"initial castle enemies")
	g.start_field(234)
	g.set_position(g.Expedition.CASTLE_GATE)
	g.enter_cave()
	app.show_mode("play")
	await frame("castle-floor")
	var state := g.s.duplicate(true)
	enter([KEY_I,KEY_W,KEY_J])
	check(app.mode=="title" and g.has_save(),"suspend from menu bottom")
	tap(KEY_J)
	check(g.is_castle() and state==g.s and app.mode=="play","castle resumes on same map")

func arena() -> Dictionary:
	g.start(369)
	var s := g.s
	s.hazards.clear()
	s.walk.clear()
	s.rooms.clear()
	s.enemies.clear()
	s.items.clear()
	for x in range(8,28):
		for y in range(7,20):
			var p := Vector2i(x,y)
			s.walk[p] = true
			s.rooms[p] = 1
	s.pos = Vector2i(18,12)
	s.stairs = Vector2i(10,8)
	s.face = Vector2i.RIGHT
	g.reset_exploration()
	g.note = ""
	app.clear_numbers()
	app.finish_walk()
	app.show_mode("play")
	return s

func movement():
	for fast in [false,true]:
		var s := arena()
		var origin: Vector2i = s.pos
		var e := g.spawn("ずんだもち",s.pos+Vector2i.RIGHT*5)
		var before := Vector2(e.pos)
		app.options.fast = fast
		key(KEY_D,true)
		var duration := Options.FAST_TIME if fast else Options.SLOW_TIME
		check(app.walk_len==duration and s.turns==1 and before!=Vector2(e.pos),"first step commits once")
		advance(duration/2)
		check(app.view_pos().is_equal_approx(Vector2(origin)+Vector2(.5,0)),"player halfway")
		check(app.enemy_view(e).is_equal_approx(before.lerp(Vector2(e.pos),.5)),"enemy halfway")
		advance(duration*.6)
		check(s.pos==origin+Vector2i.RIGHT*2 and s.turns==2 and is_equal_approx(app.walk_t,.1),"no idle frame between steps")
		key(KEY_D,false)
		settle()
		check(s.turns==2,"release stops walking")
	app.options.fast = false
	var s := arena()
	s.items[s.pos+Vector2i.RIGHT] = Items.make("黄金の葉っぱ")
	key(KEY_K,true)
	tap(KEY_D)
	key(KEY_K,false)
	check(app.mode=="play" and s.items.has(s.pos) and s.bag.is_empty() and app.walk_len==Options.SLOW_DASH,"K dash does not pick up or open bag")
	settle()
	key(KEY_K,true)
	tap(KEY_J)
	key(KEY_K,false)
	check(s.turns==2 and app.wait_spin>0 and app.mode=="play","K+J waits and starts clock")
	await frame("wait-clock")
	advance(.56)
	check(app.wait_spin<=0 and s.turns==2,"clock fades without extra turn")
	var enemy := g.spawn("ずんだもち超",s.pos+Vector2i.RIGHT)
	enemy.atk = 2
	var hp: int = s.hp
	tap(KEY_J)
	check(enemy.hp < enemy.max_hp and g.response_pending() and s.hp==hp,"player hits before counterattack")
	tap(KEY_J)
	advance(.299)
	check(s.turns==2 and s.hp==hp and app.strikes.is_empty(),"no enemy damage or lunge before 300 ms")
	advance(.001)
	check(s.turns==3 and s.hp<hp and app.strikes.has(enemy.id),"damage and lunge begin at 300 ms")
	advance(.15)
	check(app.strike_motion(enemy).x < -3,"enemy lunges toward player")
	await frame("enemy-attack")
	advance(.03)
	check(g.response_pending() and app.buffered==0,"exactly one buffered attack")
	advance(.30)
	advance(.5)
	check(s.turns==4 and app.strikes.is_empty() and app.recovery==0,"no repeat when released")
	s = arena()
	var start: Vector2i = s.pos
	s.items[start+Vector2i.LEFT] = Items.make("黄金の葉っぱ")
	tap(KEY_J)
	key(KEY_K,true)
	tap(KEY_A)
	key(KEY_K,false)
	advance(.31)
	check(s.pos==start+Vector2i.LEFT and s.items.has(s.pos) and s.bag.is_empty(),"dash survives releasing K during recovery")
	tap(KEY_J)
	key(KEY_U,true)
	tap(KEY_W)
	key(KEY_U,false)
	advance(.31)
	check(s.pos==start+Vector2i.LEFT and s.face==Vector2i.UP and s.turns==3,"buffered U turns without a step")
	s = arena()
	s.walk = {}
	s.rooms = {}
	for p in [s.pos,s.pos+Vector2i.RIGHT,s.pos+Vector2i(2,0),s.pos+Vector2i(2,1)]:
		s.walk[p] = true
		s.rooms[p] = 1
	var runner := g.spawn("青猫",s.pos+Vector2i(2,1))
	s.face = Vector2i.UP
	tap(KEY_J)
	advance(app.walk_len*.5)
	check(runner.pos==s.pos+Vector2i.RIGHT and app.enemy_view(runner)==Vector2(s.pos+Vector2i(2,0)),"fast runner follows the actual corridor corner")
	settle()

func inventory():
	var s := arena()
	for kind in ["ロングスピア","木の盾","きなこ","バンドル","大きなバンドル","識別のバンドル",
			"まんじゅう","氷の結晶","魔法の結晶","炎の結晶","きなこわな","ローンの葉っぱ",
			"ほろらるの葉っぱ","黄金の葉っぱ","呪いの葉っぱ","大きなきなこ","ワープまんじゅう",
			"合成のバンドル","まんじゅうの宝刀","パイナップルンの盾","くさ","ずんだわな","あんこわな","魔法のバンドル"]:
		check(g.add_bag(Items.make(kind)),"add "+kind)
	s.gear = {"剣":0,"盾":1}
	check(not g.add_bag(Items.make("木の盾")) and s.bag.size()==24,"capacity")
	tap(KEY_K)
	enter([KEY_W,KEY_A])
	check(app.mode=="bag" and app.cursor==23,"wrap northwest through both edges")
	enter([KEY_S,KEY_D])
	check(app.cursor==0,"wrap southeast through both edges")
	tap(KEY_Q)
	check(app.cursor==23,"upper-left corner jumps to bottom right")
	tap(KEY_C)
	check(app.cursor==0,"bottom-right corner jumps to top left")
	enter([KEY_D,KEY_E])
	check(app.cursor==11,"top right jumps to bottom left")
	enter([KEY_Z,KEY_A])
	check(app.cursor==0,"bottom left jumps to top right, A to first slot")
	tap(KEY_W)
	await frame("inventory-24")
	tap(KEY_J)
	check(app.choices()==["読む","投げる","置く","戻る"],"leaf commands")
	tap(KEY_J)
	check(s.bag.size()==23 and s.turns==1,"reading a leaf consumes one item and one turn")
	s.bag = [Items.make("バンドル"),Items.make("黄金の葉っぱ"),Items.make("呪いの葉っぱ")]
	s.gear = {"剣":-1,"盾":-1}
	enter([KEY_K,KEY_J,KEY_S,KEY_J,KEY_L])
	check(app.mode=="bundle_put" and app.bundle_marks.is_empty(),"L no longer marks a bundle entry")
	enter([KEY_O,KEY_S,KEY_O,KEY_J])
	check(s.bag.size()==1 and s.bag[0].used==2 and s.turns==2,"O batch insert")
	enter([KEY_K,KEY_J,KEY_J,KEY_J])
	check(app.choices()==["取り出す","読む","投げる","置く","戻る"],"read a stored leaf")
	enter([KEY_S,KEY_J])
	check(app.mode=="play" and s.bag[0].contents.size()==1 and s.turns==3,"only the stored leaf is consumed")
	enter([KEY_K,KEY_J,KEY_W,KEY_W,KEY_J])
	check(app.mode=="pry" and app.cursor==1,"pry defaults to cancel")
	tap(KEY_J)
	check(app.mode=="item" and s.bag.size()==1 and s.turns==3,"cancel retains the bundle")
	tap(KEY_J)
	enter([KEY_W,KEY_J])
	check(app.mode=="play" and s.bag.is_empty() and s.items[s.pos].kind=="呪いの葉っぱ" and s.turns==4,"pry releases contents at feet")

func map_and_music():
	var s := arena()
	var p: Vector2i = s.stairs
	var pt := Vector2i(app.map_center(p))
	if visual:
		app.options.opacity = 0
		var clear := await frame()
		app.options.opacity = 100
		var opaque := await frame()
		app.options.opacity = 25
		var translucent := await frame()
		var full := opaque.get_pixelv(pt)
		var none := clear.get_pixelv(pt)
		var quarter := translucent.get_pixelv(pt)
		check(full.to_html(false)==app.GOLD and full!=none and full!=quarter and none!=quarter,"map opacity endpoints and midpoint")
		check(app.map_center(Vector2i(38,26)).x-app.map_center(Vector2i.ZERO).x>1100,"full viewport map")
		# 地形・水路・探索記録の重なりを確認する。未踏の右端は地図に載せない。
		g.start(144)
		s = g.s
		s.floor = 33
		g.generate()
		var start: Vector2i = s.pos
		for cell in s.walk:
			if cell.x<28: g.set_position(cell)
		g.set_position(start)
		g.note = ""
		app.finish_walk()
		app.show_mode("play")
		app.options.opacity = 50
		await frame("expedition-dungeon")
		app.options.opacity = 25
	var music = app.music
	check(Music.TRACKS.size()==Terrain.BIOMES.size(),"all biomes have themes")
	var files := {}
	for biome in Terrain.BIOMES:
		music.set_biome(biome)
		var voice: AudioStreamPlayer = music.voices[music.active]
		var score := voice.stream as AudioStreamOggVorbis
		check(score!=null and score.loop and score.get_length()>30 and score.get_length()<51,"loop stream "+biome)
		if score!=null: files[score.resource_path] = true
		if visual:
			await create_timer(.12).timeout
			check(voice.playing and voice.get_playback_position()>0,"audio advances on "+biome)
		music._process(Music.FADE_TIME+.01)
		check(is_equal_approx(voice.volume_db,Music.GAIN_DB) and not music.voices[1-music.active].playing,"fade settles "+biome)
		if visual and score!=null:
			voice.seek(score.get_length()-.09)
			await create_timer(.27).timeout
			check(voice.playing and voice.get_playback_position()<1.0,"crossed loop boundary "+biome)
			var peak := maxf(AudioServer.get_bus_peak_volume_left_db(0,0),AudioServer.get_bus_peak_volume_right_db(0,0))
			check(peak > -78 and peak < 0.0,"mixed audio after loop "+biome+" "+str(peak))
		var previous := music.active as int
		music.set_biome(biome)
		check(previous==music.active and music.progress>=1,"same zone does not restart")
	check(files.size()==15,"fifteen unique themes, mines share one")
	app.show_mode("title")
	music._process(1.0)
	check(not music.voices[0].playing and not music.voices[1].playing,"no music after suspension")
	if visual: await create_timer(.20).timeout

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
	await menus()
	await movement()
	await inventory()
	await map_and_music()
	app.queue_free()
	await process_frame
	for suffix in [".sav",".sav.tmp",".sav.bak",".cfg"]:
		if FileAccess.file_exists(sandbox+suffix): DirAccess.remove_absolute(sandbox+suffix)
	print("CASTLE INPUT / MOTION / MUSIC checks=%d failures=%d"%[checks,failures])
	quit(1 if failures else 0)
