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
var mode := "title"
var cursor := 0
var item_index := 0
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
var sound := AudioStreamPlayer.new()
var tones := {}
var next_draw := 0.0

func _ready():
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
	sound.volume_db = -14
	for hz in [175,260,390,520,660,780,990]:
		var stream := AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = 22050
		var samples := PackedByteArray()
		samples.resize(4400)
		for i in 2200:
			var t := i/2200.0
			var wave := sin(TAU*hz*t*.1) + .25*sin(TAU*hz*t*.2)
			samples.encode_s16(i*2,int(wave*17000*(1-t)*(1-t)*minf(1,t*40)))
		stream.data = samples
		tones[hz] = stream

func chime(hz: int):
	if DisplayServer.get_name()=="headless": return
	sound.stream = tones[hz]
	sound.play()

func show_mode(value: String, selected := 0):
	mode = value
	cursor = selected
	held = 0
	error = ""
	art.queue_redraw()
	queue_redraw()

func actions() -> Array:
	if item_index < 0 or item_index >= game.s.bag.size(): return []
	var item: Dictionary = game.s.bag[item_index]
	match Items.type_of(item):
		"weapon", "shield":
			return [["外す" if game.is_equipped(item_index) else "装備する","equip"], ["置く","drop"]]
		"food": return [["食べる","eat"], ["置く","drop"]]
		"shot": return [["撃つ","shoot"], ["置く","drop"]]
		"bundle":
			var data := Items.spec(item.kind)
			var commands := [["入れる","put"], ["取り出す" if data.get("retrieve",false) else "中身を見る","contents"]]
			if not data.get("retrieve",false): commands.append(["こじ開ける","pry"])
			commands.append(["置く","drop"])
			return commands
	return []

func choices() -> Array:
	match mode:
		"title": return ["プレイ", "終了"]
		"menu": return ["持ち物", "足元", "中断"]
		"stairs": return ["階段を下る", "キャンセル"]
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
		"item": return actions().map(func(a): return a[0]) + ["戻る"]
		"bundle_put":
			var indices := game.storable_indices(item_index)
			return indices.map(func(i): return game.item_name(game.s.bag[i])) + ["戻る"]
		"bundle_contents":
			return game.s.bag[item_index].contents.map(func(item): return game.item_name(item)) + ["戻る"]
		"bundle_pry": return ["こじ開ける", "キャンセル"]
	return []

func take_turn(command: Callable):
	var before := snapshot()
	var hp: int = game.s.hp
	var t: int = game.s.turns
	var phase: int = game.s.fast_phase
	var ok: bool = command.call()
	if ok or game.s.turns != t or game.s.fast_phase != phase:
		if game.distance(before.pos,game.s.pos) > 2: finish_walk()
		else: animate(before, WALK_TIME)
		show_mode("play")
		if game.s.hp < hp: flash = .18
		after_turn()
	else:
		error = game.note
		queue_redraw()

func choose():
	if mode != "title" or cursor != 1: chime(660)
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
			else: game.start()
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
		"item":
			var commands := actions()
			if cursor >= commands.size():
				show_mode("bag",item_index)
				return
			match commands[cursor][1]:
				"equip": take_turn(func(): return game.equip(item_index))
				"eat": take_turn(func(): return game.eat(item_index))
				"shoot": take_turn(func(): return game.shoot(item_index))
				"drop": take_turn(func(): return game.drop_bag(item_index))
				"put": show_mode("bundle_put")
				"contents": show_mode("bundle_contents")
				"pry": show_mode("bundle_pry", 1)
		"bundle_put":
			var indices := game.storable_indices(item_index)
			if cursor >= indices.size(): show_mode("item")
			else: take_turn(func(): return game.put_bundle(item_index,indices[cursor]))
		"bundle_contents":
			var bundle: Dictionary = game.s.bag[item_index]
			if cursor >= bundle.contents.size(): show_mode("item")
			elif Items.spec(bundle.kind).get("retrieve",false):
				take_turn(func(): return game.get_bundle(item_index,cursor))
		"bundle_pry":
			if cursor == 0: take_turn(func(): return game.pry_bundle(item_index))
			else: show_mode("item")
		"foot":
			if game.s.pos == game.s.stairs: show_mode("stairs")
			elif game.s.items.has(game.s.pos):
				if game.can_act(): game.take()
				show_mode("play")
				after_turn()
			else: show_mode("menu",1)
		"stairs":
			if cursor == 0 and game.descend():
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
		"item": show_mode("bag",item_index)
		"bundle_put","bundle_contents","bundle_pry": show_mode("item")
		"foot": show_mode("menu",1)

func after_turn():
	if not game.effects.is_empty():
		fx = game.effects.duplicate()
		fx_t = .35
		game.effects.clear()
	if game.s.hp <= 0: show_mode("dead")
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
	return Vector2(from_pos).lerp(Vector2(game.s.pos), smooth(walk_t)) if walking() else Vector2(game.s.pos)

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
			show_mode("stairs")
	else:
		held = 0
		if old_turn != game.s.turns: animate(before,WALK_TIME)
	after_turn()

func _process(delta):
	art.tick += delta
	next_draw -= delta
	var busy := walking() or swing > 0 or flash > 0 or fx_t > 0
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
		turning = false

func _input(event):
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		if mode=="play": return
		var n := choices().size()
		for i in range(first_row(n),mini(n,first_row(n)+6)):
			if button_rect(i,n).has_point(event.position):
				cursor = i
				queue_redraw()
				if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
					choose()
				return
		return
	if not event is InputEventKey or event.echo: return
	var key: int = event.keycode if event.keycode else event.physical_keycode
	if key == KEY_K: dash = event.pressed
	if key == KEY_U: turning = event.pressed
	if not event.pressed:
		if key == held: held = 0
		return
	if mode != "play":
		if key in [KEY_W,KEY_UP,KEY_S,KEY_DOWN]:
			cursor = posmod(cursor+(-1 if key in [KEY_W,KEY_UP] else 1),choices().size())
			chime(520)
			queue_redraw()
		elif key in [KEY_K, KEY_I, KEY_ESCAPE]: back()
		elif key in [KEY_J,KEY_ENTER,KEY_SPACE]: choose()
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
		chime(260 if game.attack() else 390)
		animate(before, WALK_TIME)
		if game.s.hp < before_hp: flash = .18
		swing = 0 if asleep else 1
		after_turn()
	elif key == KEY_L:
		var before := snapshot()
		var turns: int = game.s.turns
		if game.shoot() or turns != game.s.turns: animate(before,WALK_TIME)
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
	return clampi(cursor-3,0,maxi(0,n-6))

func button_rect(i,n):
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
	var s := game.s
	var rows := []
	for pair in [["sleep","眠り"],["speed","倍速"],["protection","保護"],["sword_anko","宝刀：攻撃2倍"]]:
		var left := game.effect_left(pair[0])
		if left > 0: rows.append("%s %d" % [pair[1],mini(left,30) if pair[0]=="sword_anko" else left])
	for pair in [["zunda_food","ずんだ：状態防止"],["kinako_food","きなこ：満タンで粉"],["anko_food","あんこ：被ダメージ軽減"]]:
		if s.floor_status.has(pair[0]): rows.append(pair[1])
	var sword := game.gear_item("剣")
	if sword.get("kind","") == "まんじゅうの宝刀":
		rows.append("宝刀 ず%d き%d あ%d" % [mini(s.sword_kills.get("zunda",0),3),mini(s.sword_kills.get("kinako",0),3),mini(s.sword_kills.get("anko",0),3)])
	var shield := game.gear_item("盾")
	if shield.get("kind","") == "まんじゅうの宝盾":
		var element := game.treasure_element(shield)
		if element != "":
			rows.append("宝盾：%s %d" % [Dungeon.ELEMENT_NAMES[element],mini(Dungeon.TREASURE_SHIELD_TURNS,shield.element_until-s.turns)])
		else: rows.append("宝盾：%d / %d" % [shield.get("charge",0),Dungeon.TREASURE_SHIELD_THRESHOLD])
	return rows

func hud():
	var s := game.s
	rect(0,0,1440,86,"24192ef5")
	rect(0,84,1440,2,"c18762")
	label("地下 %d 階"%s.floor,34,55,30,GOLD)
	label("Lv. %d"%s.level,207,55,27)
	label("経験値  %d / %d"%[s.xp,game.xp_for(s.level+1)],324,54,22,MUTED)
	bar(540,"体力",s.hp,s.max_hp,"ed6363","%d/%d"%[s.hp,s.max_hp])
	bar(997,"満腹度",s.food,s.max_food,"f4b348","%d%%"%ceili(100.0*s.food/s.max_food))
	rect(1199,105,212,155,"21172bee")
	for p in s.walk: rect(1207+p.x*5,114+p.y*5,5,5,"956a6c")
	for p in s.water: rect(1207+p.x*5,114+p.y*5,5,5,"4595b4")
	for p in s.items: rect(1207+p.x*5,114+p.y*5,5,5,"72dce6")
	for e in s.enemies: rect(1207+e.pos.x*5,114+e.pos.y*5,5,5,"bade72")
	rect(1206+s.stairs.x*5,113+s.stairs.y*5,7,7,GOLD)
	rect(1205+s.pos.x*5,112+s.pos.y*5,9,9,"ffffff")
	var buffs := status_summary()
	var ammo := game.selected_shot()
	rect(1199,264,212,76+(buffs.size()+(1 if ammo>=0 else 0))*28,"21172bee")
	label("所持金  %d 円"%s.gold,1213,290,21,GOLD)
	label("ちから  %d / %d"%[s.strength,s.max_strength],1213,319,19,CREAM)
	var y := 346
	if ammo >= 0:
		label("L　"+game.item_name(s.bag[ammo]),1213,y,17,"9fdfd9",190)
		y += 28
	for buff in buffs:
		label(buff,1213,y,17,"cce2a4",190)
		y += 28
	rect(0,691,1440,119,"25192ff5")
	rect(0,691,1440,2,"c18762")
	label(game.note if game.note!="" else "まんじゅうの洞窟　・　地下 %d 階"%s.floor,35,737,22,CREAM,1080)
	label("攻撃  %d　 防御  %d"%[game.attack_power(),game.defense()],1130,737,23,GOLD)
	centered("QWE / A D / ZSC　移動　　 K ＋ 移動　ダッシュ　　 U ＋ 移動　方向　　 J　攻撃　　 L　飛び道具　　 I　メニュー",720,784,22,MUTED,1400)

func is_item_modal() -> bool:
	return mode in ["bag","item","bundle_put","bundle_contents","bundle_pry"]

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
	var high := is_item_modal()
	panel(320 if high else 420,112 if high else 188,800 if high else 600,586 if high else 434)
	var s := game.s
	var titles := {"menu":"冒険メニュー","bag":"持ち物　%d / %d"%[s.bag.size(),Dungeon.BAG_LIMIT],
		"foot":"足元","stairs":"階段を見つけた！","dead":"力尽きてしまった…"}
	var sub := ""
	if high:
		if mode == "bag":
			sub = "持ち物はありません。" if s.bag.is_empty() else game.item_details(s.bag[cursor])
		else:
			var item: Dictionary = s.bag[item_index]
			var contents: Array = item.get("contents",[])
			match mode:
				"item": sub = game.item_details(item)
				"bundle_put":
					var indices := game.storable_indices(item_index)
					sub = "入れられる道具はない。装備品は外してから。"
					if not indices.is_empty():
						sub = "バンドルに入れる道具を選ぶ。" if cursor >= indices.size() else game.item_details(s.bag[indices[cursor]])
				"bundle_contents":
					sub = "中は空だ。" if contents.is_empty() else "中に入っている道具。"
					if cursor < contents.size(): sub = game.item_details(contents[cursor])
				"bundle_pry": sub = "バンドルを壊し、%d個の道具を床に出します。" % contents.size()
			titles[mode] = game.item_name(item)
	else:
		match mode:
			"menu": sub = "攻撃 %d　防御 %d　%d円　%d ターン"%[game.attack_power(),game.defense(),s.gold,s.turns]
			"foot": sub = "階段がある。" if s.pos==s.stairs else (game.item_name(s.items[s.pos])+"が落ちている。" if s.items.has(s.pos) else "何もありません。")
			"stairs": sub = "地下 %d 階へ進みますか？"%(s.floor+1)
			"dead": sub = "地下 %d 階　　レベル %d　　%d ターン"%[s.floor,s.level,s.turns]
	centered(titles[mode],720,173 if high else 260,34,GOLD,760 if high else 550)
	wrapped_centered(sub,211 if high else 311,CREAM,700 if high else 520)
	buttons()
	var help := "W  S　選択　　 J　決定　　 K　戻る"
	if mode == "dead": help = "J　決定"
	if mode == "bundle_contents" and not Items.spec(s.bag[item_index].kind).get("retrieve",false):
		help = "W  S　中身を見る　　 K　戻る"
	wrapped_centered(error if error!="" else help,658 if high else 586,"ff9d9d" if error!="" else MUTED,690 if high else 520)

func _draw():
	if mode == "title":
		title()
		return
	if flash>0: rect(0,0,1440,810,Color(1,.2,.1,flash))
	hud()
	if mode!="play": modal()
