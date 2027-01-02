extends Node2D

const Dungeon = preload("res://dungeon.gd")
const Art = preload("res://art.gd")
const Items = preload("res://items.gd")
const Options = preload("res://options.gd")
const ROWS := 12
const ATTACK_PAUSE := .30
const TAP_TIME := .23
var options := Options.new()
var quick_bag := false
var tap_k := false
var tap_elapsed := 0.0
var diagonal := false
var diagonal_used := false
var axes := {}
var recovery := 0.0
var combat_clock := Time.get_ticks_usec
var action_started_us := 0
var stairs_pending := false
var buffered := 0
var buffered_dash := false
var buffered_turn := false
var wait_spin := 0.0
var strikes := {}
var dragging_opacity := false
const DIRECTIONS = {
	KEY_Q: Vector2i(-1,-1), KEY_W: Vector2i.UP, KEY_E: Vector2i(1,-1),
	KEY_A: Vector2i.LEFT, KEY_D: Vector2i.RIGHT, KEY_Z: Vector2i(-1,1),
	KEY_S: Vector2i.DOWN, KEY_C: Vector2i(1,1)}
const CREAM = "fff0cc"
const GOLD = "ffcf77"
const INK = "281c31"
const MUTED = "d3adb0"
var game := Dungeon.new()
## 敗北時はゲーム内ではすぐ野原に戻し、最後の一撃だけ元の場所で見せる。
var last_battle: Dungeon
var display_game: Dungeon:
	get: return last_battle if last_battle != null else game
const NUMBER_TIME := .94
var hp_numbers: Array[Dictionary] = []
var mode := "title"
var cursor := 0
var item_index := 0
var content_index := -1
var bundle_marks := []       # 選択した順がそのまま合成順になる。
var name_field: LineEdit     # OSの日本語入力（変換中の文字列を含む）を受け取る。
var bag_message := ""
var held := 0
var queued := 0
var queued_dash := false
var queued_turn := false
var dash := false
var turning := false
## マスからマスへの移動アニメーション（0→1）。押しっぱなしなら止まらずに次の一歩へつなぐ。
const WALK_TIME := Options.SLOW_TIME
const DASH_TIME := Options.SLOW_DASH
var walk_t := 1.0
var walk_len := WALK_TIME
var from_pos := Vector2i.ZERO
var enemy_paths := {}
var turn_paths := {}
var fx := []
var fx_t := 0.0
var swing := 0.0
var flash := 0.0
var error := ""
var art := Art.new()
var font := SystemFont.new()
var sound := preload("res://sound.gd").new()
var music := preload("res://music.gd").new()
var attack_held := false
var wait_delay := 0.0
var next_draw := 0.0

func _ready():
	game.hp_changed.connect(on_hp_changed)
	game.enemy_attack.connect(on_enemy_attack)
	game.enemy_step.connect(on_enemy_step)
	options.restore()
	font.font_names = PackedStringArray(["Yu Gothic UI","Meiryo","Noto Sans CJK JP","MS Gothic"])
	font.font_weight = 700
	var viewport := SubViewport.new()
	viewport.size = Vector2i(480,270)
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	art.app = self
	viewport.add_child(art)
	var bg := Sprite2D.new()
	bg.centered = false
	bg.texture = viewport.get_texture()
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.scale = Vector2(3,3)
	bg.z_index = -1
	add_child(bg)
	add_child(sound)
	add_child(music)

func chime(kind):
	sound.play_cue(kind)

func show_mode(value: String, selected := 0):
	if value == "title" or mode == "title": clear_numbers()
	if value != "play":
		turning = false
		tap_k = false
		diagonal = false
		axes.clear()
		buffered = 0
		queued = 0
		wait_spin = 0
		attack_held = false
	if value != "settings": dragging_opacity = false
	if is_instance_valid(name_field) and value != "name":
		name_field.release_focus()
		name_field.hide()
		name_field.queue_free()
		name_field = null
	if mode != "bundle_put" or value != "bundle_put": bundle_marks.clear()
	if value not in ["bundle_item","name"]: content_index = -1
	bag_message = ""
	mode = value
	if music.is_node_ready():
		music.set_biome("" if mode=="title" else game.s.get("biome","平原"))
	cursor = selected
	held = 0
	error = ""
	art.queue_redraw()
	queue_redraw()

func actions() -> Array:
	var item := game.item_at(item_index,content_index)
	if item.is_empty(): return []
	var commands := []
	if content_index >= 0: commands.append(["取り出す","get"])
	match Items.type_of(item):
		"weapon", "shield":
			if content_index < 0:
				commands.append(["外す" if game.is_equipped(item_index) else "装備する","equip"])
		"food": commands.append(["食べる","eat"])
		"leaf":
			commands.append_array([["読む","read"],["投げる","throw"],["置く","drop"]])
			return commands
		"shot","crystal":
			commands.append(["撃つ","shoot"])
			var ready: bool = item.get("quick",false) if content_index >= 0 else game.is_equipped(item_index)
			commands.append(["装填を外す" if ready else "装填する（L）","ready"])
		"bundle":
			# 機能の差は試して見分ける。コマンド一覧で正体を教えない。
			return [["のぞく","contents"],["入れる","put"],["投げる","throw"],["置く","drop"],["名づけ","name"],["こじ開ける","pry"]]
	commands.append(["設置する（置く）" if Items.type_of(item) == "trap" else "置く","drop"])
	commands.append(["投げる","throw"])
	if game.InventoryRules.can_name(game.s,item): commands.append(["名づけ","name"])
	return commands

func begin_name():
	show_mode("name")
	name_field = LineEdit.new()
	name_field.name = "ItemNickname"
	name_field.position = Vector2(427,344)
	name_field.size = Vector2(586,60)
	name_field.max_length = game.InventoryRules.MAX_ALIAS
	name_field.placeholder_text = "名前を入力"
	name_field.text = game.s.get("user_names",{}).get(game.item_at(item_index,content_index).kind,"")
	name_field.add_theme_font_override("font",font)
	name_field.add_theme_font_size_override("font_size",30)
	name_field.text_submitted.connect(submit_name)
	add_child(name_field)
	name_field.grab_focus()
	name_field.select_all()

func submit_name(value: String):
	if mode != "name": return
	if not game.name_item(item_index,value,content_index):
		error = "使えない文字が含まれています。16文字までで入力してください。"
		queue_redraw()
		return
	return_to_list()
	bag_message = "名前を戻した。" if value.strip_edges().is_empty() else "この冒険で同じ種類の道具にこの名前を使う。"
	queue_redraw()

func toggle_bundle_mark():
	var indices := game.storable_indices(item_index)
	if cursor >= indices.size(): return
	var idx: int = indices[cursor]
	var bundle: Dictionary = game.s.bag[item_index]
	if idx in bundle_marks: bundle_marks.erase(idx)
	elif bundle_marks.size() < Items.spec(bundle.kind).capacity - bundle.used: bundle_marks.append(idx)
	else:
		error = "残りの容量まで選択済み。Oで選び直せる。"
		queue_redraw()
		return
	error = ""
	chime(520)
	queue_redraw()

func choices() -> Array:
	match mode:
		"title": return ["プレイ", "終了"]
		"menu": return ["持ち物", "足元", "設定", "中断"]
		"settings": return ["マップの不透明度","歩く速度","マス目表示","戻る"]
		"castle": return ["根性の城に入る","キャンセル"]
		"pry": return ["こじ開ける","キャンセル"]
		"stairs": return ["洞窟に入る" if game.s.area=="field" else "階段を下る", "キャンセル"]
		"dead": return ["メニューへ"]
		"foot":
			if game.at_castle_gate(): return ["根性の城に入る"]
			if game.s.hazards.has(game.s.pos): return ["踏む","戻る"]
			if game.s.items.has(game.s.pos): return [game.item_name(game.s.items[game.s.pos])+"を拾う"]
			if game.s.pos == game.s.stairs: return ["階段を下る"]
			return ["戻る"]
		"bag":
			var labels := []
			for i in game.s.bag.size():
				labels.append(game.item_name(game.s.bag[i]) + ("　装備中" if game.is_equipped(i) else ""))
			return labels if not labels.is_empty() else ["戻る"]
		"item","bundle_item": return actions().map(func(a): return a[0]) + ["戻る"]
		"bundle_put":
			var indices := game.storable_indices(item_index)
			return indices.map(func(i): return game.item_name(game.s.bag[i])) + ["戻る"]
		"bundle_contents":
			return game.s.bag[item_index].contents.map(func(item): return game.item_name(item)) + ["戻る"]
		"name": return ["決定", "キャンセル"]
	return []

func return_to_list():
	if content_index >= 0: show_mode("bundle_contents",content_index)
	else: show_mode("bag",item_index)

func open_content(index: int):
	if index == game.s.bag[item_index].contents.size():
		show_mode("item")
	else:
		content_index = index
		show_mode("bundle_item")

func take_turn(command: Callable, cue := ""):
	var before := snapshot()
	var hp: int = game.s.hp
	var t: int = game.s.turns
	var phase: int = game.s.fast_phase
	var ok: bool = command.call()
	game.delay_enemy_attacks = false
	if ok and cue != "": chime(cue)
	if ok or game.response_pending() or game.s.turns != t or game.s.fast_phase != phase:
		if before.floor != game.s.floor:
			floor_transition()
			return
		if game.distance(before.pos,game.s.pos) > 2: finish_walk()
		else: animate(before, options.duration())
		show_mode("play")
		if game.s.hp < hp: flash = .18
		after_turn()
	else:
		error = game.note
		if cue != "": chime("cancel")
		queue_redraw()

func choose():
	if mode not in ["item","bundle_item"] and (mode != "title" or cursor != 1): chime(660)
	match mode:
		"title":
			if cursor == 1:
				get_tree().quit()
				return
			if game.has_save():
				if not game.resume_run():
					error = "中断データを読み込めませんでした"
					queue_redraw()
					return
			else: game.start_field()
			show_mode("play")
		"menu":
			if cursor == 0:
				quick_bag = false
				show_mode("bag")
			elif cursor == 1: show_mode("foot")
			elif cursor == 2: show_mode("settings")
			elif game.suspend(): show_mode("title")
			else:
				error = "保存できませんでした。空き容量をご確認ください。"
				queue_redraw()
		"settings":
			if cursor == 3: show_mode("menu",2)
			elif cursor == 2: change_setting(-1 if options.grid else 1)
			else: change_setting(-1 if cursor==1 and options.fast else 1)
		"pry":
			if cursor == 0: take_turn(func(): return game.pry_bundle(item_index),"confirm")
			else: show_mode("item",5)
		"bag":
			if game.s.bag.is_empty(): back()
			else:
				item_index = cursor
				show_mode("item")
		"item","bundle_item":
			var commands := actions()
			if cursor >= commands.size():
				chime("cancel")
				return_to_list()
				return
			if commands[cursor][1] in ["name","put","contents"]: chime("confirm")
			match commands[cursor][1]:
				"get": take_turn(func(): return game.get_bundle(item_index,content_index),"confirm")
				"equip": take_turn(func(): return game.equip(item_index),"equip")
				"eat": take_turn(func(): return game.eat(item_index,content_index),"eat")
				"read": take_turn(func(): return game.read_leaf(item_index,content_index),"confirm")
				"pry": show_mode("pry",1)
				"shoot": take_turn(func(): return game.shoot(item_index,content_index),"throw")
				"ready":
					if game.ready_ammo(item_index,content_index):
						chime("equip")
						return_to_list()
				"throw": take_turn(func(): return game.throw_item(item_index,content_index),"throw")
				"drop":
					var cue := "trap" if Items.type_of(game.item_at(item_index,content_index)) == "trap" else "confirm"
					take_turn(func(): return game.drop_bag(item_index,content_index),cue)
				"name": begin_name()
				"put": show_mode("bundle_put")
				"contents": show_mode("bundle_contents")
		"bundle_put":
			var indices := game.storable_indices(item_index)
			if cursor >= indices.size(): show_mode("item",1)
			elif not bundle_marks.is_empty():
				var picked := bundle_marks.duplicate()
				take_turn(func(): return game.put_bundle_many(item_index,picked))
			else: take_turn(func(): return game.put_bundle(item_index,indices[cursor]))
		"bundle_contents": open_content(cursor)
		"foot":
			if game.at_castle_gate(): show_mode("castle")
			elif game.s.pos == game.s.stairs: show_mode("stairs")
			elif game.s.hazards.has(game.s.pos):
				if cursor == 0: take_turn(game.step_on_hazard,"trap")
				else: back()
			elif game.s.items.has(game.s.pos):
				begin_action()
				if game.can_act(): game.take()
				show_mode("play")
				after_turn()
			else: show_mode("menu",1)
		"stairs","castle":
			begin_action()
			if cursor == 0 and game.descend():
				floor_transition()
				return
			show_mode("play")
			after_turn()
		"dead": show_mode("title")

func floor_transition():
	clear_numbers()
	finish_walk()
	queued = 0
	fx.clear()
	fx_t = 0
	swing = 0
	chime("stairs")
	show_mode("play")
	after_turn()

func back():
	chime(390)
	match mode:
		"menu","stairs","castle": show_mode("play")
		"settings": show_mode("menu",2)
		"pry": show_mode("item",5)
		"bag": show_mode("play" if quick_bag else "menu")
		"item","bundle_item": return_to_list()
		"bundle_put": show_mode("item",1)
		"bundle_contents": show_mode("item")
		"name": show_mode("bundle_item" if content_index >= 0 else "item")
		"foot": show_mode("menu",1)

func on_hp_changed(actor: Dictionary, delta: int):
	if not game.vision_visible(actor.pos): return
	if hp_numbers.size() >= 64: hp_numbers.pop_front()
	hp_numbers.append({"actor":actor,"delta":delta,"age":0.0})
	queue_redraw()

func clear_numbers():
	hp_numbers.clear()
	strikes.clear()
	stairs_pending = false
	recovery = 0
	buffered = 0
	wait_spin = 0
	last_battle = null

func on_enemy_attack(actor: Dictionary, target: Vector2i):
	if not game.vision_visible(actor.pos): return
	var previous: Dictionary = strikes.get(actor.id,{})
	# 倍速の2回攻撃だけを連ねる。前のターンの残り時間は新しい攻撃に加えない。
	var count: int = previous.get("count",0) if previous.get("turn",-1)==game.s.turns else 0
	strikes[actor.id] = {"dir":Vector2(target-actor.pos).normalized(),"time":0.0,
		"turn":game.s.turns,"count":mini(2,count+1),"duration":options.duration()}

func strike_motion(e: Dictionary) -> Vector2:
	if not strikes.has(e.id): return Vector2.ZERO
	var strike: Dictionary = strikes[e.id]
	if strike.time < 0: return Vector2.ZERO
	var t := fmod(strike.time,strike.duration)/float(strike.duration)
	var amount := -sin(t*PI/.22)*1.8 if t < .22 else sin((t-.22)*PI/.78)*7.0
	return strike.dir * amount

func after_turn():
	game.delay_enemy_attacks = false
	if game.response_pending():
		recovery = ATTACK_PAUSE
		held = 0
		queued = 0
	if not game.effects.is_empty():
		fx = game.effects.duplicate()
		fx_t = .35
		game.effects.clear()
	if game.s.hp <= 0:
		var ending := game.note
		var lost_floor: int = game.s.floor
		recovery = 0
		stairs_pending = false
		buffered = 0
		last_battle = Dungeon.new()
		last_battle.s = game.s
		last_battle.note = ending
		game.start_field()
		game.note = "%s 地下%d階から野原に戻った。もう一度挑戦しよう。" % [ending,lost_floor]
		finish_walk()
		fx.clear()
		fx_t = 0
		swing = 0
		held = 0
		queued = 0
		dash = false
		attack_held = false
		show_mode("play")
		chime("death")
	art.queue_redraw()
	queue_redraw()

## 行動前の位置を覚えておき、行動後にそこから滑らかに動かす。
func begin_action():
	action_started_us = combat_clock.call()
	game.delay_enemy_attacks = true

func snapshot(delay_attacks := true) -> Dictionary:
	if delay_attacks: begin_action()
	turn_paths = {}
	for e in game.s.enemies: turn_paths[e.id] = [e.pos]
	return {"pos":game.s.pos, "enemies":turn_paths, "floor":game.s.floor}

# 倍速で曲がった角を直線で横切らず、実際に歩いたマスを順に補間する。
func on_enemy_step(e: Dictionary, origin: Vector2i):
	if not turn_paths.has(e.id): return
	var path: Array = turn_paths[e.id]
	if path.back()!=origin: path.assign([origin])
	path.append(e.pos)

func animate(before: Dictionary, length: float, carry := 0.0):
	from_pos = before.pos
	enemy_paths = before.enemies
	turn_paths = {}
	walk_len = length
	walk_t = clampf(carry / length, 0, .99)

func walking() -> bool:
	return walk_t < 1

func finish_walk():
	walk_t = 1
	enemy_paths = {}
	turn_paths = {}

func smooth(t: float) -> float:
	return t

## 描画用：補間したプレイヤーの位置（マス単位）
func view_pos() -> Vector2:
	var dest := Vector2(display_game.s.pos)
	return Vector2(from_pos).lerp(dest, smooth(walk_t)) if walking() else dest

func enemy_view(e: Dictionary) -> Vector2:
	if not walking() or not enemy_paths.has(e.id): return Vector2(e.pos)
	var path: Array = enemy_paths[e.id]
	if path.size()<2: return Vector2(e.pos)
	var offset := walk_t*(path.size()-1)
	var i := mini(path.size()-2,floori(offset))
	return Vector2(path[i]).lerp(Vector2(path[i+1]),smooth(offset-i))

func step(key: int, carry: float, sprint: bool, turn_only: bool):
	var old_turn: int = game.s.turns
	var d: Vector2i = DIRECTIONS[key]
	var old_hp: int = game.s.hp
	if turn_only:
		game.s.face = d
		held = 0
		after_turn()
		return
	var before := snapshot()
	if game.move(d,sprint):
		if before.floor != game.s.floor:
			floor_transition()
			return
		if game.distance(before.pos,game.s.pos)>1: finish_walk()
		else: animate(before,options.duration(sprint),carry)
		if game.s.hp < old_hp:
			flash = .18
			chime(175)
			held = 0
		elif game.s.items.has(game.s.pos) or not game.note.is_empty():
			held = 0
			chime(780)
		if game.at_castle_gate():
			show_mode("castle")
		elif game.s.pos == game.s.stairs and game.s.hp > 0:
			held = 0
			queued = 0
			if game.response_pending(): stairs_pending = true
			elif game.s.area=="field" and game.enter_cave():
				clear_numbers()
				finish_walk()
				chime("stairs")
			else: show_mode("stairs")
	else:
		held = 0
		if game.response_pending() or old_turn != game.s.turns: animate(before,options.duration())
	after_turn()

func do_wait():
	if mode!="play" or game.s.area=="field": return
	held = 0
	queued = 0
	finish_walk()
	var before := snapshot()
	var hp: int = game.s.hp
	if game.wait_turn():
		animate(before,options.duration(true))
		wait_spin = .46
		if game.s.hp<hp: flash = .18
		after_turn()

func _process(delta):
	var recovering := recovery > 0
	art.tick += delta
	if tap_k: tap_elapsed += delta
	if mode=="play" and dash and attack_held and recovery <= 0 and game.s.area=="dungeon":
		wait_delay -= delta
		if wait_delay<=0.0:
			do_wait()
			wait_delay = .16
	next_draw -= delta
	var busy := walking() or swing > 0 or flash > 0 or fx_t > 0 or not hp_numbers.is_empty() or wait_spin > 0 or not strikes.is_empty()
	wait_spin = maxf(0,wait_spin-delta)
	for id in strikes.keys():
		var action: Dictionary = strikes[id]
		action.time += delta
		if action.time >= action.duration*action.count: strikes.erase(id)
	for i in range(hp_numbers.size()-1,-1,-1):
		hp_numbers[i].age += delta
		if hp_numbers[i].age >= NUMBER_TIME: hp_numbers.remove_at(i)
	if last_battle != null and (hp_numbers.is_empty() or hp_numbers.back().age >= .68):
		clear_numbers()
		busy = true
	if walking():
		walk_t += delta / walk_len
		if walk_t >= 1:
			# 押しっぱなしなら余った時間ごと次の一歩へ（止まらずに歩き続ける）。
			var carry := (walk_t - 1) * walk_len
			finish_walk()
			var next := held if held != 0 else queued
			var use_queue := queued != 0 and next==queued
			queued = 0
			if next != 0 and mode == "play":
				step(next,carry,queued_dash if use_queue else dash,queued_turn if use_queue else turning)
	if busy:
		swing = maxf(0,swing-delta*6)
		flash = maxf(0,flash-delta)
		fx_t = maxf(0,fx_t-delta)
		art.queue_redraw()
		queue_redraw()
	elif next_draw <= 0:
		next_draw = .085
		art.queue_redraw()

	# 新しい反撃の時刻はここで0にする。このフレームまでの経過分を二重に引かない。
	if recovering: advance_combat(delta)

func advance_combat(delta: float):
	if game.response_pending():
		# 入力の前にかかった描画時間を含めず、行動開始から300ms経った最初のフレームで反撃。
		var elapsed_us: int = combat_clock.call() - action_started_us
		recovery = ATTACK_PAUSE - elapsed_us / 1_000_000.0
	else: recovery = maxf(0,recovery-delta)
	if recovery > .000001: return
	recovery = 0
	if game.response_pending():
		var before := snapshot(false)
		var hp: int = game.s.hp
		game.resolve_response()
		animate(before,options.duration())
		if game.s.hp < hp:
			flash = .18
			chime(175)
		after_turn()
		if last_battle != null: return
		if stairs_pending:
			stairs_pending = false
			show_mode("stairs")
			return
		# 入力を保持したまま、敵が踏み込むところまでは見せる。
		recovery = options.duration()*.6
		return
	if buffered == 0 or mode != "play": return
	var next := buffered
	buffered = 0
	if next in DIRECTIONS:
		finish_walk()
		held = next if axes.has(next) or (diagonal and axes.size()>=2) else 0
		step(next,0,buffered_dash,buffered_turn)
	elif next == KEY_K: open_quick_bag()
	else: play_key(next)

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		tap_k = false
		diagonal = false
		axes.clear()
		buffered = 0
		dragging_opacity = false
		held = 0
		queued = 0
		dash = false
		attack_held = false
		turning = false

func _input(event):
	# 名前の編集中は日本語IMEとLineEditに文字・Enterを任せる。J/K/W等も文字として入力できる。
	if mode == "name":
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			if name_field.has_method("has_ime_text") and name_field.call("has_ime_text"): return
			get_viewport().set_input_as_handled()
			back()
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			for i in 2:
				if name_button(i).has_point(event.position):
					get_viewport().set_input_as_handled()
					if i == 0: submit_name(name_field.text)
					else: back()
					return
		return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		if mode=="play": return
		if mode=="settings":
			settings_mouse(event)
			return
		var n := choices().size()
		if mode == "bundle_item" and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			for i in game.s.bag[item_index].contents.size()+1:
				if content_rect(i).has_point(event.position):
					open_content(i)
					return
		if mode == "bundle_put" and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and batch_button().has_point(event.position):
			if not bundle_marks.is_empty():
				var picked := bundle_marks.duplicate()
				take_turn(func(): return game.put_bundle_many(item_index,picked))
			return
		for i in visible_rows(n):
			if button_rect(i,n).has_point(event.position):
				cursor = i
				queue_redraw()
				if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
					if mode == "bundle_put" and i < n-1: toggle_bundle_mark()
					elif mode == "bundle_put": back()
					else: choose()
				return
		return
	if not event is InputEventKey or event.echo: return
	if last_battle != null and event.pressed:
		clear_numbers()
		art.queue_redraw()
		queue_redraw()
	var key: int = event.keycode if event.keycode else event.physical_keycode
	if key == KEY_K and (mode == "play" or not event.pressed):
		dash = event.pressed
		if dash:
			tap_elapsed = 0
			tap_k = held==0 and not attack_held and not turning and not diagonal
		else:
			var open := tap_k and tap_elapsed <= TAP_TIME and mode=="play"
			tap_k = false
			if open:
				if game.response_pending(): buffered = KEY_K
				else: open_quick_bag()
			return
	elif event.pressed: tap_k = false
	if key == KEY_U and (mode == "play" or not event.pressed):
		turning = event.pressed
		art.queue_redraw()
	if key == KEY_J: attack_held = event.pressed and mode=="play"
	if mode=="play" and event.pressed and key in [KEY_J,KEY_K] and attack_held and dash:
		tap_k = false
		buffered = 0
		if recovery <= 0:
			do_wait()
			wait_delay = .34
		else: wait_delay = 0
		return
	if key == KEY_O and mode=="play":
		# Oを押している間は最初の縦・横入力では動かず、二方向がそろってから一歩進む。
		if event.pressed:
			diagonal_used = false
			held = 0
			queued = 0
		elif diagonal:
			held = 0
			if not diagonal_used and game.s.face.x and game.s.face.y:
				play_key(DIRECTIONS.find_key(game.s.face))
				held = 0
		diagonal = event.pressed
		queue_redraw()
		return
	if not event.pressed:
		axes.erase(key)
		if key == held or (diagonal and key in DIRECTIONS): held = 0
		return
	if mode != "play":
		if mode == "bag" and key == KEY_U:
			cursor = game.sort_bag(cursor)
			chime("sort")
			bag_message = "整頓した。装備中の道具が先頭。"
			queue_redraw()
		elif mode == "bundle_put" and key == KEY_O: toggle_bundle_mark()
		elif mode == "settings" and key in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D,KEY_Q,KEY_E]:
			change_setting(-1 if key in [KEY_A,KEY_LEFT,KEY_Q] else 1,key in [KEY_Q,KEY_E])
		elif mode == "bundle_contents" and key in [KEY_RIGHT,KEY_D] and cursor < choices().size()-1: choose()
		elif mode == "bundle_item" and key in [KEY_LEFT,KEY_A]: back()
		elif compact_inventory() and (key in DIRECTIONS or key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]):
			move_grid(key)
		elif key in [KEY_W,KEY_UP,KEY_S,KEY_DOWN]:
			cursor = posmod(cursor+(-1 if key in [KEY_W,KEY_UP] else 1),choices().size())
			chime(520)
			queue_redraw()
		elif key in [KEY_K, KEY_I, KEY_ESCAPE]: back()
		elif key in [KEY_J,KEY_ENTER,KEY_SPACE]:
			get_viewport().set_input_as_handled()
			choose()
		return
	if key in DIRECTIONS:
		axes[key] = true
		if diagonal:
			diagonal_used = true
			var dir: Vector2i = DIRECTIONS[key]
			if dir.x==0 or dir.y==0:
				dir = Vector2i(int(axes.has(KEY_D))-int(axes.has(KEY_A)),int(axes.has(KEY_S))-int(axes.has(KEY_W)))
				if dir.x==0 or dir.y==0: return
				key = DIRECTIONS.find_key(dir)
	play_key(key)

func move_grid(key: int):
	var n := choices().size()
	var arrows := {KEY_LEFT:Vector2i.LEFT,KEY_RIGHT:Vector2i.RIGHT,KEY_UP:Vector2i.UP,KEY_DOWN:Vector2i.DOWN}
	var d: Vector2i = DIRECTIONS.get(key,arrows.get(key,Vector2i.ZERO))
	var start := (cursor/ROWS)*ROWS
	var row := cursor%ROWS
	var old_rows := mini(ROWS,n-start)
	if d.x!=0 and n>ROWS: start = ROWS if start==0 else 0
	var rows := mini(ROWS,n-start)
	# 斜めに角を越えた場合も、反対の列の実在する端へ移動する。
	if row+d.y<0: row = rows-1
	elif row+d.y>=old_rows: row = 0
	else: row = mini(row+d.y,rows-1)
	cursor = start+row
	chime(520)
	queue_redraw()

func open_quick_bag():
	finish_walk()
	quick_bag = true
	show_mode("bag")
	chime(520)

func play_key(key: int):
	if game.response_pending() and key == KEY_I:
		buffered = KEY_I
		return
	if recovery > 0 and (key in DIRECTIONS or key in [KEY_J,KEY_L]):
		buffered = key
		buffered_dash = dash
		buffered_turn = turning
		return
	if key in DIRECTIONS:
		held = key
		if walking():
			queued = key
			queued_dash = dash
			queued_turn = turning
		else: step(key,0,dash,turning)
		return
	# 移動中の他の操作は、移動を終わらせてから行う。
	if key in [KEY_I,KEY_J,KEY_L]:
		finish_walk()
		held = 0
		queued = 0
	if key == KEY_I:
		show_mode("menu")
		chime(520)
	elif key == KEY_J:
		var before_hp: int = game.s.hp
		var before := snapshot()
		var asleep := game.timed("sleep")
		chime("hit" if game.attack() else "miss")
		animate(before,options.duration())
		if not asleep: recovery = ATTACK_PAUSE
		if game.s.hp < before_hp: flash = .18
		swing = 0 if asleep else 1
		after_turn()
	elif key == KEY_L:
		var before := snapshot()
		var turns: int = game.s.turns
		if game.shoot():
			if before.floor != game.s.floor:
				floor_transition()
				return
			chime("throw")
			if game.distance(before.pos,game.s.pos)>1: finish_walk()
			else: animate(before,options.duration())
		elif turns != game.s.turns: animate(before,options.duration())
		after_turn()

func rect(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h), Color(c))

func label(value,x,y,size,color=CREAM,width=-1,align=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string(font,Vector2(x,y),str(value),align,width,size,Color(color))

func centered(value,x,y,size,color=CREAM,w=500):
	label(value,x-w*.5,y,size,color,w,HORIZONTAL_ALIGNMENT_CENTER)

func panel(x,y,w,h):
	rect(x+5,y+7,w,h,"160f24aa")
	rect(x,y,w,h,INK)
	rect(x+4,y+4,w-8,h-8,"c68c62")
	rect(x+6,y+6,w-12,h-12,"332338")
	for u in [x+5,x+w-11]:
		for v in [y+5,y+h-11]: rect(u,v,6,6,GOLD)

func first_row(n: int) -> int:
	if compact_inventory() or mode=="item": return 0
	return clampi(cursor-3,0,maxi(0,n-6))

func compact_inventory() -> bool:
	return mode in ["bag","bundle_put"]

func visible_rows(n: int) -> Array:
	return range(n) if compact_inventory() or mode in ["item","bundle_contents","bundle_item"] else range(first_row(n),mini(n,first_row(n)+6))

func content_rect(i: int) -> Rect2:
	return Rect2(181,207+i*53,596,47)

func button_rect(i,n):
	if mode == "bundle_contents": return content_rect(i)
	if mode == "bundle_item": return Rect2(828,207+i*53,432,47)
	if compact_inventory(): return Rect2(179+(int(i)/ROWS)*548,196+(int(i)%ROWS)*31,534,29)
	if mode == "title": return Rect2(134,444+i*89,410,72)
	if mode == "item" and n>6: return Rect2(380,253+i*53,680,46)
	if is_item_modal(): return Rect2(380,261+(i-first_row(n))*60,680,52)
	return Rect2(485,410-(mini(n,6)-1)*30+(i-first_row(n))*60,470,52)

func buttons():
	var rows := choices()
	var n := rows.size()
	for i in visible_rows(n):
		var r: Rect2 = button_rect(i,n)
		var active: bool = cursor==i
		var x := r.position.x
		var y := r.position.y
		var h := r.size.y
		rect(x,y+4,r.size.x,h,"211627")
		rect(x,y,r.size.x,h,GOLD if active else "936172")
		rect(x+3,y+3,r.size.x-6,h-6,"f6ac5c" if active else "503149")
		if active:
			for j in 5: rect(x+25+j*3,y+h/2-12+j*2,3,24-4*j,INK)
		centered(rows[i],r.get_center().x,r.get_center().y+10,30 if mode=="title" else 25,INK if active else CREAM,r.size.x-36)

func title():
	panel(68,102,542,582)
	centered("◆    I R O T A M A    ◆",339,173,23,GOLD)
	# Original block lettering for the two kanji.
	for shift in [Vector2(6,8),Vector2.ZERO]:
		var col := CREAM if shift==Vector2.ZERO else "9f4849"
		var origin: Vector2 = Vector2(164,207)+shift
		for b in [[4,0,3,1],[3,1,9,2],[2,3,2,1],[1,4,2,1],[0,5,2,1],[9,3,2,1],[8,4,2,1],[2,5,13,2],[2,7,2,8],[7,7,2,3],[13,7,2,3],[4,9,11,2],[3,14,12,2],[14,12,2,3],[19,1,15,2],[25,3,2,11],[20,7,13,2],[29,10,2,2],[30,11,2,2],[18,14,17,2]]:
			rect(origin.x+b[0]*10,origin.y+b[1]*10,b[2]*10,b[3]*10,col)
	centered("まんじゅうの洞窟",339,411,31,"ffbf98")
	buttons()
	centered(("中断した冒険を再開" if game.has_save() else "新しい冒険をはじめる") if error=="" else error,339,652,21,MUTED)
	centered("W  S   選択　　 J   決定",339,749,22,CREAM)

func bar(x,title_text,amount,maximum,color,number):
	label(title_text,x,55,24)
	rect(x+96,30,233,27,"140f22")
	rect(x+99,33,int(227.0*amount/maximum),21,color)
	rect(x+99,33,int(227.0*amount/maximum),4,"ffffff55")
	label(number,x+337,54,23)

func status_summary() -> Array:
	var s := display_game.s
	var rows := []
	if s.house_room != -1 and s.rooms.get(s.pos,-1)==s.house_room: rows.append("モンスターハウス")
	for pair in [["sleep","眠り"],["confusion","混乱"],["stuck","ねばねば"],["weakened","攻撃力75％"],["speed","倍速"],["protection","保護"],["sword_anko","宝刀：攻撃2倍"]]:
		var left := display_game.effect_left(pair[0]) - int(display_game.response_pending())
		if left > 0: rows.append("%s %d" % [pair[1],mini(left,30) if pair[0]=="sword_anko" else left])
	for pair in [["zunda_food","ずんだ：状態防止"],["kinako_food","きなこ：満タンで粉"],["anko_food","あんこ：被ダメージ軽減"]]:
		if s.floor_status.has(pair[0]): rows.append(pair[1])
	var sword := display_game.gear_item("剣")
	if sword.get("kind","") == "まんじゅうの宝刀":
		rows.append("宝刀 ず%d き%d あ%d" % [mini(s.sword_kills.get("zunda",0),3),mini(s.sword_kills.get("kinako",0),3),mini(s.sword_kills.get("anko",0),3)])
	var shield := display_game.gear_item("盾")
	if shield.get("kind","") == "まんじゅうの宝盾":
		var element := display_game.treasure_element(shield)
		if element != "":
			rows.append("宝盾：%s %d" % [Dungeon.ELEMENT_NAMES[element],mini(Dungeon.TREASURE_SHIELD_TURNS,shield.element_until-s.turns)])
		else: rows.append("宝盾：%d / %d" % [shield.get("charge",0),Dungeon.TREASURE_SHIELD_THRESHOLD])
	return rows

# HUDとログの間に全フロアを収め、視界の外も踏破した地形だけを記憶する。
const MAP_CELL := Vector2(30,22)
const MAP_ORIGIN := Vector2(626,389)
func map_center(p: Vector2i) -> Vector2:
	if display_game.s.area=="field":
		return Vector2(720,405)+(Vector2(p)-art.camera_center())*Vector2(Art.CELL)*3.0
	return MAP_ORIGIN + (Vector2(p)-Vector2(Dungeon.SIZE/2))*MAP_CELL

func map_color(hex: String) -> Color:
	return Color(Color(hex),options.opacity*.01)

func map_mark(p: Vector2i, hex: String, size: float):
	var center := map_center(p)
	var r := Rect2(center-Vector2.ONE*size/2,Vector2.ONE*size)
	draw_rect(r.grow(2),map_color("151329"))
	draw_rect(r,map_color(hex))

func minimap():
	var s := display_game.s
	if options.opacity==0: return
	if s.area=="field":
		# 野原はすべてが一画面に収まるため実際の入口に地名を重ねる。
		for gate in [Dungeon.Expedition.CASTLE_GATE,s.stairs]:
			if not s.explored.has(gate): continue
			var at := map_center(gate)
			var pos := at+Vector2(0,-52 if at.y>=180 else 63)
			var name := "根性の城" if gate!=s.stairs else "まんじゅうの洞窟"
			var width := 128 if gate!=s.stairs else 218
			rect(pos.x-width*.5,pos.y-27,width,38,"271d30cc")
			rect(pos.x-width*.5+4,pos.y+10,width-8,1,"dcad72")
			centered(name,pos.x,pos.y,22,CREAM,width-8)
		return
	var floor_ink := map_color("385373")
	var water_ink := map_color("4595b4")
	var border := map_color("b2f5f4")
	for p: Vector2i in s.explored:
		if not s.walk.has(p) and not s.water.has(p): continue
		var r := Rect2(map_center(p)-MAP_CELL*.5,MAP_CELL)
		draw_rect(r,water_ink if s.water.has(p) else floor_ink)
		for d in Dungeon.CARDINALS:
			var neighbor: Vector2i = p+d
			if s.explored.has(neighbor) and (s.walk.has(neighbor) or s.water.has(neighbor)): continue
			if d.x!=0: rect(r.position.x if d.x<0 else r.end.x-2,r.position.y,2,r.size.y,border)
			else: rect(r.position.x,r.position.y if d.y<0 else r.end.y-2,r.size.x,2,border)
	for p in s.items:
		if s.explored.has(p): map_mark(p,"72dce6",12)
	for p in s.traps:
		if s.explored.has(p): map_mark(p,"ed8daa",12)
	for p in s.hazards:
		if s.explored.has(p) and s.hazards[p].visible: map_mark(p,"ff6d66",13)
	if s.explored.has(s.stairs): map_mark(s.stairs,GOLD,16)
	var colors := {"enemies":"bade72","npcs":"ff9871","allies":"bea4ff"}
	for group in colors:
		for actor in s[group]:
			var p: Vector2i = actor.pos
			if actor.hp <= 0 or not display_game.map_in_sight(p): continue
			var on_object: bool = s.items.has(p) or s.traps.has(p) or s.hazards.get(p,{}).get("visible",false) or p==s.stairs
			map_mark(p,colors[group],6 if on_object else 12)
	var marker := Rect2(map_center(s.pos)-Vector2(10,10),Vector2(20,20))
	draw_rect(marker,map_color("ffffff"),false,3.0)
	if not s.items.has(s.pos) and not s.traps.has(s.pos) and not s.hazards.get(s.pos,{}).get("visible",false) and s.pos != s.stairs:
		draw_rect(marker.grow(-4),map_color("ffffff"))

func hud():
	var s := display_game.s
	rect(0,0,1440,86,"24192ef5")
	rect(0,84,1440,2,"c18762")
	label("野原" if s.area=="field" else "地下 %d 階"%s.floor,28,55,29,GOLD,169)
	label("Lv. %d"%s.level,202,55,26,CREAM,106)
	var progress := "%d / %d"%[s.xp,display_game.xp_for(s.level+1)]
	centered("経験値",412,31,17,MUTED,214)
	var xp_size := 22
	while xp_size>12 and font.get_string_size(progress,HORIZONTAL_ALIGNMENT_LEFT,-1,xp_size).x > 214:
		xp_size -= 1
	centered(progress,412,62,xp_size,CREAM,214)
	bar(540,"体力",s.hp,s.max_hp,"ed6363","%d/%d"%[s.hp,s.max_hp])
	bar(997,"満腹度",s.food,s.max_food,"f4b348","%d%%"%ceili(100.0*s.food/s.max_food))
	var buffs := status_summary()
	var source := display_game.shot_source()
	var ammo := display_game.item_at(source.x,source.y)
	rect(1214,105,205,103+(buffs.size()+(1 if not ammo.is_empty() else 0))*28,"21172bee")
	label("野原" if s.area=="field" else s.dungeon_id,1226,132,20,GOLD)
	label("所持金  %d 円"%s.gold,1226,163,19,CREAM)
	label("ちから  %d / %d"%[s.strength,s.max_strength],1226,192,19,CREAM)
	var y := 220
	if not ammo.is_empty():
		label(fit_name("L　"+display_game.item_name(ammo),17,186),1226,y,17,display_game.item_color(ammo),186)
		y += 28
	for buff in buffs:
		label(buff,1226,y,17,"ff9d79" if buff=="モンスターハウス" else "cce2a4",186)
		y += 28
	rect(0,691,1440,119,"25192ff5")
	rect(0,691,1440,2,"c18762")
	label(display_game.note if display_game.note!="" else ("北西に根性の城　・　北東にまんじゅうの洞窟" if s.area=="field" else "%s　・　地下%d階　%s"%[s.dungeon_id,s.floor,s.biome]),35,737,22,CREAM,1080)
	label("攻撃  %d　 防御  %d"%[display_game.attack_power(),display_game.defense()],1130,737,23,GOLD)
	centered("QWE / AD / ZSC  移動　 O＋縦横  斜め　 K短押し  持ち物　 K＋移動  ダッシュ　 U  方向・マス目　 J  攻撃　 K＋J  足踏み　 L  遠距離　 I  メニュー",720,784,20,MUTED,1400)

func is_item_modal() -> bool:
	return mode in ["bag","item","bundle_put","bundle_contents","bundle_item","name"]

func name_button(i: int) -> Rect2:
	return Rect2(427+306*i,448,280,52)

func batch_button() -> Rect2:
	return Rect2(994,578,267,42)

func inventory_entry(i: int) -> Dictionary:
	match mode:
		"bag": return game.s.bag[i] if i < game.s.bag.size() else {}
		"bundle_put":
			var indices := game.storable_indices(item_index)
			return game.s.bag[indices[i]] if i < indices.size() else {}
	return {}

func fit_name(value: String, px: int, w: float) -> String:
	if font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x <= w: return value
	while value.length() > 0 and font.get_string_size(value+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > w: value = value.left(-1)
	return value+"…"

func inventory_grid():
	var bag: Array = game.s.bag
	var rows := choices()
	var n := rows.size()
	var heading := "持ち物"
	var hint := "U  整頓　　 J  道具を選ぶ　　 K  戻る"
	var count_text := "%02d  /  %02d" % [bag.size(),Dungeon.BAG_LIMIT]
	if mode != "bag":
		var bundle: Dictionary = bag[item_index]
		count_text = "空き  %d / %d" % [Items.spec(bundle.kind).capacity - bundle.used,Items.spec(bundle.kind).capacity]
		heading = "入れる道具"
		hint = "O  複数選択・解除　　 J  入れる　　 K  戻る"
	panel(148,88,1144,619)
	label("冒険の手帳   /   PACK",180,126,18,MUTED)
	label(heading,178,175,36,CREAM)
	label(count_text,916,168,25,GOLD,341,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in (Dungeon.BAG_LIMIT if mode == "bag" else n):
		var r: Rect2 = button_rect(i,n)
		var x := r.position.x; var y := r.position.y
		var active := i == cursor and i < n
		var item := inventory_entry(i) if i < n else {}
		rect(x,y,r.size.x,r.size.y, GOLD if active else "654257")
		rect(x+2,y+2,r.size.x-4,r.size.y-4,"553a4b" if active else "322337")
		label("%02d"%(i+1),x+10,y+23,16,GOLD if active else "ab8691")
		if i >= n: continue
		if item.is_empty():
			label("戻る",x+66,y+24,20,MUTED)
			continue
		draw_texture_rect(Art.category_icon(item),Rect2(x+43,y+3,23,23),false)
		var badge := ""
		if mode == "bag" and game.is_equipped(i): badge = "装備"
		elif mode == "bundle_put":
			var source_index: int = game.storable_indices(item_index)[i]
			if source_index in bundle_marks: badge = "選 %d" % (bundle_marks.find(source_index)+1)
		label(fit_name(game.item_name(item),19,382),x+78,y+21,19,game.item_color(item))
		if badge != "":
			rect(x+462,y+3,60,23,"344e49")
			centered(badge,x+492,y+20,16,"b8f6ce",56)
	var entry := inventory_entry(cursor)
	var description := game.item_details(entry) if not entry.is_empty() else ("道具を拾うとここに並びます。" if bag.is_empty() else "K で戻れます。")
	if mode == "bundle_put":
		if n == 1:
			var full := not game.can_store(bag[item_index])
			label("空きがありません。「のぞく」から中身を使うか、取り出してください。" if full else "入れられる道具がありません。装備中の道具やバンドルは入れられません。",181,608,21,CREAM)
			hint = "K  戻る"
		else:
			label("選択 %d 個　・　Oで印をつけた順に入れます。" % bundle_marks.size(),181,608,21,CREAM)
			var b := batch_button()
			draw_rect(b,Color("77664b" if bundle_marks.is_empty() else "59765d"))
			centered("選んだ道具を入れる  J",b.get_center().x,605,19,CREAM,b.size.x)
	else:
		label(fit_name(description,21,1070),181,608,21,CREAM)
	var line := error if error != "" else bag_message
	if line != "": label(fit_name(line,18,1070),181,637,18,"ffa7a7" if error != "" else "b5ecc6")
	else: label("黄色  未識別　　緑  自分で名づけた道具",181,637,18,MUTED)
	label("W/S  上下　 A/D  左右　 Q/E/Z/C  斜め　 "+hint,181,678,19,GOLD)

func bundle_panel():
	var bundle: Dictionary = game.s.bag[item_index]
	var contents: Array = bundle.contents
	var selecting := mode == "bundle_item"
	var index := content_index if selecting else cursor
	var focused := game.item_at(item_index,index)
	panel(148,92,1144,595)
	draw_texture_rect(Art.category_icon(bundle),Rect2(179,111,47,47),false)
	label(fit_name(game.item_name(bundle),30,765),240,148,30,game.item_color(bundle))
	label("空き  %d / %d" % [Items.spec(bundle.kind).capacity-bundle.used,Items.spec(bundle.kind).capacity],991,146,23,GOLD,268,HORIZONTAL_ALIGNMENT_RIGHT)
	label("中にある道具",181,189,20,MUTED)
	label("コマンド",828,189,20,MUTED)
	rect(801,171,2,404,"674456")
	for i in contents.size()+1:
		var r := content_rect(i)
		var x := r.position.x
		var y := r.position.y
		var active := i==index
		draw_rect(r,Color(GOLD if active else "634155"))
		draw_rect(r.grow(-2),Color("563848" if active else "2c2033"))
		if i == contents.size():
			centered("戻る",r.get_center().x,y+31,21,CREAM)
			continue
		var entry: Dictionary = contents[i]
		label("%02d"%(i+1),x+12,y+30,16,GOLD if active else MUTED)
		draw_texture_rect(Art.category_icon(entry),Rect2(x+47,y+6,34,34),false)
		label(fit_name(game.item_name(entry),22,446),x+94,y+31,22,game.item_color(entry))
		if entry.get("quick",false): label("L",x+558,y+31,21,GOLD)
	if selecting:
		var options := choices()
		for i in options.size():
			var r: Rect2 = button_rect(i,options.size())
			draw_rect(r,Color(GOLD if cursor==i else "66445a"))
			draw_rect(r.grow(-2),Color("f6ac5c" if cursor==i else "462f45"))
			centered(options[i],r.get_center().x,r.position.y+32,23,INK if cursor==i else CREAM,410)
	elif not focused.is_empty():
		draw_texture_rect(Art.category_icon(focused),Rect2(996,253,96,96),false)
		centered("J でコマンドを開く",1044,413,25,GOLD,427)
		centered("装備するときは取り出そう。" if Items.slot_of(focused)!="" else "中に入れたまま使えます。",1044,458,21,CREAM,427)
	else:
		centered("中は空です。" if contents.is_empty() else "バンドルの操作に戻る",1044,372,24,CREAM,427)
	var info := "" if focused.is_empty() else game.item_details(focused)
	if bag_message!="": info = bag_message
	if error!="": info = error
	label(fit_name(info,20,1075),182,612,20,CREAM if error=="" else "ffa7a7")
	label("W/S　選択　　 J　決定　　 A / K　中身に戻る" if selecting else "W/S　選択　　 J / D　コマンド　　 K　戻る",182,656,20,GOLD)

func name_dialog():
	var item := game.item_at(item_index,content_index)
	panel(342,168,756,437)
	centered("道具に名づけ",720,239,38,GOLD,670)
	centered(game.item_name(item),720,305,24,game.item_color(item),645)
	centered("ひらがな・カタカナ・アルファベット　／　16文字まで",720,424,18,MUTED,650)
	for i in 2:
		var r := name_button(i)
		draw_rect(r,Color("766049" if i == 0 else "583d50"))
		centered("決定 （Enter）" if i == 0 else "キャンセル （Esc）",r.get_center().x,482,21,CREAM,r.size.x)
	centered(error if error != "" else "空欄で決定すると、元の未識別名に戻ります。",720,560,18,MUTED,680)

func wrapped_centered(value: String,y: int,color: String = CREAM,max_width := 650):
	var lines := [""]
	for character in value:
		var line: String = lines[-1] + character
		if font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x > max_width and not lines[-1].is_empty():
			lines.append(character)
		else:
			lines[-1] = line
	for i in mini(2,lines.size()):
		centered(lines[i],720,y+i*26,21,color,max_width)

const SLIDER := Rect2(607,304,340,12)

func change_setting(direction: int, fine := false):
	if cursor == 0:
		options.opacity = clampi(options.opacity + direction*(1 if fine else 5),0,100)
	elif cursor == 1:
		options.fast = direction>0
	elif cursor == 2:
		options.grid = direction>0
	else: return
	save_settings()
	chime(520)

func save_settings():
	art.queue_redraw()
	error = "" if options.save() else "設定を保存できませんでした。"
	queue_redraw()

func settings_mouse(event: InputEvent):
	var point: Vector2 = event.position
	var click: bool = event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		if dragging_opacity: save_settings()
		dragging_opacity = false
		return
	if click and SLIDER.grow(23).has_point(point): dragging_opacity = true
	if dragging_opacity:
		cursor = 0
		options.opacity = clampi(roundi((point.x-SLIDER.position.x)*100/SLIDER.size.x),0,100)
		queue_redraw()
		return
	for i in choices().size():
		if not setting_row(i).has_point(point): continue
		cursor = i
		if click:
			if cursor==0: change_setting(1 if point.x>SLIDER.get_center().x else -1)
			elif cursor in [1,2]: change_setting(1 if point.x>=835 else -1)
			else: choose()
		queue_redraw()
		return

func setting_row(i: int) -> Rect2:
	return Rect2(345,268+i*91,750,78)

func settings_panel():
	panel(301,144,838,590)
	centered("設定",720,219,38,GOLD)
	for i in choices().size():
		var r := setting_row(i)
		draw_rect(r,Color(GOLD if i==cursor else "705063"))
		draw_rect(r.grow(-2),Color("563948" if i==cursor else "2b2034"))
	label("マップの不透明度",367,318,23)
	draw_rect(SLIDER,Color("1d1528"))
	var width := options.opacity*SLIDER.size.x/100.0
	draw_rect(Rect2(SLIDER.position,Vector2(width,SLIDER.size.y)),Color("87dcb9"))
	rect(SLIDER.position.x+width-5,294,10,33,GOLD)
	centered("%d％"%options.opacity,1023,320,27,GOLD,112)
	for row in [1,2]:
		var y := int(setting_row(row).position.y)+48
		label(choices()[row],367,y,24)
		var values := ["遅い","早い"] if row==1 else ["OFF","ON"]
		for i in 2:
			var active: bool = (i==1)==(options.fast if row==1 else options.grid)
			rect(620+216*i,y-34,200,51,GOLD if active else "352737")
			centered(values[i],720+216*i,y,24,INK if active else MUTED,190)
	centered("戻る",720,589,26,CREAM)
	centered("W / S  選択　　 A / D  変更　　 Q / E  1％ずつ　　 K  戻る",720,665,20,GOLD,780)
	var hint := "Uを押している間はマス目と正面の赤いマスを表示します。" if cursor==2 else "設定は自動で保存されます。"
	centered(hint if error=="" else error,720,699,18,MUTED if error=="" else "ff9881",760)

func modal():
	rect(0,0,1440,810,"180e2488")
	if mode=="settings":
		settings_panel()
		return
	if mode=="castle" or mode=="pry":
		panel(307,129,826,528)
		var castle := mode=="castle"
		centered("根性の城" if castle else "こじ開ける",720,210,38,GOLD)
		var intro := ["高難度の「真のもっと不思議ダンジョン」。","小・普通・大のまんじゅうは出ない。","自分は致命傷を受けても30％の確率でHPが1残る。","末尾が9の階では、敵もHP1で踏ん張る。"] if castle else ["バンドルを壊すと、中身はすべて床に落ちます。","こじ開けてもいいですか？"]
		for i in intro.size(): centered(intro[i],720,261+i*34,21,CREAM,775)
		buttons()
		centered(error if error!="" else "W / S  選択　　 J  決定　　 K  戻る",720,586,21,MUTED if error=="" else "ff9d9d",750)
		return
	if mode in ["bundle_contents","bundle_item"]:
		bundle_panel()
		return
	if compact_inventory():
		inventory_grid()
		return
	if mode == "name":
		name_dialog()
		return
	var high := is_item_modal()
	panel(320 if high else 420,112 if high else 188,800 if high else 600,586 if high else 434)
	var s := game.s
	var titles := {"menu":"冒険メニュー","bag":"持ち物　%d / %d"%[s.bag.size(),Dungeon.BAG_LIMIT],
		"foot":"足元","stairs":"階段を見つけた！","dead":"力尽きてしまった…"}
	var sub := ""
	var title_color := GOLD
	if high:
		var item: Dictionary = s.bag[item_index]
		if mode == "item": sub = game.item_details(item)
		titles[mode] = game.item_name(item)
		title_color = game.item_color(item)
	else:
		match mode:
			"menu": sub = "攻撃 %d　防御 %d　%d円　%d ターン"%[game.attack_power(),game.defense(),s.gold,s.turns]
			"foot":
				if game.at_castle_gate(): sub = "根性の城の入口がある。"
				elif s.pos==s.stairs: sub = "階段がある。"
				elif s.hazards.has(s.pos):
					var trap: Dictionary = s.hazards[s.pos]
					sub = "%s　%s" % [trap.kind,"壊れない" if trap.uses < 0 else "残り%d回" % trap.uses]
				elif s.items.has(s.pos): sub = game.item_name(s.items[s.pos])+"が落ちている。"
				else: sub = "何もありません。"
			"stairs": sub = "地下 %d 階へ進みますか？"%(s.floor+1)
			"dead": sub = "地下 %d 階　　レベル %d　　%d ターン"%[s.floor,s.level,s.turns]
	centered(titles[mode],720,173 if high else 260,34,title_color,760 if high else 550)
	var sub_color: String = game.item_color(s.items[s.pos]) if mode=="foot" and s.items.has(s.pos) else CREAM
	wrapped_centered(sub,211 if high else 311,sub_color,700 if high else 520)
	buttons()
	var help := "W  S　選択　　 J　決定　　 K　戻る"
	if mode == "dead": help = "J　決定"
	wrapped_centered(error if error!="" else help,658 if high else 586,"ff9d9d" if error!="" else MUTED,690 if high else 520)

func draw_hp_numbers():
	var occupied: Array[Rect2] = []
	var camera := art.camera_center()
	for i in range(hp_numbers.size()-1,-1,-1):
		var entry := hp_numbers[i]
		var actor: Dictionary = entry.actor
		if not display_game.vision_visible(actor.pos): continue
		var tile := Vector2(actor.pos)
		if is_same(actor,display_game.s): tile = view_pos()
		elif actor.has("id") and actor.has("kind"): tile = enemy_view(actor)
		var center := Vector2(720,405) + (tile-camera)*Vector2(Art.CELL)*3
		if actor.has("id") and actor.has("kind"): center += strike_motion(actor)*3
		if center.x < 0 or center.x > 1440 or center.y < 66 or center.y > 716: continue
		var t: float = entry.age / NUMBER_TIME
		var amount := "%+d" % entry.delta
		var tone := Color("ff605c" if entry.delta<0 else "65f692")
		tone.a = clampf((1.0-t)*4.0,0.0,1.0)
		var ink := Color("1a1029")
		ink.a = tone.a
		var w := font.get_string_size(amount,HORIZONTAL_ALIGNMENT_LEFT,-1,30).x
		var x := clampf(center.x-w*.5,6,1434-w)
		var y := center.y-44.0-30.0*(1.0-pow(1.0-t,2))
		# 連続攻撃・反射・即時回復の数字が同じ場所で重ならないようにする。
		var box := Rect2(x-3,y-27,w+6,33)
		while occupied.any(func(other): return other.intersects(box)):
			box.position.y -= 34
		if box.position.y < 90:
			box.position.y = maxf(90,center.y+25)
			while occupied.any(func(other): return other.intersects(box)):
				box.position.y += 34
		occupied.append(box)
		var pos := (box.position+Vector2(3,27)).round()
		draw_string_outline(font,pos,amount,HORIZONTAL_ALIGNMENT_LEFT,-1,30,7,ink)
		draw_string(font,pos,amount,HORIZONTAL_ALIGNMENT_LEFT,-1,30,tone)

func _draw():
	if mode == "title":
		title()
		return
	minimap()
	if flash>0: rect(0,0,1440,810,Color(1,.2,.1,flash))
	if not hp_numbers.is_empty(): draw_hp_numbers()
	hud()
	if mode!="play": modal()
