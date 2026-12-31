extends Node2D

const Dungeon = preload("res://dungeon.gd")
const Art = preload("res://art.gd")
const Items = preload("res://items.gd")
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
var dash := false
var turning := false
## マスからマスへの移動アニメーション（0→1）。押しっぱなしなら止まらずに次の一歩へつなぐ。
const WALK_TIME := .16
const DASH_TIME := .065
var walk_t := 1.0
var walk_len := WALK_TIME
var from_pos := Vector2i.ZERO
var enemy_from := {}
var fx := []
var fx_t := 0.0
var swing := 0.0
var flash := 0.0
var error := ""
var art := Art.new()
var font := SystemFont.new()
var sound := preload("res://sound.gd").new()
var attack_held := false
var wait_delay := 0.0
var next_draw := 0.0

func _ready():
	game.hp_changed.connect(on_hp_changed)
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

func chime(kind):
	sound.play_cue(kind)

func show_mode(value: String, selected := 0):
	if value == "title" or mode == "title": clear_numbers()
	if is_instance_valid(name_field) and value != "name":
		name_field.release_focus()
		name_field.hide()
		name_field.queue_free()
		name_field = null
	if mode != "bundle_put" or value != "bundle_put": bundle_marks.clear()
	if value not in ["bundle_item","name"]: content_index = -1
	bag_message = ""
	mode = value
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
		"shot","crystal":
			commands.append(["撃つ","shoot"])
			var ready: bool = item.get("quick",false) if content_index >= 0 else game.is_equipped(item_index)
			commands.append(["装填を外す" if ready else "装填する（L）","ready"])
		"bundle":
			# 機能の差は試して見分ける。コマンド一覧で正体を教えない。
			return [["のぞく","contents"],["入れる","put"],["投げる","throw"],["置く","drop"],["名づけ","name"]]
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
		error = "残りの容量まで選択済み。Lで選び直せる。"
		queue_redraw()
		return
	error = ""
	chime(520)
	queue_redraw()

func choices() -> Array:
	match mode:
		"title": return ["プレイ", "終了"]
		"menu": return ["持ち物", "足元", "中断"]
		"stairs": return ["洞窟に入る" if game.s.area=="field" else "階段を下る", "キャンセル"]
		"dead": return ["メニューへ"]
		"foot":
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
	if ok and cue != "": chime(cue)
	if ok or game.s.turns != t or game.s.fast_phase != phase:
		if game.distance(before.pos,game.s.pos) > 2: finish_walk()
		else: animate(before, WALK_TIME)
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
			if cursor == 0: show_mode("bag")
			elif cursor == 1: show_mode("foot")
			elif game.suspend(): show_mode("title")
			else:
				error = "保存できませんでした。空き容量をご確認ください。"
				queue_redraw()
		"bag":
			if game.s.bag.is_empty(): show_mode("menu")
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
			if game.s.pos == game.s.stairs: show_mode("stairs")
			elif game.s.items.has(game.s.pos):
				if game.can_act(): game.take()
				show_mode("play")
				after_turn()
			else: show_mode("menu",1)
		"stairs":
			if cursor == 0 and game.descend():
				clear_numbers()
				finish_walk()
				queued = 0
				fx.clear()
				fx_t = 0
				chime(990)
			show_mode("play")
			after_turn()
		"dead": show_mode("title")

func back():
	chime(390)
	match mode:
		"menu","stairs": show_mode("play")
		"bag": show_mode("menu")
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
	last_battle = null

func after_turn():
	if not game.effects.is_empty():
		fx = game.effects.duplicate()
		fx_t = .35
		game.effects.clear()
	if game.s.hp <= 0:
		var ending := game.note
		var lost_floor: int = game.s.floor
		last_battle = Dungeon.new()
		last_battle.s = game.s
		last_battle.note = ending
		game.start_field()
		game.note = "%s 地下%d階から野原に戻った。洞窟で再挑戦できる。" % [ending,lost_floor]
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
func snapshot() -> Dictionary:
	var enemies := {}
	for e in game.s.enemies: enemies[e.id] = e.pos
	return {"pos": game.s.pos, "enemies": enemies}

func animate(before: Dictionary, length: float, carry := 0.0):
	from_pos = before.pos
	enemy_from = before.enemies
	walk_len = length
	walk_t = clampf(carry / length, 0, .99)

func walking() -> bool:
	return walk_t < 1

func finish_walk():
	walk_t = 1
	enemy_from = {}

func smooth(t: float) -> float:
	return t

## 描画用：補間したプレイヤーの位置（マス単位）
func view_pos() -> Vector2:
	var dest := Vector2(display_game.s.pos)
	return Vector2(from_pos).lerp(dest, smooth(walk_t)) if walking() else dest

func enemy_view(e: Dictionary) -> Vector2:
	if not walking() or not enemy_from.has(e.id): return Vector2(e.pos)
	var a: Vector2i = enemy_from[e.id]
	if game.distance(a, e.pos) > 2: return Vector2(e.pos)
	return Vector2(a).lerp(Vector2(e.pos), smooth(walk_t))

func step(key: int, carry := 0.0):
	var old_turn: int = game.s.turns
	var d: Vector2i = DIRECTIONS[key]
	var old_hp: int = game.s.hp
	if turning:
		game.s.face = d
		held = 0
		after_turn()
		return
	var before := snapshot()
	if game.move(d,dash):
		animate(before, DASH_TIME if dash else WALK_TIME, carry)
		if game.s.hp < old_hp:
			flash = .18
			chime(175)
			held = 0
		elif game.s.items.has(game.s.pos) or not game.note.is_empty():
			held = 0
			chime(780)
		if game.s.pos == game.s.stairs and game.s.hp > 0:
			held = 0
			queued = 0
			if game.s.area=="field" and game.enter_cave():
				clear_numbers()
				finish_walk()
				chime("stairs")
			else: show_mode("stairs")
	else:
		held = 0
		if old_turn != game.s.turns: animate(before,WALK_TIME)
	after_turn()

func do_wait():
	if mode!="play" or game.s.area=="field": return
	held = 0
	queued = 0
	finish_walk()
	var before := snapshot()
	var hp: int = game.s.hp
	if game.wait_turn():
		animate(before,DASH_TIME)
		if game.s.hp<hp: flash = .18
		after_turn()

func _process(delta):
	art.tick += delta
	if mode=="play" and dash and attack_held and game.s.area=="dungeon":
		wait_delay -= delta
		if wait_delay<=0.0:
			do_wait()
			wait_delay = .16
	next_draw -= delta
	var busy := walking() or swing > 0 or flash > 0 or fx_t > 0 or not hp_numbers.is_empty()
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
			queued = 0
			if next != 0 and mode == "play":
				step(next, carry)
	if busy:
		swing = maxf(0,swing-delta*6)
		flash = maxf(0,flash-delta)
		fx_t = maxf(0,fx_t-delta)
		art.queue_redraw()
		queue_redraw()
	elif next_draw <= 0:
		next_draw = .085
		art.queue_redraw()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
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
	if key == KEY_K and (mode == "play" or not event.pressed): dash = event.pressed
	if key == KEY_U and (mode == "play" or not event.pressed): turning = event.pressed
	if key == KEY_J: attack_held = event.pressed and mode=="play"
	if mode=="play" and event.pressed and key in [KEY_J,KEY_K] and attack_held and dash:
		do_wait()
		wait_delay = .34
		return
	if not event.pressed:
		if key == held: held = 0
		return
	if mode != "play":
		if mode == "bag" and key == KEY_U:
			cursor = game.sort_bag(cursor)
			chime("sort")
			bag_message = "整頓した。装備中の道具が先頭。"
			queue_redraw()
		elif mode == "bundle_put" and key == KEY_L: toggle_bundle_mark()
		elif mode == "bundle_contents" and key in [KEY_RIGHT,KEY_D] and cursor < choices().size()-1: choose()
		elif mode == "bundle_item" and key in [KEY_LEFT,KEY_A]: back()
		elif compact_inventory() and key in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:
			var other := cursor + (10 if cursor < 10 else -10)
			if other >= 0 and other < choices().size():
				cursor = other
				chime(520)
				queue_redraw()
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
		held = key
		if walking(): queued = key
		else: step(key)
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
		animate(before, WALK_TIME)
		if game.s.hp < before_hp: flash = .18
		swing = 0 if asleep else 1
		after_turn()
	elif key == KEY_L:
		var before := snapshot()
		var turns: int = game.s.turns
		if game.shoot():
			chime("throw")
			animate(before,WALK_TIME)
		elif turns != game.s.turns: animate(before,WALK_TIME)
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
	if compact_inventory(): return 0
	return clampi(cursor-3,0,maxi(0,n-6))

func compact_inventory() -> bool:
	return mode in ["bag","bundle_put"]

func visible_rows(n: int) -> Array:
	return range(n) if compact_inventory() or mode in ["bundle_contents","bundle_item"] else range(first_row(n),mini(n,first_row(n)+6))

func content_rect(i: int) -> Rect2:
	return Rect2(181,207+i*53,596,47)

func button_rect(i,n):
	if mode == "bundle_contents": return content_rect(i)
	if mode == "bundle_item": return Rect2(828,207+i*53,432,47)
	if compact_inventory(): return Rect2(179+(int(i)/10)*548,196+(int(i)%10)*37,534,34)
	if mode == "title": return Rect2(134,444+i*89,410,72)
	if is_item_modal(): return Rect2(380,261+(i-first_row(n))*60,680,52)
	return Rect2(485,410-(mini(n,6)-1)*30+(i-first_row(n))*60,470,52)

func buttons():
	var rows := choices()
	var n := rows.size()
	for i in range(first_row(n),mini(n,first_row(n)+6)):
		var r: Rect2 = button_rect(i,n)
		var active := cursor==i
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
	for pair in [["sleep","眠り"],["speed","倍速"],["protection","保護"],["sword_anko","宝刀：攻撃2倍"]]:
		var left := display_game.effect_left(pair[0])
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

func minimap():
	var s := display_game.s
	rect(1199,105,212,155,"21172bee")
	for p in s.explored:
		if s.water.has(p): rect(1207+p.x*5,114+p.y*5,5,5,"4595b4")
		elif s.walk.has(p): rect(1207+p.x*5,114+p.y*5,5,5,"956a6c")
	for p in s.items:
		if s.explored.has(p): rect(1207+p.x*5,114+p.y*5,5,5,"72dce6")
	for p in s.traps:
		if s.explored.has(p): rect(1207+p.x*5,114+p.y*5,5,5,"ed8daa")
	if s.explored.has(s.stairs): rect(1206+s.stairs.x*5,113+s.stairs.y*5,7,7,GOLD)
	var colors := {"enemies":"bade72","npcs":"ff9871","allies":"bea4ff"}
	for group in colors:
		for actor in s[group]:
			var p: Vector2i = actor.pos
			if actor.hp <= 0 or not display_game.map_in_sight(p): continue
			var inset := 1 if s.items.has(p) or s.traps.has(p) or p==s.stairs else 0
			rect(1207+p.x*5+inset,114+p.y*5+inset,5-2*inset,5-2*inset,colors[group])
	# 階段やダッシュで踏んだ道具の色が白い現在地マーカーの中に残る。
	var marker := Rect2(1207+s.pos.x*5,114+s.pos.y*5,5,5)
	draw_rect(marker,Color.WHITE,false,2.0)
	if not s.items.has(s.pos) and not s.traps.has(s.pos) and s.pos != s.stairs:
		draw_rect(marker,Color.WHITE)

func hud():
	var s := display_game.s
	rect(0,0,1440,86,"24192ef5")
	rect(0,84,1440,2,"c18762")
	label("野原" if s.area=="field" else "地下 %d 階"%s.floor,34,55,30,GOLD)
	label("Lv. %d"%s.level,207,55,27)
	label("経験値  %d / %d"%[s.xp,display_game.xp_for(s.level+1)],324,54,22,MUTED)
	bar(540,"体力",s.hp,s.max_hp,"ed6363","%d/%d"%[s.hp,s.max_hp])
	bar(997,"満腹度",s.food,s.max_food,"f4b348","%d%%"%ceili(100.0*s.food/s.max_food))
	minimap()
	var buffs := status_summary()
	var source := display_game.shot_source()
	var ammo := display_game.item_at(source.x,source.y)
	rect(1199,264,212,76+(buffs.size()+(1 if not ammo.is_empty() else 0))*28,"21172bee")
	label("所持金  %d 円"%s.gold,1213,290,21,GOLD)
	label("ちから  %d / %d"%[s.strength,s.max_strength],1213,319,19,CREAM)
	var y := 346
	if not ammo.is_empty():
		label(fit_name("L　"+display_game.item_name(ammo),17,190),1213,y,17,display_game.item_color(ammo),190)
		y += 28
	for buff in buffs:
		label(buff,1213,y,17,"cce2a4",190)
		y += 28
	rect(0,691,1440,119,"25192ff5")
	rect(0,691,1440,2,"c18762")
	label(display_game.note if display_game.note!="" else ("野原　・　北東に洞窟" if s.area=="field" else "まんじゅうの洞窟　・　地下%d階　%s"%[s.floor,s.biome]),35,737,22,CREAM,1080)
	label("攻撃  %d　 防御  %d"%[display_game.attack_power(),display_game.defense()],1130,737,23,GOLD)
	centered("QWE / A D / ZSC　移動　　K＋移動　ダッシュ　　U＋移動　方向　　J　攻撃　　K＋J　足踏み　　L　遠距離　　I　持ち物",720,784,20,MUTED,1400)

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
		hint = "L  複数選択・解除　　 J  入れる　　 K  戻る"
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
		draw_texture_rect(Art.category_icon(item),Rect2(x+42,y+4,26,26),false)
		var badge := ""
		if mode == "bag" and game.is_equipped(i): badge = "装備"
		elif mode == "bundle_put":
			var source_index: int = game.storable_indices(item_index)[i]
			if source_index in bundle_marks: badge = "選 %d" % (bundle_marks.find(source_index)+1)
		label(fit_name(game.item_name(item),20,388),x+78,y+24,20,game.item_color(item))
		if badge != "":
			rect(x+462,y+5,60,24,"344e49")
			centered(badge,x+492,y+23,16,"b8f6ce",56)
	var entry := inventory_entry(cursor)
	var description := game.item_details(entry) if not entry.is_empty() else ("道具を拾うとここに並びます。" if bag.is_empty() else "K で戻れます。")
	if mode == "bundle_put":
		if n == 1:
			var full := not game.can_store(bag[item_index])
			label("空きがありません。「のぞく」から中身を使うか、取り出してください。" if full else "入れられる道具がありません。装備中の道具やバンドルは入れられません。",181,608,21,CREAM)
			hint = "K  戻る"
		else:
			label("選択 %d 個　・　Lで印をつけた順に入れます。" % bundle_marks.size(),181,608,21,CREAM)
			var b := batch_button()
			draw_rect(b,Color("77664b" if bundle_marks.is_empty() else "59765d"))
			centered("選んだ道具を入れる  J",b.get_center().x,605,19,CREAM,b.size.x)
	else:
		label(fit_name(description,21,1070),181,608,21,CREAM)
	var line := error if error != "" else bag_message
	if line != "": label(fit_name(line,18,1070),181,637,18,"ffa7a7" if error != "" else "b5ecc6")
	else: label("黄色  未識別　　緑  自分で名づけた道具",181,637,18,MUTED)
	label("W/S  上下　 A/D  左右　　 "+hint,181,678,19,GOLD)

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

func modal():
	rect(0,0,1440,810,"180e2488")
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
			"foot": sub = "階段がある。" if s.pos==s.stairs else (game.item_name(s.items[s.pos])+"が落ちている。" if s.items.has(s.pos) else "何もありません。")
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
		var center := Vector2(720,405) + (tile-camera)*72
		if center.x < 0 or center.x > 1440 or center.y < 66 or center.y > 716: continue
		var t: float = entry.age / NUMBER_TIME
		var amount := "%+d" % entry.delta
		var tone := Color("ff605c" if entry.delta<0 else "65f692")
		tone.a = clampf((1.0-t)*4.0,0.0,1.0)
		var ink := Color("1a1029")
		ink.a = tone.a
		var w := font.get_string_size(amount,HORIZONTAL_ALIGNMENT_LEFT,-1,30).x
		var x := clampf(center.x-w*.5,6,1434-w)
		var y := center.y-26.0-32.0*(1.0-pow(1.0-t,2))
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
	if flash>0: rect(0,0,1440,810,Color(1,.2,.1,flash))
	if not hp_numbers.is_empty(): draw_hp_numbers()
	hud()
	if mode!="play": modal()
