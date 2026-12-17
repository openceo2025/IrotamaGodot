extends Node2D

const Dungeon = preload("res://dungeon.gd")
const Art = preload("res://art.gd")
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
				var item: Dictionary = game.s.bag[i]
				labels.append(game.item_name(item) + ("　装備中" if game.s.gear[item.kind]==i else ""))
			return labels if labels.size() else ["戻る"]
	return []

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
				var before := snapshot()
				game.equip(cursor)
				animate(before, WALK_TIME)
				after_turn()
		"foot":
			if game.s.pos == game.s.stairs: show_mode("stairs")
			elif game.s.items.has(game.s.pos):
				game.take()
				show_mode("play")
			else: show_mode("menu",1)
		"stairs":
			if cursor == 0:
				game.descend()
				chime(990)
			show_mode("play")
		"dead": show_mode("title")

func back():
	chime(390)
	match mode:
		"menu","stairs": show_mode("play")
		"bag": show_mode("menu")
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
	else: held = 0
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
	if key in [KEY_I, KEY_J]:
		finish_walk()
		held = 0
		queued = 0
	if key == KEY_I:
		show_mode("menu")
		chime(520)
	elif key == KEY_J:
		var before_hp: int = game.s.hp
		var before := snapshot()
		chime(260 if game.attack() else 390)
		animate(before, WALK_TIME)
		if game.s.hp < before_hp: flash = .18
		swing = 1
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
	if mode == "bag": return Rect2(485,261+(i-first_row(n))*60,470,52)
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
	for p in s.items: rect(1207+p.x*5,114+p.y*5,5,5,"72dce6")
	for e in s.enemies: rect(1207+e.pos.x*5,114+e.pos.y*5,5,5,"bade72")
	rect(1206+s.stairs.x*5,113+s.stairs.y*5,7,7,GOLD)
	rect(1205+s.pos.x*5,112+s.pos.y*5,9,9,"ffffff")
	rect(1199,264,212,36,"21172bee")
	label("所持金  %d 円"%s.gold,1213,291,21,GOLD)
	rect(0,691,1440,119,"25192ff5")
	rect(0,691,1440,2,"c18762")
	label(game.note if game.note!="" else "まんじゅうの洞窟　・　地下 %d 階"%s.floor,35,737,24,CREAM,1090)
	label("攻撃  %d　 防御  %d"%[game.attack_power(),game.defense()],1150,737,23,GOLD)
	centered("QWE / A D / ZSC　移動　　　 K ＋ 移動　ダッシュ　　　 U ＋ 移動　向き変更　　　 J　攻撃　　　 I　メニュー",720,784,23,MUTED,1400)

func modal():
	rect(0,0,1440,810,"180e2488")
	var high := mode=="bag"
	panel(420,112 if high else 188,600,586 if high else 434)
	var s := game.s
	var titles := {"menu":"冒険メニュー","bag":"持ち物　%d / 20"%s.bag.size(),"foot":"足元","stairs":"階段を見つけた！","dead":"力尽きてしまった…"}
	centered(titles[mode],720,173 if high else 260,34,GOLD)
	var sub := ""
	match mode:
		"menu": sub = "攻撃 %d　防御 %d　%d円　%d ターン"%[game.attack_power(),game.defense(),s.gold,s.turns]
		"foot": sub = "階段がある。" if s.pos==s.stairs else (game.item_name(s.items[s.pos])+"が落ちている。" if s.items.has(s.pos) else "何もありません。")
		"stairs": sub = "地下 %d 階へ進みますか？"%(s.floor+1)
		"dead": sub = "地下 %d 階　　レベル %d　　%d ターン"%[s.floor,s.level,s.turns]
		"bag":
			if s.bag.is_empty(): sub = "持ち物はありません。"
			else:
				var item: Dictionary = s.bag[cursor]
				sub = "%s　%s ＋%d　　J で装備・解除"%[game.item_name(item),"攻撃力" if item.kind=="剣" else "防御力",game.BONUS[item.kind]+item.plus]
	centered(sub,720,224 if high else 311,23,CREAM)
	buttons()
	centered(error if error!="" else ("J　決定" if mode=="dead" else "W  S　選択　　 J　決定　　 K　戻る"),720,661 if high else 589,21,MUTED,570)

func _draw():
	if mode == "title":
		title()
		return
	if flash>0: rect(0,0,1440,810,Color(1,.2,.1,flash))
	hud()
	if mode!="play": modal()
