extends SceneTree
## 実際の main.tscn と Input.parse_input_event を使用する。-- visual で検証用セーブ先に画像も保存。
const Main = preload("res://main.tscn")
const Run = preload("res://dungeon.gd")
const Items = preload("res://items.gd")
const Rules = preload("res://inventory_rules.gd")
var app
var failures := 0
var checks := 0
var path := "user://inventory-expansion-%d.sav" % OS.get_process_id()

func _initialize(): run.call_deferred()

func ok(value, message: String):
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: ",message)

func key(k: Key, unicode := 0):
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.unicode = unicode
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func click(point: Vector2):
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.position = point
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		# parse_input_event expects window coordinates, not the logical project viewport.
		app.get_viewport().push_input(e,true)

func capture(label: String):
	if DisplayServer.get_name() == "headless" or not "visual" in OS.get_cmdline_user_args(): return
	await process_frame
	await RenderingServer.frame_post_draw
	var p := "user://expedition-"+label+".png"
	ok(root.get_texture().get_image().save_png(p) == OK,"screenshot: "+label)
	print("CAPTURE ",ProjectSettings.globalize_path(p))

func choose_action(id: String):
	var index := -1
	for i in app.actions().size():
		if app.actions()[i][1] == id: index = i; break
	ok(index >= 0,"command exists: "+id)
	if index < 0: return
	for i in index: key(KEY_S)
	key(KEY_J)

func open_bag():
	key(KEY_I); key(KEY_J)
	ok(app.mode == "bag","game menu -> inventory")

func open_item(index: int):
	open_bag()
	for i in index: key(KEY_S)
	key(KEY_J)
	ok(app.mode == "item","inventory -> item")

func seed_data(g):
	g.s.enemies = []
	g.s.bag = [Items.make("バンドル"),Items.make("力のまんじゅう"),Items.make("氷の結晶",5),
		Items.make("あんこの斧",3),Items.make("魔法のバンドル"),Items.make("木の刃",2),
		Items.make("きなこ",6),Items.make("鉄の盾",1), Items.make("魔法の結晶",10),Items.make("小さなまんじゅう"),
		Items.make("あんこわな"),Items.make("大きなきなこ",1),Items.make("木の盾",0),Items.make("あんこの盾",0),
		Items.make("色玉"),Items.make("まんじゅう"),Items.make("ずんだわな"),Items.make("きなこわな"),
		Items.make("ワープまんじゅう"),Items.make("炎の結晶",8),Items.make("黄金の葉っぱ"),
		Items.make("ほろらるの葉っぱ"),Items.make("呪いの葉っぱ"),Items.make("ローンの葉っぱ")]
	g.s.gear = {"剣":5,"盾":7}
	g.s.bag[3].known = false
	g.s.ammo_equipped = "きなこ"

func run():
	app = Main.instantiate()
	app.options.path = ""
	app.game.save_path = path
	root.add_child(app)
	await process_frame
	key(KEY_J)
	var g = app.game
	if g.s.get("area","") == "field":
		# フィールドから実際の洞窟まで北東へ5歩（移動アニメの終了を待つ）。
		for n in 5:
			key(KEY_E)
			await create_timer(app.WALK_TIME+.08).timeout
		if app.mode != "play": key(KEY_J)
	ok(app.mode == "play" and g.s.get("area","dungeon") == "dungeon","main scene enters actual dungeon")
	seed_data(g)
	open_bag()
	ok(app.visible_rows(app.choices().size()).size() == 24, "full bag entirely visible without a scroll")
	var view := Rect2(0,0,1440,810)
	var rects := []
	for i in 24:
		var r: Rect2 = app.button_rect(i,24)
		ok(view.encloses(r),"slot inside viewport "+str(i))
		for previous in rects: ok(not previous.intersects(r),"slots never overlap")
		rects.append(r)
	key(KEY_D)
	ok(app.cursor == 12, "move between bag columns")
	key(KEY_W); key(KEY_D)
	ok(app.cursor == 11, "top right to bottom right to bottom left")
	key(KEY_S); key(KEY_A)
	ok(app.cursor == 12, "bottom left to top left to top right")
	key(KEY_A); key(KEY_W); key(KEY_W)
	ok(app.cursor == 10, "navigates back to the same trap")
	key(KEY_U)
	ok(app.sound.last_cue == "sort","actual U input emits the ピロリ cue")
	ok(app.cursor == 17 and g.s.bag[app.cursor].kind == "あんこわな","stable selection follows same item after sort")
	ok(g.s.bag[0].kind == "木の刃" and g.s.bag[1].kind == "鉄の盾" and g.s.bag[2].kind == "きなこ","worn sword/shield/ammo precede everything")
	ok(g.s.gear["剣"] == 0 and g.s.gear["盾"] == 1 and g.selected_shot() == 2,"indices remapped")
	for i in range(1,g.s.bag.size()): ok(g.bag_rank(i) >= g.bag_rank(i-1),"sort order")
	await capture("inventory-full")
	click(app.button_rect(app.cursor,24).get_center())
	ok(app.mode == "item" and app.item_index == 17,"mouse reaches second inventory column")
	key(KEY_K)
	key(KEY_K); key(KEY_K)
	var index: int = -1
	for i in g.s.bag.size():
		if g.s.bag[i].kind == "氷の結晶": index = i
	var mystery_name: String = g.item_name(g.s.bag[index])
	ok(mystery_name.get_slice(" ×",0) != "氷の結晶" and g.item_color(g.s.bag[index]) == Rules.UNKNOWN,"unidentified crystal: yellow, alias, no disclosure")
	open_item(index); choose_action("name")
	ok(app.mode == "name" and app.name_field is LineEdit,"actual text entry")
	await process_frame
	key(KEY_J,106)
	ok(app.mode == "name" and app.name_field.text == "j","Latin shortcut J enters as a character")
	app.name_field.clear() # OSの変換確定に相当するUnicode文字列をLineEditへ渡す。
	app.name_field.insert_text_at_caret("こおりアイスIce")
	await capture("inventory-name")
	key(KEY_ENTER)
	ok(app.mode == "bag" and g.item_name(g.s.bag[index]) == "こおりアイスIce ×5","accept kana, katakana and Latin: %s / %s" % [app.mode, g.item_name(g.s.bag[index])])
	ok(g.item_color(g.s.bag[index]) == Rules.NAMED and not g.item_known(g.s.bag[index]),"player name is green, not formal ID")
	key(KEY_K); key(KEY_K)
	g.s.bag = [Items.make("まんじゅう"),Items.make("バンドル"),Items.make("氷の結晶",2),Items.make("鉄の盾",2),Items.make("木の刃",1),Items.make("ずんだわな"),Items.make("合成のバンドル")]
	g.s.gear = {"剣":4,"盾":-1}; g.s.ammo_equipped = ""
	open_item(1); choose_action("put")
	key(KEY_O); key(KEY_S); key(KEY_O); key(KEY_S); key(KEY_O); key(KEY_S); key(KEY_O)
	ok(app.bundle_marks == [0,2,3] and app.error != "","O cannot select beyond capacity")
	key(KEY_O); key(KEY_W); key(KEY_O); key(KEY_S); key(KEY_O)
	ok(app.bundle_marks == [0,2,5],"deselect and change third item")
	await capture("inventory-batch")
	var t: int = g.s.turns
	key(KEY_J)
	ok(app.mode == "play" and g.s.turns == t+1,"J commits whole batch in one turn")
	var bundle: Dictionary = g.s.bag[0]
	ok(bundle.contents.map(func(x):return x.kind) == ["まんじゅう","氷の結晶","ずんだわな"],"selected order and correct contents survive removal shifts")
	ok(g.gear_item("剣").kind == "木の刃","equipped gear index remains correct")
	ok(g.item_name(bundle.contents[1]) == "こおりアイスIce ×2","same alias on another stack in a bundle")
	ok(not g.item_known(bundle),"using a bundle does not identify it")
	var other := Run.new()
	ok(g.suspend(),"save named inventory")
	other.save_path = path
	ok(other.resume_run() and other.item_name(other.s.bag[0].contents[1]) == "こおりアイスIce ×2","run alias resumes in fresh instance")
	other.s.pos = other.s.stairs
	ok(other.descend() and other.item_name(other.s.bag[0].contents[1]) == "こおりアイスIce ×2","alias survives descent")
	other.start(119)
	ok(not other.item_name(Items.make("氷の結晶",2)).contains("こおりアイスIce"),"new adventure starts with no notes")
	g.s.bag = [Items.make("識別のバンドル"),Items.make("氷の結晶",3),Items.make("力のまんじゅう"),Items.make("鉄の盾",3),Items.make("鉄の盾",1)]
	g.s.gear = {"剣":-1,"盾":-1}
	g.s.bag[3].known = false; g.s.bag[4].known = false
	ok(g.item_name(g.s.bag[3]) == "鉄の盾" and not g.item_details(g.s.bag[3]).contains("+3"),"unidentified gear shows type only")
	ok(g.equip(3) and g.item_name(g.s.bag[3]) == "鉄の盾+3" and g.item_name(g.s.bag[4]) == "鉄の盾","gear identification remains instance-specific")
	ok(g.put_bundle_many(0,[1,4]) and g.item_name(g.s.bag[0].contents[0]) == "氷の結晶 ×3","ID bundle reveals crystal overriding nickname")
	ok(g.item_name(Items.make("氷の結晶",9)) == "氷の結晶 ×9","identified crystal kind recognized thereafter")
	ok(g.eat(1) and g.item_known(Items.make("力のまんじゅう")),"eating a special manju identifies its kind")
	var rng := RandomNumberGenerator.new(); rng.seed = 443
	var counts := [0,0,0,0]
	var valid_gear := true
	for i in 24000:
		var item := Items.floor_instance(rng,"木の刃",1)
		valid_gear = valid_gear and not g.item_known(item) and item.plus >= 0 and item.plus <= 3
		counts[item.plus] += 1
	ok(valid_gear,"floor equipment enhancement hidden")
	for i in 4: ok(absf(counts[i]/24000.0 - [0.65,0.20,0.10,0.05][i]) < 0.012,"floor enhancement sampling "+str(i))
	var seen := {}
	for kind in Items.CATALOG:
		var item := Items.make(kind)
		if Items.slot_of(item) != "" or kind in Rules.STAPLES: continue
		var label_text := other.item_name(item).get_slice(" ×",0).get_slice(" [",0)
		ok(not seen.has(label_text),"unique mystery label "+label_text)
		seen[label_text] = true
	for kind in ["小さなまんじゅう","まんじゅう","大きなまんじゅう"]:
		ok(other.item_name(Items.make(kind)) == kind,"staples start known")
	ok(other.item_name({"kind":"円","amount":45}) == "45円","money starts known")
	# 床にある間と満杯で拾えなかった場合は不明。拾えた通常弾・わなだけは中身を判別できる。
	other.s.bag.clear()
	for i in Run.BAG_LIMIT: other.s.bag.append(Items.make("小さなまんじゅう"))
	other.s.items[other.s.pos] = Items.make("ずんだわな")
	ok(not other.take() and not other.item_known(other.s.items[other.s.pos]),"full bag does not disclose ground trap")
	other.s.bag.clear()
	ok(other.take() and other.item_name(other.s.bag[-1]) == "ずんだわな" and other.note.begins_with("ずんだわな"),"successful trap pickup reveals real name")
	other.s.items[other.s.pos] = Items.make("きなこ",6)
	ok(not other.item_known(other.s.items[other.s.pos]) and other.take() and other.item_name(other.s.bag[-1]) == "きなこ ×6","ordinary ammunition reveals only when picked up")
	other.s.items[other.s.pos] = Items.make("氷の結晶",5)
	ok(other.take() and not other.item_known(other.s.bag[-1]),"picking up a crystal does not identify it")
	other.s.items[other.s.pos] = Items.make("バンドル")
	ok(other.take() and not other.item_known(other.s.bag[-1]),"picking up a bundle does not identify it")
	other.s.items[other.s.pos] = Items.make("力のまんじゅう")
	ok(other.take() and not other.item_known(other.s.bag[-1]),"picking up special food does not identify it")
	# コマンドを指しただけではなく、本物の持ち物メニューから成功した行動の音を確認する。
	g.s.enemies.clear(); g.s.traps.clear(); g.s.items.clear()
	g.s.gear = {"剣":-1,"盾":-1}; g.s.ammo_equipped = ""
	g.s.bag = [Items.make("木の刃",1),Items.make("小さなまんじゅう"),Items.make("魔法の結晶",3),Items.make("ずんだわな"),Items.make("まんじゅう")]
	open_item(0); choose_action("equip")
	ok(app.sound.last_cue == "equip" and g.is_equipped(0),"successful equip sounds")
	open_item(1); choose_action("eat")
	ok(app.sound.last_cue == "eat" and g.s.bag.size() == 4,"successful eating sounds")
	open_item(1); choose_action("shoot")
	ok(app.sound.last_cue == "throw" and g.s.bag[1].count == 2 and not g.item_known(g.s.bag[1]),"crystal shooting sounds, no automatic ID")
	open_item(2); choose_action("drop")
	ok(app.sound.last_cue == "trap" and g.s.traps.has(g.s.pos),"successful trap setting sounds")
	# 成功音の検証では、ランダムな出発部屋ではなく着地点のある方へ向く。
	for p in g.s.walk:
		if g.can_land_item(p) and g.can_land_item(p + Vector2i.RIGHT):
			g.s.pos = p
			g.s.face = Vector2i.RIGHT
			break
	open_item(2); choose_action("throw")
	ok(app.sound.last_cue == "throw" and g.s.bag.size() == 2,"successful item throw sounds: "+g.note)
	print("INVENTORY EXPANSION ",checks," checks; failures=",failures,"; gear distribution=",counts)
	DirAccess.remove_absolute(path)
	await create_timer(.45).timeout
	app.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless": await create_timer(.18).timeout
	quit(1 if failures else 0)
