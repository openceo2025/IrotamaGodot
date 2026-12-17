extends RefCounted

const Monsters = preload("res://monsters.gd")
const Items = preload("res://items.gd")
const SIZE := Vector2i(39, 27)
const DIRS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP,
	Vector2i(1,1), Vector2i(-1,1), Vector2i(-1,-1), Vector2i(1,-1)]
const CARDINALS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const SLOTS := ["剣", "盾"]
const VERSION := 3
const BAG_LIMIT := 20
const BASE_HP := 15
const HP_PER_LEVEL := 3
const BASE_STRENGTH := 8
const SIGHT := 12
const ELEMENTS := ["zunda", "kinako", "anko"]
const ELEMENT_NAMES := {"zunda":"ずんだ", "kinako":"きなこ", "anko":"あんこ"}
const TREASURE_SHIELD_THRESHOLD := 100
const TREASURE_SHIELD_TURNS := 15
## 指定のない防御上昇値。調整はこの定数だけで済む。
const TREASURE_SHIELD_ANKO_DEFENSE := 8
const RIOT_BLOCKS_POWDER := true
const XP_TABLE := [0, 10, 30, 60, 100, 150, 230, 330, 470, 670, 950, 1350, 1900, 2600, 3500,
	4600, 6000, 7700, 9800, 12500, 16000, 20500, 26000, 33000, 42000, 53000, 66000, 82000, 100000, 120000]
var s: Dictionary = {}
var note := ""
var save_path := "user://adventure.sav"
var rng := RandomNumberGenerator.new()
## ダメージの乱数幅（テストでは false にして固定値にする）
var spread := true
## 画面演出用：このターンに起きた飛び道具など
var effects := []

func _init():
	rng.randomize()

static func max_hp_for(level: int) -> int:
	return BASE_HP + HP_PER_LEVEL * (level - 1)

static func xp_for(level: int) -> int:
	if level - 1 < XP_TABLE.size(): return XP_TABLE[level - 1]
	return int(XP_TABLE[-1] * pow(1.2, level - XP_TABLE.size()))

static func spec(enemy: Dictionary) -> Dictionary:
	return Monsters.MONSTERS.get(enemy.kind, Monsters.PENDING.get(enemy.kind, {}))

static func item_name(item: Dictionary) -> String:
	return Items.name_of(item)

static func item_details(item: Dictionary) -> String:
	if not item.get("known",true): return "未識別。装備するか、識別のバンドルに入れるとわかる。"
	var data := Items.spec(item.kind)
	var prefix := ""
	if Items.slot_of(item) != "":
		prefix = "%s %+d　印 %d　" % ["攻撃" if data.type=="weapon" else "防御", data.power + item.get("plus",0), data.marks]
	return prefix + data.get("description","")

func start(seed_value: int = randi()):
	s = {"version": VERSION, "floor": 1, "level": 1, "xp": 0, "hp": BASE_HP, "max_hp": BASE_HP,
		"food": 1000, "max_food": 1000, "hunger_fraction": 0, "atk": 4, "def": 1, "turns": 0, "regen": 0, "gold": 0,
		"strength": BASE_STRENGTH, "max_strength": BASE_STRENGTH, "fast_phase": 0, "shot_kind": "",
		"conditions": {}, "timed": {}, "floor_status": {}, "sword_kills": {},
		"bag": [], "gear": {"剣": -1, "盾": -1}, "face": Vector2i.DOWN, "seed": seed_value, "next_id": 1}
	effects.clear()
	generate()
	note = "まんじゅうの洞窟へようこそ。奥にある階段を探そう！"

func spawn(kind: String, pos: Vector2i) -> Dictionary:
	var m: Dictionary = Monsters.MONSTERS[kind]
	var e := {"id": s.next_id, "kind": kind, "pos": pos, "hp": m.hp, "max_hp": m.hp,
		"atk": m.atk, "def": m.def, "conditions": {}}
	s.next_id += 1
	s.enemies.append(e)
	return e

func generate():
	var gen := RandomNumberGenerator.new()
	gen.seed = s.seed
	s.seed = gen.randi()
	s.walk = {}
	s.rooms = {}
	s.water = {}
	s.items = {}
	s.enemies = []
	var centers := []
	for row in 3:
		for col in 3:
			var c := Vector2i(6 + col*13 + gen.randi_range(-1,1), 4 + row*9 + gen.randi_range(-1,1))
			var rx := gen.randi_range(3, 4)
			var ry := gen.randi_range(2, 3)
			for y in range(maxi(1,c.y-ry), mini(SIZE.y-1, c.y+ry+1)):
				for x in range(c.x-rx, c.x+rx+1):
					s.walk[Vector2i(x,y)] = true
					s.rooms[Vector2i(x,y)] = row*3+col
			var left := col > 0
			var up := row > 0
			if left and up:
				match gen.randi_range(0, 3):
					0: left = false
					1: up = false
			if left: tunnel(centers[-1], c, true)
			if up: tunnel(centers[-3], c, false)
			centers.append(c)
	s.pos = centers[0]
	s.stairs = centers[-1]
	if s.floor >= 18: add_channels(gen)
	var free := []
	for cell in s.walk:
		if cell != s.stairs and distance(s.pos,cell) > 5:
			free.append(cell)
	var take_free := func(): return free.pop_at(gen.randi_range(0, free.size()-1))
	# 1階の出発部屋で装備・食料の基本を試せる。以前の拾い方の導線を維持。
	if s.floor == 1:
		s.items[s.pos + Vector2i(2,0)] = Items.make("木の刃")
		var starter_shield: Vector2i = s.pos + Vector2i(-1,-2)
		if not s.walk.has(starter_shield): starter_shield = s.pos + Vector2i(-1,0)
		s.items[starter_shield] = Items.make("木の盾")
		s.items[s.pos + Vector2i(0,2)] = Items.make("小さなまんじゅう")
	var categories := ["weapon", "shield", "food", "food", "shot", "bundle", "", ""]
	for category in categories:
		var item := Items.random_floor_item(gen, s.floor, category)
		if not item.is_empty(): s.items[take_free.call()] = item
	for i in gen.randi_range(1, 3):
		s.items[take_free.call()] = {"kind": "円", "amount": gen.randi_range(20, 60) + s.floor * 15}
	var roster := Monsters.roster(s.floor)
	for i in mini(5 + s.floor - 1, 12):
		var kind: String = roster[gen.randi_range(0, roster.size()-1)]
		var m: Dictionary = Monsters.MONSTERS[kind]
		var p: Vector2i
		if s.floor == 1 and i == 0:
			p = s.pos + Vector2i(3,-1)
		else:
			var preferred := []
			if m.get("flank", false):
				preferred = free.filter(func(c): return not s.rooms.has(c))
			elif m.get("swim", false):
				preferred = s.water.keys().filter(func(c): return distance(c,s.pos) > 5 and enemy_at(c).is_empty())
			p = take_free.call() if preferred.is_empty() else preferred[gen.randi_range(0, preferred.size()-1)]
			free.erase(p)
		spawn(kind, p)

func add_channels(gen: RandomNumberGenerator):
	# 水路は床を置換せず、部屋の岸に沿って壁の中に作る。通行可能な陸路は変わらない。
	var banks := []
	for p in s.rooms:
		for normal in CARDINALS:
			var q: Vector2i = p + normal
			if not s.walk.has(q) and q.x > 0 and q.y > 0 and q.x < SIZE.x-1 and q.y < SIZE.y-1:
				banks.append([q, Vector2i(-normal.y, normal.x)])
	if banks.is_empty(): return
	for i in 5:
		var edge: Array = banks[gen.randi_range(0, banks.size()-1)]
		var p: Vector2i = edge[0]
		var d: Vector2i = edge[1]
		for k in range(-2,3):
			var cell := p + d*k
			if cell.x > 0 and cell.y > 0 and cell.x < SIZE.x-1 and cell.y < SIZE.y-1 and not s.walk.has(cell):
				s.water[cell] = true

func tunnel(a: Vector2i, b: Vector2i, horizontal: bool):
	while a != b:
		if (horizontal and a.x != b.x) or a.y == b.y:
			a.x += signi(b.x-a.x)
		else:
			a.y += signi(b.y-a.y)
		s.walk[a] = true

func distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x-b.x),absi(a.y-b.y))

func in_bounds(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < SIZE.x and p.y < SIZE.y

func terrain_open(p: Vector2i, swim: bool) -> bool:
	return s.walk.has(p) or (swim and s.water.has(p))

func passable(p: Vector2i, d: Vector2i, swim := false) -> bool:
	if not terrain_open(p+d,swim): return false
	return not (d.x and d.y) or (terrain_open(p+Vector2i(d.x,0),swim) and terrain_open(p+Vector2i(0,d.y),swim))

func enemy_at(p: Vector2i) -> Dictionary:
	for enemy in s.enemies:
		if enemy.pos == p: return enemy
	return {}

func gear_item(slot: String) -> Dictionary:
	var index: int = s.gear.get(slot, -1)
	return s.bag[index] if index >= 0 and index < s.bag.size() else {}

func gear_spec(slot: String) -> Dictionary:
	return Items.spec(gear_item(slot).get("kind",""))

func gear_bonus(slot: String) -> int:
	var item := gear_item(slot)
	return Items.spec(item.kind).power + item.get("plus", 0) if not item.is_empty() else 0

func is_equipped(index: int) -> bool:
	return index in s.gear.values()

func attack_power() -> int:
	var base := maxi(1, s.atk + s.strength - BASE_STRENGTH + gear_bonus("剣"))
	return base * 2 if gear_spec("剣").get("mastery",false) and timed("sword_anko") else base

func treasure_element(item: Dictionary) -> String:
	return item.get("element","") if item.get("element_until",0) > s.turns else ""

func defense() -> int:
	var boost := TREASURE_SHIELD_ANKO_DEFENSE if treasure_element(gear_item("盾")) == "anko" else 0
	return maxi(0, s.def + gear_bonus("盾") + boost)

## 防御力1ごとに約6%軽減する掛け算式。
func hit_damage(atk: int, def: int) -> int:
	var value := atk * pow(15.0/16.0, def)
	if spread: value *= rng.randf_range(.875, 1.125)
	return maxi(1, roundi(value))

func say(text: String):
	note = text if note == "" else note + "　" + text
	while note.length() > 60 and note.contains("　"):
		note = note.substr(note.find("　") + 1)

func timed(key: String) -> bool:
	return s.timed.get(key,0) > s.turns

func effect_left(key: String) -> int:
	return maxi(0, s.timed.get(key,0) - s.turns)

func set_effect(key: String, rounds: int):
	s.timed[key] = maxi(s.timed.get(key,0), s.turns + rounds)

func can_act() -> bool:
	if s.hp <= 0: return false
	if timed("sleep"):
		note = "眠っていて動けない…"
		end_turn(true)
		return false
	return true

func add_bag(item: Dictionary) -> bool:
	if Items.type_of(item) == "shot":
		for stack in s.bag:
			if stack.kind == item.kind:
				stack.count += item.count
				return true
	if s.bag.size() >= BAG_LIMIT: return false
	s.bag.append(item)
	return true

func remove_bag(index: int) -> Dictionary:
	var item: Dictionary = s.bag.pop_at(index)
	for slot in SLOTS:
		if s.gear[slot] == index: s.gear[slot] = -1
		elif s.gear[slot] > index: s.gear[slot] -= 1
	return item

func take() -> bool:
	if not s.items.has(s.pos):
		note = "足元には何もない。"
		return false
	var item: Dictionary = s.items[s.pos]
	var label := item_name(item)
	if item.kind == "円":
		s.gold += item.amount
	elif not add_bag(item):
		note = "持ち物がいっぱいだ。"
		return false
	s.items.erase(s.pos)
	note = label + "を拾った。"
	return true

func equip(index: int) -> bool:
	if not can_act(): return false
	var item: Dictionary = s.bag[index]
	var slot := Items.slot_of(item)
	if slot == "": return false
	var remove: bool = s.gear[slot] == index
	if not remove and slot == "盾" and gear_spec("剣").get("two_handed",false):
		note = "あんこの斧を外すまで盾は装備できない。"
		return false
	note = ""
	if not remove and slot == "剣" and Items.spec(item.kind).get("two_handed",false) and s.gear["盾"] >= 0:
		s.gear["盾"] = -1
		say("盾を外した。")
	item.erase("known")
	s.gear[slot] = -1 if remove else index
	say(item_name(item) + ("を外した。" if remove else "を装備した！"))
	end_turn()
	return true

func move(d: Vector2i, dash: bool) -> bool:
	if not can_act(): return false
	s.face = d
	if not passable(s.pos,d) or not enemy_at(s.pos+d).is_empty(): return false
	s.pos += d
	note = ""
	if s.items.has(s.pos):
		if dash: note = "足元に%sがある。I → 足元 で拾える。" % item_name(s.items[s.pos])
		else: take()
	end_turn()
	return true

func eat(index: int) -> bool:
	if not can_act(): return false
	var item: Dictionary = s.bag[index]
	var data := Items.spec(item.kind)
	if data.get("type") != "food": return false
	if data.get("status","") == "warp" and warp_targets().is_empty():
		note = "別の部屋にワープできる場所がない。"
		return false
	remove_bag(index)
	note = "%sを食べた。" % item.kind
	s.food = mini(s.max_food, s.food + data.food*10)
	s.conditions.erase("空腹")
	s.hp = mini(s.max_hp, s.hp + data.get("heal",0))
	s.max_strength += data.get("strength",0)
	s.strength = mini(s.max_strength, s.strength + data.get("strength",0))
	if data.has("strength"): say("ちからが1上がった！")
	var status: String = data.get("status","")
	match status:
		"zunda_food", "kinako_food", "anko_food":
			s.floor_status[status] = true
			if status == "zunda_food": s.timed.erase("sleep")
		"sleep":
			if not s.floor_status.has("zunda_food"):
				set_effect("sleep", data.turns + 1)
				say("眠くなった…")
			else: say("ずんだもちの効果で眠らない。")
		"protection": set_effect(status, data.turns)
		"warp":
			var targets := warp_targets()
			s.pos = targets[rng.randi_range(0, targets.size() - 1)]
			say("別の部屋へワープした！")
	if status == "speed":
		# 食べる行動が終わってから、丸々10ターン分を付与する。
		end_turn(true)
		if s.hp > 0: set_effect("speed", data.turns)
	else: end_turn(status == "sleep" and timed("sleep"))
	return true

func warp_targets() -> Array:
	var origin: int = s.rooms.get(s.pos,-1)
	var targets := []
	for p in s.rooms:
		if s.rooms[p] != origin and p != s.stairs and p != s.pos and enemy_at(p).is_empty():
			targets.append(p)
	return targets

func drop_bag(index: int) -> bool:
	if not can_act(): return false
	if is_equipped(index):
		note = "置く前に装備を外そう。"
		return false
	if s.items.has(s.pos) or s.pos == s.stairs:
		note = "足元に道具を置けない。"
		return false
	var item := remove_bag(index)
	s.items[s.pos] = item
	note = "%sを置いた。" % item_name(item)
	end_turn()
	return true

func can_store(bundle: Dictionary) -> bool:
	return Items.type_of(bundle) == "bundle" and bundle.used < Items.spec(bundle.kind).capacity

func storable_indices(bundle_index: int) -> Array:
	var result := []
	if not can_store(s.bag[bundle_index]): return result
	for index in s.bag.size():
		if not is_equipped(index) and Items.type_of(s.bag[index]) != "bundle":
			result.append(index)
	return result

func put_bundle(bundle_index: int, item_index: int) -> bool:
	if not can_act(): return false
	if not item_index in storable_indices(bundle_index):
		note = "いっぱいか、入れられない道具だ。装備品は外してから。"
		return false
	var bundle: Dictionary = s.bag[bundle_index]
	var data := Items.spec(bundle.kind)
	var item := remove_bag(item_index)
	var original := item_name(item)
	bundle.used += 1
	var combined := false
	if data.get("magic",false):
		item = Items.magic_result(rng, item)
	elif data.get("identify",false):
		item.erase("known")
	elif data.get("merge",false) and Items.slot_of(item) != "":
		for base in bundle.contents:
			if Items.slot_of(base) == Items.slot_of(item):
				base.plus += item.plus
				note = "強化値を合成して%sになった！" % item_name(base)
				combined = true
				break
	if not combined:
		bundle.contents.append(item)
		note = "%sを入れた。" % original
		if data.get("magic",false) or data.get("identify",false):
			say("%sになった。" % item_name(item))
	end_turn()
	return true

func get_bundle(bundle_index: int, item_index: int) -> bool:
	if not can_act(): return false
	var bundle: Dictionary = s.bag[bundle_index]
	if not Items.spec(bundle.kind).get("retrieve",false) or item_index < 0 or item_index >= bundle.contents.size():
		note = "こじ開けるまで取り出せない。"
		return false
	var item: Dictionary = bundle.contents[item_index]
	var label := item_name(item)
	if not add_bag(item):
		note = "持ち物がいっぱいだ。"
		return false
	bundle.contents.remove_at(item_index)
	bundle.used -= 1
	note = "%sを取り出した。" % label
	end_turn()
	return true

func free_drop_cells(at: Vector2i) -> Array:
	var cells := []
	for p in s.walk:
		if p != s.stairs and not s.items.has(p) and enemy_at(p).is_empty():
			cells.append(p)
	cells.sort_custom(func(a: Vector2i,b: Vector2i): return distance(at,a) < distance(at,b))
	return cells

func pry_bundle(bundle_index: int) -> bool:
	if not can_act(): return false
	var bundle: Dictionary = s.bag[bundle_index]
	var data := Items.spec(bundle.kind)
	if data.type != "bundle" or data.get("retrieve",false): return false
	var spots := free_drop_cells(s.pos)
	if bundle.contents.size() > spots.size():
		note = "道具を置くための床が足りない。"
		return false
	remove_bag(bundle_index)
	for index in bundle.contents.size():
		s.items[spots[index]] = bundle.contents[index]
	note = "%sをこじ開けた。中身が地面に落ちた！" % bundle.kind
	end_turn()
	return true


func attack() -> bool:
	if not can_act(): return false
	note = ""
	var weapon := gear_spec("剣")
	var can_powder: bool = s.hp == s.max_hp and (s.floor_status.has("kinako_food") or
		(weapon.get("mastery",false) and s.sword_kills.get("kinako",0) >= 3))
	var hit := false
	var cell: Vector2i = s.pos
	for i in weapon.get("reach",1):
		if not passable(cell,s.face,true): break
		cell += s.face
		var enemy := enemy_at(cell)
		if enemy.is_empty(): continue
		var damage := hit_damage(attack_power(), enemy.def)
		var family := Monsters.family_of(enemy.kind)
		if family in weapon.get("slays",[]): damage *= 2
		if family in weapon.get("instakill",[]): damage = maxi(damage, enemy.hp)
		if weapon.has("double") and rng.randf() < weapon.double:
			damage += floori(damage * .5)
			say("ダブルソードの追撃！")
		hit_enemy(enemy,damage)
		hit = true
		if s.hp <= 0: break
	if can_powder and s.hp > 0:
		hit = fire(Items.spec("きなこ"),"きなこ") or hit
	if note == "": note = "空振りした。"
	end_turn()
	return hit

func selected_shot() -> int:
	var fallback := -1
	for i in s.bag.size():
		if Items.type_of(s.bag[i]) != "shot": continue
		if s.bag[i].kind == s.shot_kind: return i
		if fallback == -1: fallback = i
	return fallback

func shoot(index := -1) -> bool:
	if not can_act(): return false
	if index < 0: index = selected_shot()
	if index < 0 or index >= s.bag.size() or Items.type_of(s.bag[index]) != "shot":
		note = "撃てる道具を持っていない。I → 持ち物 で確認できる。"
		return false
	var item: Dictionary = s.bag[index]
	s.shot_kind = item.kind
	item.count -= 1
	if item.count <= 0: remove_bag(index)
	note = "%sを飛ばした！" % item.kind
	fire(Items.spec(item.kind),item.kind)
	end_turn()
	return true

func fire(data: Dictionary, kind: String) -> bool:
	var cell: Vector2i = s.pos
	var hit := false
	var pierce: bool = data.get("pierce",false)
	var reach: int = data.range if data.range > 0 else maxi(SIZE.x,SIZE.y)
	for i in reach:
		if not in_bounds(cell + s.face): break
		if not pierce and not passable(cell,s.face,true): break
		cell += s.face
		var enemy := enemy_at(cell)
		if enemy.is_empty(): continue
		hit = true
		if spec(enemy).get("reflect_shots",false):
			say("%sが飛び道具をはじいた！" % enemy.kind)
			# 貫通弾もこの相手の前で軌道を外れる。
			break
		hit_enemy(enemy,data.damage)
		if not pierce or s.hp <= 0: break
	effects.append({"kind":kind, "from":s.pos, "to":cell})
	return hit

func hit_enemy(enemy: Dictionary, damage: int):
	var m := spec(enemy)
	enemy.hp -= damage
	say("%sに %d ダメージ！" % [enemy.kind, damage])
	if m.has("rust"): rust_gear(m.rust)
	if m.has("thorns"):
		var backlash := floori(float(damage) * m.thorns[0] / m.thorns[1])
		receive_damage(backlash,enemy,"recoil")
	if enemy.hp <= 0: defeat(enemy)

func rust_gear(rust: Dictionary):
	if s.floor_status.has("zunda_food") or rng.randf() >= rust.chance: return
	var slots := []
	for slot in rust.slots:
		if not gear_item(slot).is_empty(): slots.append(slot)
	if slots.is_empty(): return
	var slot: String = slots[rng.randi_range(0,slots.size()-1)]
	if gear_spec(slot).get("rustproof",false):
		say("木の盾はさびなかった！")
		return
	gear_item(slot).plus -= rust.amount
	say("%sの強化値が %d 下がった！" % [slot,rust.amount])

func defeat(enemy: Dictionary, by_player := true):
	var m := spec(enemy)
	if not s.enemies.has(enemy): return
	s.enemies.erase(enemy)
	if enemy.get("loot", 0) > 0:
		var stolen := {"kind":"円", "amount":enemy.loot}
		if drop_near(enemy.pos,stolen): say("盗まれた%d円が落ちた。" % enemy.loot)
		else: s.gold += enemy.loot
	if m.has("loot") and rng.randf() < m.loot.chance:
		var ammo := Items.make(m.loot.kind,m.loot.count)
		if drop_near(enemy.pos,ammo): say("%sが落ちた。" % item_name(ammo))
	if not by_player: return
	s.xp += m.xp
	say("%sを倒した！ 経験値＋%d" % [enemy.kind, m.xp])
	while s.xp >= xp_for(s.level + 1):
		s.level += 1
		s.atk += 1
		s.max_hp = max_hp_for(s.level)
		if s.hp > 0: s.hp = mini(s.hp + HP_PER_LEVEL, s.max_hp)
		say("レベル %d に上がった！" % s.level)
	var element := Monsters.family_of(enemy.kind)
	if s.hp <= 0 or not element in ELEMENTS or not gear_spec("剣").get("mastery",false): return
	var kills: int = s.sword_kills.get(element,0) + 1
	s.sword_kills[element] = kills
	if kills == 3:
		match element:
			"zunda":
				s.hp = s.max_hp
				say("宝刀のずんだの力でHPが全回復！")
			"kinako": say("宝刀にきなこの力が宿った！")
			"anko":
				set_effect("sword_anko",31)
				say("宝刀の攻撃力が30ターンの間2倍！")

func drop_near(at: Vector2i, item: Dictionary) -> bool:
	if s.walk.has(at) and not s.items.has(at) and at != s.stairs and enemy_at(at).is_empty():
		s.items[at] = item
		return true
	var cells := free_drop_cells(at)
	if cells.is_empty(): return false
	s.items[cells[0]] = item
	return true

func revive() -> bool:
	for i in s.bag.size():
		var item: Dictionary = s.bag[i]
		if item.kind == "色玉":
			remove_bag(i)
			restore_revival()
			return true
	for bundle in s.bag:
		if Items.type_of(bundle) != "bundle": continue
		for i in bundle.contents.size():
			if bundle.contents[i].kind != "色玉": continue
			bundle.contents.remove_at(i)
			bundle.used -= 1
			restore_revival()
			return true
	return false

func restore_revival():
	s.hp = s.max_hp
	s.food = s.max_food
	s.strength = s.max_strength
	s.hunger_fraction = 0
	s.conditions.erase("空腹")
	s.timed.erase("sleep")
	s.erase("killer")
	say("色玉が消え、体力・満腹度・ちからが全快して復活！")

## ダメージを受ける共通経路。盾の能力は普通の攻撃に適用し、空腹とは分ける。
func receive_damage(raw: int, enemy: Dictionary, kind: String) -> int:
	if raw <= 0 or s.hp <= 0: return 0
	if kind != "hunger" and timed("protection"):
		say("保護の力でダメージを防いだ！")
		return 0
	var uses_shield: bool = kind in ["melee","ranged"]
	var shield := gear_item("盾")
	var data := Items.spec(shield.get("kind",""))
	var family := "" if enemy.is_empty() else Monsters.family_of(enemy.kind)
	var element := treasure_element(shield)
	var damage := raw
	# 粉は盾の防御力を無視する。ただし専用の飛び道具防御は例外。
	if (kind=="ranged" or (kind=="powder" and RIOT_BLOCKS_POWDER)) and data.get("ranged_guard",false):
		say("ライオットシールドが飛び道具を防いだ！")
		return 0
	if uses_shield:
		if data.get("orb_guard",false) and family in ELEMENTS and rng.randf() < .25:
			say("色玉の盾がダメージを無効にした！")
			return 0
		if family in data.get("resist",[]): damage = maxi(1,floori(float(damage)*data.factor[0]/data.factor[1]))
		if data.has("half_chance") and rng.randf() < data.half_chance:
			damage = maxi(1,floori(damage*.5))
			say("バトルシールドで半減！")
	if kind != "hunger" and s.floor_status.has("anko_food"): damage = maxi(1,floori(damage*2.0/3.0))
	var hp_before: int = s.hp
	s.hp = maxi(0,s.hp - damage)
	if s.hp == 0 and hp_before >= 2 and uses_shield:
		if element == "zunda" or (data.has("grit") and rng.randf() < data.grit):
			s.hp = 1
			say("踏ん張って耐えた！")
	var lost: int = hp_before - s.hp
	match kind:
		"hunger": say("空腹で体力が減っている！")
		"powder": say("%sの粉が盾を貫通！ %d ダメージ" % [enemy.kind,lost])
		"recoil": say("%d ダメージを跳ね返された！" % lost)
		_: say("%sの攻撃！ %d ダメージ" % [enemy.get("kind","敵"),lost])
	if s.hp == 0:
		s.killer = enemy.get("kind","空腹" if kind=="hunger" else "")
		revive()
	if s.hp > 0 and data.get("charge",false) and family in ELEMENTS and kind != "hunger" and lost > 0:
		var charge: int = shield.get("charge",0) + lost
		shield.charge = charge % TREASURE_SHIELD_THRESHOLD
		if charge >= TREASURE_SHIELD_THRESHOLD:
			shield.element = family
			shield.element_until = s.turns + TREASURE_SHIELD_TURNS + 1
			say("宝盾に%sの力が15ターン宿った！" % ELEMENT_NAMES[family])
	if uses_shield and (data.get("thorns",false) or element=="kinako") and not enemy.is_empty():
		var back := floori(lost*.5)
		if back > 0 and s.enemies.has(enemy):
			enemy.hp -= back
			say("%d ダメージを跳ね返した！" % back)
			if enemy.hp <= 0: defeat(enemy)
	return lost

func descend() -> bool:
	if not can_act(): return false
	s.floor += 1
	s.floor_status.clear()
	s.sword_kills.clear()
	effects.clear()
	generate()
	note = "まんじゅうの洞窟　地下 %d 階に下りた。" % s.floor
	return true

func end_turn(force_world := false):
	if s.hp <= 0:
		finalize_death()
		return
	if not force_world and timed("speed") and s.fast_phase == 0:
		s.fast_phase = 1
		return
	s.fast_phase = 0
	s.hunger_fraction += gear_spec("剣").get("hunger",3)
	s.food = maxi(s.food - floori(s.hunger_fraction / 3.0),0)
	s.hunger_fraction %= 3
	if s.food == 0:
		s.conditions["空腹"] = true
		receive_damage(1,{},"hunger")
	elif s.hp < s.max_hp and s.hp > 0:
		# 自然回復：最大HP15なら約10ターンに1回復。
		s.regen += s.max_hp
		while s.regen >= 150:
			s.regen -= 150
			s.hp = mini(s.hp + 1,s.max_hp)
	else: s.regen = 0
	if s.hp > 0:
		var dist := distances(s.pos)
		var swim_dist := {}
		var prey := {}
		for e in s.enemies:
			var m := spec(e)
			if m.get("swim",false) and swim_dist.is_empty(): swim_dist = distances(s.pos,true)
			if m.get("prey",false): prey[e.id] = [e, distances(e.pos,true), distances(e.pos)]
		for e in s.enemies.duplicate():
			if s.hp <= 0: break
			if s.enemies.has(e): act(e,dist,swim_dist,prey)
	s.turns += 1
	for key in s.timed.keys():
		if not timed(key): s.timed.erase(key)
	if s.hp <= 0: finalize_death()

func finalize_death():
	s.hp = 0
	var who: String = s.get("killer", "")
	note = ("%sにやられてしまった…" % who) if who != "" and who != "空腹" else "力尽きてしまった…"
	for path in [save_path, save_path+".bak"]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)

func distances(goal: Vector2i, swim := false) -> Dictionary:
	var dist := {}
	if not terrain_open(goal,swim): return dist
	dist[goal] = 0
	var queue := [goal]
	var i := 0
	while i < queue.size():
		var p: Vector2i = queue[i]
		i += 1
		if dist[p] >= SIGHT: continue
		for d in DIRS:
			if dist.has(p+d) or not passable(p,d,swim): continue
			dist[p+d] = dist[p]+1
			queue.append(p+d)
	return dist

func adjacent(e: Dictionary, target: Vector2i) -> bool:
	if distance(e.pos,target) != 1: return false
	var m := spec(e)
	return m.get("float",false) or passable(e.pos,target-e.pos,m.get("swim",false))

func act(e: Dictionary, dist: Dictionary, swim_dist := {}, prey := {}):
	var m := spec(e)
	if m.get("slow",false) and (s.turns+1) % 2 == 1: return
	var swim: bool = m.get("swim",false)
	var target_dist: Dictionary = swim_dist if swim else dist
	var swings: int = m.get("attacks",1)
	for n in m.get("moves",1):
		if s.hp <= 0 or not s.enemies.has(e): return
		if e.get("flee",false):
			flee(e,dist)
			continue
		var target: Vector2i = s.pos
		var target_map := target_dist
		var bait: Dictionary = {}
		var best: int = distance(e.pos,s.pos) if m.get("float",false) else target_map.get(e.pos,99)
		if not m.get("prey",false):
			for group in prey.values():
				var candidate: Dictionary = group[0]
				if not s.enemies.has(candidate): continue
				# 小魚がこのターン中に移動したら、古い距離表へ誘導しない。
				var map: Dictionary = group[1] if swim else group[2]
				if not map.has(candidate.pos) or map[candidate.pos] != 0:
					map = distances(candidate.pos,swim)
				var gap: int = distance(e.pos,candidate.pos) if m.get("float",false) else map.get(e.pos,99)
				if gap <= SIGHT and (gap < best or (gap == best and gap == 1)):
					bait = candidate
					target = candidate.pos
					target_map = map
					best = gap
		if adjacent(e,target):
			if bait.is_empty() and m.get("flank",false) and flank(e): continue
			if swings <= 0: return
			swings -= 1
			if bait.is_empty(): melee(e)
			else:
				bait.hp -= hit_damage(e.atk,bait.def)
				if bait.hp <= 0:
					say("%sが%sを倒した。" % [e.kind,bait.kind])
					defeat(bait,false)
			if e.get("flee",false): return
		else:
			if bait.is_empty() and m.get("powder",false) and n == 0 and powder(e): return
			var previous: Vector2i = e.pos
			approach(e,target,target_map)
			if e.pos == previous: return

func flank(e: Dictionary) -> bool:
	var d: Vector2i = s.pos - e.pos
	var dest: Vector2i = s.pos + d
	if enemy_at(e.pos-d).is_empty() or not passable(s.pos,d) or not enemy_at(dest).is_empty(): return false
	e.pos = dest
	say("%sが地面に潜って後ろへ回り込んだ！" % e.kind)
	return true

func melee(e: Dictionary):
	var m := spec(e)
	if m.has("steal") and s.gold > 0:
		var amount := mini(s.gold, m.steal)
		s.gold -= amount
		e.loot = e.get("loot",0) + amount
		e.flee = true
		say("%sに %d円 盗まれた！" % [e.kind,amount])
		var spots := []
		for c in s.walk:
			if distance(c,s.pos) > 6 and enemy_at(c).is_empty(): spots.append(c)
		if not spots.is_empty(): e.pos = spots[rng.randi_range(0,spots.size()-1)]
		return
	if m.has("sleep") and not timed("sleep") and not s.floor_status.has("zunda_food") and rng.randf() < .25:
		set_effect("sleep",m.sleep+1)
		say("%sに眠らされた！" % e.kind)
		return
	receive_damage(hit_damage(e.atk,defense()),e,"melee")

## きなこもち：部屋にいる場合だけ、一直線上へ盾の防御を貫通する粉を飛ばす。
func powder(e: Dictionary) -> bool:
	if not s.rooms.has(e.pos): return false
	var delta: Vector2i = s.pos - e.pos
	var d := Vector2i(signi(delta.x),signi(delta.y))
	var reach := distance(e.pos,s.pos)
	if reach < 2 or reach > 8: return false
	if delta.x != 0 and delta.y != 0 and absi(delta.x) != absi(delta.y): return false
	var p: Vector2i = e.pos
	for k in reach:
		if not passable(p,d,true): return false
		p += d
		if p != s.pos and not enemy_at(p).is_empty(): return false
	if rng.randf() >= .5: return false
	effects.append({"kind":"powder", "from":e.pos, "to":s.pos})
	receive_damage(hit_damage(e.atk,s.def),e,"powder")
	return true

func approach(e: Dictionary, target: Vector2i, dist: Dictionary):
	var m := spec(e)
	if m.get("float",false):
		var best := distance(e.pos,target)
		if best > SIGHT: return
		var dest: Vector2i = e.pos
		for d in DIRS:
			var c: Vector2i = e.pos + d
			if in_bounds(c) and c != s.pos and enemy_at(c).is_empty() and distance(c,target) < best:
				best = distance(c,target)
				dest = c
		e.pos = dest
		return
	var here: int = dist.get(e.pos,99)
	if here > SIGHT: return
	var dest2: Vector2i = e.pos
	for d in DIRS:
		var cell: Vector2i = e.pos + d
		if dist.get(cell,99) < here and passable(e.pos,d,m.get("swim",false)) and enemy_at(cell).is_empty() and cell != s.pos:
			dest2 = cell
			here = dist[cell]
	e.pos = dest2

func flee(e: Dictionary, dist: Dictionary):
	var here: int = dist.get(e.pos,99)
	if here > SIGHT: return
	var dest: Vector2i = e.pos
	for d in DIRS:
		var cell: Vector2i = e.pos+d
		if dist.get(cell,99) > here and dist.has(cell) and passable(e.pos,d) and enemy_at(cell).is_empty():
			dest = cell
			here = dist[cell]
	e.pos = dest


func has_save() -> bool:
	return FileAccess.file_exists(save_path) or FileAccess.file_exists(save_path+".bak")

## 旧セーブに部屋の記録はない。幅1の通路を除いて部屋の区画を復元する。
func recover_rooms(walk: Dictionary) -> Dictionary:
	var room_cells := {}
	for p in walk:
		if not p is Vector2i: continue
		for shift in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.UP,Vector2i(-1,-1)]:
			var q: Vector2i = p + shift
			if walk.has_all([q,q+Vector2i.RIGHT,q+Vector2i.DOWN,q+Vector2i.ONE]):
				room_cells[p] = true
				break
	var result := {}
	var number := 0
	for start in room_cells:
		if result.has(start): continue
		var queue := [start]
		result[start] = number
		while not queue.is_empty():
			var p: Vector2i = queue.pop_back()
			for d in CARDINALS:
				if room_cells.has(p+d) and not result.has(p+d):
					result[p+d] = number
					queue.append(p+d)
		number += 1
	return result

func migrate(data: Dictionary) -> Dictionary:
	if data.get("version") == 1:
		if not data.get("bag") is Array or not data.get("items") is Dictionary or not data.get("enemies") is Array:
			return {}
		var bag := []
		for item in data.bag: bag.append({"kind":item, "plus":0})
		var items := {}
		for p in data.items: items[p] = {"kind":data.items[p], "plus":0}
		var next := 1
		for e in data.enemies:
			if not e is Dictionary: continue
			e.id = next
			e.kind = "ずんだもち"
			e.def = 1
			next += 1
		data.bag = bag
		data.items = items
		data.next_id = next
		data.gold = 0
		data.regen = 0
		if data.get("level") is int and data.get("xp") is int and data.level >= 1:
			data.xp = xp_for(data.level) + data.xp
			data.max_hp = max_hp_for(data.level)
			if data.get("hp") is int: data.hp = mini(data.hp,data.max_hp)
		data.version = 2
	if data.get("version") == 2:
		if not data.get("walk") is Dictionary: return {}
		data.rooms = recover_rooms(data.walk)
		data.water = {}
		data.strength = BASE_STRENGTH
		data.max_strength = BASE_STRENGTH
		data.hunger_fraction = 0
		data.fast_phase = 0
		data.shot_kind = ""
		data.timed = {}
		data.floor_status = {}
		data.sword_kills = {}
		data.version = VERSION
	return data

func read_save(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var f := FileAccess.open(path,FileAccess.READ)
	if not f: return {}
	var data = f.get_var(false)
	if not data is Dictionary: return {}
	data = migrate(data)
	if data.get("version") != VERSION: return {}
	for key in ["floor","level","xp","hp","max_hp","food","max_food","turns","atk","def","seed","gold","regen","next_id",
		"strength","max_strength","hunger_fraction","fast_phase"]:
		if not data.get(key) is int: return {}
	for key in ["walk","items","gear","conditions","rooms","water","timed","floor_status","sword_kills"]:
		if not data.get(key) is Dictionary: return {}
	if not data.get("bag") is Array or not data.get("enemies") is Array or not data.get("shot_kind") is String: return {}
	if not data.get("pos") is Vector2i or not data.get("stairs") is Vector2i or not data.get("face") in DIRS: return {}
	if not data.walk.has_all([data.pos,data.stairs]): return {}
	if data.bag.size() > BAG_LIMIT or data.hp <= 0 or data.hp > data.max_hp or data.food < 0 or data.food > data.max_food or data.max_food <= 0: return {}
	if data.hunger_fraction < 0 or data.hunger_fraction >= 3 or not data.fast_phase in [0,1]: return {}
	for item in data.bag:
		if not Items.valid(item): return {}
	for p in data.items:
		if not data.walk.has(p) or not Items.valid(data.items[p],false,true): return {}
	for slot_name in SLOTS:
		var slot = data.gear.get(slot_name)
		if not slot is int or slot < -1 or slot >= data.bag.size(): return {}
		if slot >= 0 and Items.slot_of(data.bag[slot]) != slot_name: return {}
	if data.gear["剣"] >= 0 and data.gear["盾"] >= 0 and Items.spec(data.bag[data.gear["剣"]].kind).get("two_handed",false): return {}
	for e in data.enemies:
		if not e is Dictionary or not e.has_all(["id","kind","pos","hp","max_hp","atk","def","conditions"]): return {}
		if not Monsters.MONSTERS.has(e.kind) or not e.pos is Vector2i or not in_bounds(e.pos): return {}
	for p in data.rooms:
		if not data.walk.has(p) or not data.rooms[p] is int: return {}
	for p in data.water:
		if not p is Vector2i or not in_bounds(p) or data.walk.has(p): return {}
	for key in data.timed:
		if not data.timed[key] is int: return {}
	for key in data.sword_kills:
		if not key in ELEMENTS or not data.sword_kills[key] is int: return {}
	return data

func suspend() -> bool:
	var tmp := save_path + ".tmp"
	var bak := save_path + ".bak"
	var f := FileAccess.open(tmp,FileAccess.WRITE)
	if not f: return false
	f.store_var(s)
	f.close()
	if read_save(tmp) != s: return false
	if FileAccess.file_exists(save_path):
		if DirAccess.rename_absolute(save_path,bak) != OK: return false
	if DirAccess.rename_absolute(tmp,save_path) != OK: return false
	if FileAccess.file_exists(bak): DirAccess.remove_absolute(bak)
	return true

func resume_run() -> bool:
	var data := read_save(save_path)
	if data.is_empty(): data = read_save(save_path+".bak")
	if data.is_empty(): return false
	s = data
	effects.clear()
	note = "冒険を再開した！"
	return true
