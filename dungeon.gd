extends RefCounted

## 同一ターンに被弾と回復が起きても、差し引かずに一回ずつ画面へ渡す。
signal hp_changed(actor: Dictionary, delta: int)
signal enemy_attack(actor: Dictionary, target: Vector2i)
signal enemy_step(actor: Dictionary, origin: Vector2i)

const Monsters = preload("res://monsters.gd")
const Items = preload("res://items.gd")
const InventoryRules = preload("res://inventory_rules.gd")
const Hazards = preload("res://hazards.gd")
const Expedition = preload("res://expedition.gd")
const SIZE := Vector2i(39, 27)
const DIRS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP,
	Vector2i(1,1), Vector2i(-1,1), Vector2i(-1,-1), Vector2i(1,-1)]
const CARDINALS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const SLOTS := ["剣", "盾"]
const VERSION := 4
enum Landing { NONE, STEP, DELIBERATE }
const BAG_LIMIT := 24
const BASE_HP := 15
const HP_PER_LEVEL := 3
const BASE_STRENGTH := 8
const SIGHT := 12
const ELEMENTS := ["zunda", "kinako", "anko"]
const ELEMENT_NAMES := {"zunda":"ずんだ", "kinako":"きなこ", "anko":"あんこ"}
const TREASURE_SHIELD_THRESHOLD := 50
const TREASURE_SHIELD_TURNS := 15
## 指定のない防御上昇値。調整はこの定数だけで済む。
const TREASURE_SHIELD_ANKO_DEFENSE := 8
## 各階の食料・バンドル各1枠に加えて抽選する枠。円は別に配置する。
const FLOOR_ITEM_SLOTS := ["weapon","shield","food","shot","crystal","trap","leaf","",""]
const FLOOR_ITEMS_MIN := 5
const FLOOR_ITEMS_MAX := 7
const START_ENEMIES_MIN := 6
const START_ENEMIES_MAX := 9
const ENEMY_LIMIT := 15
const XP_TABLE := [0, 10, 30, 60, 100, 150, 230, 330, 470, 670, 950, 1350, 1900, 2600, 3500,
	4600, 6000, 7700, 9800, 12500, 16000, 20500, 26000, 33000, 42000, 53000, 66000, 82000, 100000, 120000]
var s: Dictionary = {}
var note := ""
var save_path := "user://adventure.sav"
var rng := RandomNumberGenerator.new()
## ダメージの乱数幅（テストでは false にして固定値にする）
var spread := true
var dungeon_rules := Expedition.RULES.duplicate(true)
var nav_cache := {}
## 画面演出用：このターンに起きた飛び道具など
var effects := []
var inventory_rules := InventoryRules.new()

## 画面からの手番だけ、最初の攻撃が確定した瞬間に敵の処理を一時停止。
## 未行動の敵と行動枠を覚えておき、歩行・罠・乱数抽選をやり直さない。
var delay_enemy_attacks := false
var pending_attack := Callable()
var remaining_enemies := []

func _init():
	rng.randomize()

static func max_hp_for(level: int) -> int:
	return BASE_HP + HP_PER_LEVEL * (level - 1)

static func natural_recovery(max_hp: int) -> int:
	if max_hp < 100: return 1
	if max_hp <= 150: return 2
	if max_hp < 300: return 3
	return 5

static func xp_for(level: int) -> int:
	if level - 1 < XP_TABLE.size(): return XP_TABLE[level - 1]
	return int(XP_TABLE[-1] * pow(1.2, level - XP_TABLE.size()))

static func spec(enemy: Dictionary) -> Dictionary:
	return Monsters.MONSTERS.get(enemy.kind, Monsters.PENDING.get(enemy.kind, {}))

func item_name(item: Dictionary) -> String:
	return inventory_rules.display(s,item)

func item_known(item: Dictionary) -> bool:
	return InventoryRules.known(s,item)

func item_color(item: Dictionary) -> String:
	return InventoryRules.color(s,item)

func identify_item(item: Dictionary):
	InventoryRules.identify(s,item)

## inside == -1 は持ち物本体。収納品も元の個体をそのまま使い、持ち物に仮置きしない。
func item_at(index: int, inside := -1) -> Dictionary:
	if index < 0 or index >= s.bag.size(): return {}
	var item: Dictionary = s.bag[index]
	if inside == -1: return item
	if inside < 0 or inside >= item.get("contents",[]).size(): return {}
	return item.contents[inside]

func name_item(index: int, text: String, inside := -1) -> bool:
	return InventoryRules.assign(s,item_at(index,inside),text)

func item_details(item: Dictionary) -> String:
	if not item_known(item):
		if Items.slot_of(item) != "":
			return "強化値は未識別。装備すると、この道具の強化値がわかる。"
		return "未識別。見た目や使った効果を手がかりに、自分で名前をつけられる。"
	var data := Items.spec(item.kind)
	var prefix := ""
	if Items.slot_of(item) != "":
		prefix = "%s %+d　印 %d　" % ["攻撃" if data.type=="weapon" else "防御", data.power + item.get("plus",0), data.marks]
	return prefix + data.get("description","")

## start() is the direct-floor entry for deterministic fixtures. Normal new adventures begin outdoors.
func start(seed_value: int = randi(), on_field := false):
	pending_attack = Callable()
	remaining_enemies.clear()
	delay_enemy_attacks = false
	rng.seed = seed_value ^ 0x726f6775
	s = {"version": VERSION, "floor": 1, "level": 1, "xp": 0, "hp": BASE_HP, "max_hp": BASE_HP,
		"food": 1000, "max_food": 1000, "hunger_fraction": 0, "atk": 4, "def": 1, "turns": 0, "regen": 0, "gold": 0,
		"strength": BASE_STRENGTH, "max_strength": BASE_STRENGTH, "fast_phase": 0, "shot_kind": "",
		"conditions": {}, "timed": {}, "floor_status": {}, "sword_kills": {},
		"bag": [], "gear": {"剣": -1, "盾": -1}, "face": Vector2i.DOWN, "seed": seed_value, "next_id": 1,
		"hazards":{}, "house_room":-1,
		"world_seed":seed_value,"identity_seed":seed_value,"rng_state":rng.state,"dungeon_id":"まんじゅうの洞窟"}
	effects.clear()
	nav_cache.clear()
	if on_field:
		Expedition.build_field(s)
		reveal_map()
		note = "風の吹く野原。北東にまんじゅうの洞窟、北西に根性の城がある。"
	else:
		generate()
		note = "まんじゅうの洞窟へようこそ。奥にある階段を探そう！"

func start_field(seed_value: int = randi()):
	start(seed_value,true)

func is_castle() -> bool:
	return s.get("area","") == "dungeon" and s.get("dungeon_id","") == Monsters.CASTLE

func at_castle_gate() -> bool:
	return s.get("area","") == "field" and s.pos == Expedition.CASTLE_GATE

func enter_cave() -> bool:
	if s.get("area","dungeon")!="field" or (s.pos!=s.stairs and not at_castle_gate()): return false
	s.dungeon_id = Monsters.CASTLE if at_castle_gate() else Monsters.CAVE
	s.area = "dungeon"
	s.floor = 1
	generate()
	note = "%sに足を踏み入れた。1階・%s。" % [s.dungeon_id,s.biome]
	return true

func spawn(kind: String, pos: Vector2i) -> Dictionary:
	var m: Dictionary = Monsters.MONSTERS[kind]
	var e := {"id":s.next_id, "kind":kind, "pos":pos, "hp":m.hp, "max_hp":m.hp,
		"atk":m.atk,"def":m.def,"conditions":{}}
	if m.get("growth",false):
		var levels := maxi(0,s.floor-37)
		e.max_hp += 5*levels
		e.hp = e.max_hp
		e.atk += levels
		e.xp = m.xp + 200*levels
	s.next_id += 1
	s.enemies.append(e)
	return e

func generate(house := false):
	var gen := RandomNumberGenerator.new()
	var rule := Expedition.rules(s.get("dungeon_id","まんじゅうの洞窟"),s.floor,dungeon_rules)
	gen.seed = s.seed
	s.seed = gen.randi()
	if rule.has("fixed_seed"): gen.seed = int(rule.fixed_seed) ^ (s.floor * 7919)
	s.area = "dungeon"
	s.biome = Expedition.biome_at(s.floor,s.world_seed)
	s.obscured = rule.get("obscured",false)
	s.floor_turns = 0
	s.scent = []
	s.scent_step = 0
	s.traps = {}
	s.hazards = {}
	s.house_room = -1
	s.npcs = []
	s.allies = []
	s.walk = {}
	s.rooms = {}
	s.water = {}
	s.items = {}
	s.enemies = []
	nav_cache.clear()
	var groups := Expedition.carve(self,gen)
	Expedition.choose_entrance_and_stairs(self,groups,gen)
	if house:
		# 敵と道具が重ならない広い部屋に着地。正規の階段は別室に保つ。
		var room := []
		for cells in groups:
			if cells.size() > room.size() and s.stairs not in cells: room = cells
		var center := Vector2.ZERO
		for cell in room: center += Vector2(cell)
		center /= room.size()
		s.pos = room[0]
		for cell in room:
			if center.distance_squared_to(cell) < center.distance_squared_to(s.pos): s.pos = cell
		s.house_room = s.rooms[s.pos]
	if s.floor>=18: add_channels(gen)
	reset_exploration()
	var free: Array = s.walk.keys()
	free.erase(s.stairs)
	free.erase(s.pos)
	if house: fill_monster_house(gen,free)
	var next_cell := func(): return free.pop_at(gen.randi_range(0,free.size()-1))
	# 道具と所持金は別枠。種類の並びで後ろの道具が出なくならないよう抽選する。
	var categories := ["food","bundle"]
	var pool := FLOOR_ITEM_SLOTS.duplicate()
	var total := gen.randi_range(FLOOR_ITEMS_MIN,FLOOR_ITEMS_MAX)
	for i in range(categories.size(),total):
		categories.append(pool.pop_at(gen.randi_range(0,pool.size()-1)))
	for category in categories:
		var item := Items.random_floor_item(gen,s.floor,category,is_castle())
		if item.is_empty(): item = Items.random_floor_item(gen,s.floor,"",is_castle())
		if not item.is_empty() and not free.is_empty(): s.items[next_cell.call()] = item
	for i in gen.randi_range(1,3):
		if not free.is_empty(): s.items[next_cell.call()] = {"kind":"円","amount":gen.randi_range(20,60)+s.floor*15}
	var others := 3 if house else gen.randi_range(START_ENEMIES_MIN,START_ENEMIES_MAX)
	for i in others: spawn_floor_enemy(gen)
	Hazards.place(self,gen)

func fill_monster_house(gen: RandomNumberGenerator, free: Array):
	var roster := Monsters.roster(s.floor,s.dungeon_id,s.get("exiled_family",""))
	var cells := free.filter(func(p): return s.rooms.get(p,-1)==s.house_room)
	var distant := cells.filter(func(p): return distance(p,s.pos) >= 2)
	# 視界に収まる範囲で取り囲む。着地点の隣はなるべく退路として残す。
	var nearby := distant.filter(func(p): return absi(p.x-s.pos.x)<=4 and absi(p.y-s.pos.y)<=3)
	for i in mini(10,cells.size()):
		var choices: Array = cells if distant.is_empty() else distant
		if not nearby.is_empty(): choices = nearby
		var p: Vector2i = choices[gen.randi_range(0,choices.size()-1)]
		cells.erase(p)
		distant.erase(p)
		nearby.erase(p)
		free.erase(p)
		spawn(roster[gen.randi_range(0,roster.size()-1)],p)

static func spawn_interval(floor_number: int) -> int:
	if floor_number <= 2: return 40
	if floor_number >= 37 and floor_number <= 39: return 50
	return 30

func spawn_floor_enemy(gen: RandomNumberGenerator) -> bool:
	if s.area!="dungeon" or s.enemies.size()>=ENEMY_LIMIT: return false
	var roster := Monsters.roster(s.floor,s.dungeon_id,s.get("exiled_family",""))
	if roster.is_empty(): return false
	var kind: String = roster[gen.randi_range(0,roster.size()-1)]
	var m: Dictionary = Monsters.MONSTERS[kind]
	var cells: Array = s.walk.keys()
	if m.get("swim",false): cells.append_array(s.water.keys())
	var occupied := {s.pos:true,s.stairs:true}
	for actor in s.enemies + s.npcs + s.allies: occupied[actor.pos] = true
	var valid := []
	var preferred := []
	for c in cells:
		if occupied.has(c) or s.items.has(c) or s.traps.has(c) or s.hazards.has(c) or distance(c,s.pos)<4: continue
		valid.append(c)
		if (m.get("flank",false) and not s.rooms.has(c)) or (m.get("swim",false) and s.water.has(c)):
			preferred.append(c)
	if valid.is_empty(): return false
	var pool: Array = valid if preferred.is_empty() else preferred
	spawn(kind,pool[gen.randi_range(0,pool.size()-1)])
	return true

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
	if index < 0 or index >= s.bag.size(): return false
	return index in s.gear.values() or s.bag[index].kind == s.get("ammo_equipped","")

## バンドルの弾をLに割り当てる場合は、同種の別の束と混同しないよう個体に印を付ける。
func stored_ammo() -> Vector2i:
	for i in s.bag.size():
		var stored: Array = s.bag[i].get("contents",[])
		for j in stored.size():
			if stored[j].get("quick",false): return Vector2i(i,j)
	return Vector2i(-1,-1)

func ready_ammo(index: int, inside := -1) -> bool:
	var item := item_at(index,inside)
	if not Items.type_of(item) in ["shot","crystal"]: return false
	var old := stored_ammo()
	var was_ready: bool = item.get("quick",false) if inside >= 0 else is_equipped(index)
	if old.x >= 0: item_at(old.x,old.y).erase("quick")
	s.ammo_equipped = ""
	if not was_ready:
		if inside >= 0: item.quick = true
		else: s.ammo_equipped = item.kind
		s.shot_kind = item.kind
	return true

func bag_rank(index: int) -> int:
	if index == s.gear.get("剣",-1): return 0
	if index == s.gear.get("盾",-1): return 1
	if s.bag[index].kind == s.get("ammo_equipped",""): return 2
	return {"weapon":3,"shield":4,"shot":5,"crystal":6,"bundle":7,"food":8,"trap":9,"leaf":10}.get(Items.type_of(s.bag[index]),11)

## 並べ替え前の番号を預かり、装備と現在選択中の同一「個体」を追いかける。
func sort_bag(selected := 0) -> int:
	var order := range(s.bag.size())
	order.sort_custom(func(a,b):
		var ar := bag_rank(a); var br := bag_rank(b)
		return a < b if ar == br else ar < br)
	var sorted := []
	for i in order: sorted.append(s.bag[i])
	for slot in SLOTS:
		if s.gear[slot] >= 0: s.gear[slot] = order.find(s.gear[slot])
	s.bag = sorted
	return maxi(0,order.find(selected))

func attack_power() -> int:
	var base := maxi(1, s.atk + s.strength - BASE_STRENGTH + gear_bonus("剣"))
	if gear_spec("剣").get("mastery",false) and timed("sword_anko"): base *= 2
	return maxi(1,floori(base*.75)) if timed("weakened") else base

func treasure_element(item: Dictionary) -> String:
	return item.get("element","") if item.get("element_until",0) > s.turns else ""

func defense() -> int:
	var boost := TREASURE_SHIELD_ANKO_DEFENSE if treasure_element(gear_item("盾")) == "anko" else 0
	return maxi(0, s.def + gear_bonus("盾") + boost)

## 防御力1ごとに約6%軽減する掛け算式。
func hit_damage(atk: float, def: int) -> int:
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
	if response_pending() or s.hp <= 0: return false
	if timed("sleep"):
		note = "眠っていて動けない…"
		end_turn(true)
		return false
	return true

func add_bag(item: Dictionary) -> bool:
	var type := Items.type_of(item)
	if type in ["shot","crystal"]:
		for stack in s.bag:
			if stack.kind == item.kind:
				stack.count += item.count
				if type == "shot" or item.get("known",false): identify_item(stack)
				return true
	if s.bag.size() >= BAG_LIMIT: return false
	s.bag.append(item)
	# 通常の飛び道具と味方罠は手に取るとわかる。結晶・特殊食と容器には個別の識別ルール。
	# 満杯では戻るため、拾えなかった道具までわかってしまうことはない。
	if type in ["shot","trap","leaf"]: identify_item(item)
	return true

func remove_stored(bundle: Dictionary, inside: int) -> Dictionary:
	var item: Dictionary = bundle.contents.pop_at(inside)
	# 合成結果は素材の枠も一緒に空ける。旧セーブで素材数が不明な場合も空になれば全枠戻す。
	bundle.used = 0 if bundle.contents.is_empty() else bundle.used - item.get("merge_slots",1)
	item.erase("merge_slots")
	item.erase("quick")
	return item

func remove_bag(index: int, inside := -1) -> Dictionary:
	if inside >= 0: return remove_stored(s.bag[index],inside)
	var item: Dictionary = s.bag.pop_at(index)
	for stored in item.get("contents",[]): stored.erase("quick")
	if item.kind == s.get("ammo_equipped",""): s.ammo_equipped = ""
	for slot in SLOTS:
		if s.gear[slot] == index: s.gear[slot] = -1
		elif s.gear[slot] > index: s.gear[slot] -= 1
	return item

func take() -> bool:
	if not s.items.has(s.pos):
		note = "足元には何もない。"
		return false
	var item: Dictionary = s.items[s.pos]
	if item.kind == "円":
		s.gold += item.amount
	elif not add_bag(item):
		note = "持ち物がいっぱいだ。"
		return false
	s.items.erase(s.pos)
	note = item_name(item) + "を拾った。"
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
	if not remove: identify_item(item)
	s.gear[slot] = -1 if remove else index
	say(item_name(item) + ("を外した。" if remove else "を装備した！"))
	end_turn()
	return true

func move(d: Vector2i, dash: bool) -> bool:
	if not can_act(): return false
	if timed("stuck"):
		note = "ねばねばで歩けない…"
		end_turn()
		return false
	if timed("confusion"): d = confused_direction()
	s.face = d
	if not passable(s.pos,d) or not enemy_at(s.pos+d).is_empty() or extra_actor_at(s.pos+d):
		if timed("confusion"):
			note = "混乱して、つまずいた！"
			end_turn()
		return false
	var departed: Vector2i = s.pos
	set_position(s.pos + d)
	note = ""
	if s.get("area") == "field": return true
	s.scent_step += 1
	s.scent.append({"pos":departed,"step":s.scent_step})
	if s.scent.size()>4: s.scent.pop_front()
	if s.items.has(s.pos):
		if dash: note = "足元に%sがある。I → 足元 で拾える。" % item_name(s.items[s.pos])
		else: take()
	end_turn(false,Landing.STEP)
	return true

func confused_direction() -> Vector2i:
	return DIRS[rng.randi_range(0,DIRS.size()-1)]

func step_on_hazard() -> bool:
	if not s.hazards.has(s.pos) or not can_act(): return false
	note = ""
	end_turn(false,Landing.DELIBERATE)
	return true

func eat(index: int, inside := -1) -> bool:
	if not can_act(): return false
	var item := item_at(index,inside)
	if item.is_empty(): return false
	var data := Items.spec(item.kind)
	if data.get("type") != "food": return false
	if data.get("status","") == "warp" and warp_targets().is_empty():
		note = "別の部屋にワープできる場所がない。"
		return false
	remove_bag(index,inside)
	identify_item(item)
	note = "%sを食べた。" % item.kind
	s.food = mini(s.max_food, s.food + data.food*10)
	s.conditions.erase("空腹")
	change_hp(s,data.get("heal",0))
	s.max_strength += data.get("strength",0)
	s.strength = mini(s.max_strength, s.strength + data.get("strength",0))
	if data.has("strength"): say("ちからが1上がった！")
	var status: String = data.get("status","")
	match status:
		"zunda_food", "kinako_food", "anko_food":
			s.floor_status[status] = true
			if status == "zunda_food":
				for key in ["sleep","confusion","stuck","weakened"]: s.timed.erase(key)
		"sleep":
			if not s.floor_status.has("zunda_food"):
				set_effect("sleep", data.turns + 1)
				say("眠くなった…")
			else: say("ずんだもちの効果で眠らない。")
		"protection": set_effect(status, data.turns)
		"warp":
			var targets := warp_targets()
			set_position(targets[rng.randi_range(0, targets.size() - 1)])
			say("別の部屋へワープした！")
	if status == "speed":
		# 食べる行動が終わってから、丸々10ターン分を付与する。
		end_turn(true)
		if s.hp > 0: set_effect("speed", data.turns + int(response_pending()))
	else: end_turn(status == "sleep" and timed("sleep"))
	return true

func warp_targets() -> Array:
	var origin: int = s.rooms.get(s.pos,-1)
	var targets := []
	for p in s.rooms:
		if s.rooms[p] != origin and p != s.pos and not s.hazards.has(p) and p != s.stairs and enemy_at(p).is_empty() and not extra_actor_at(p):
			targets.append(p)
	return targets

func drop_bag(index: int, inside := -1) -> bool:
	if not can_act() or item_at(index,inside).is_empty(): return false
	if inside < 0 and is_equipped(index):
		note = "置く前に装備を外そう。"
		return false
	if s.items.has(s.pos) or s.get("traps",{}).has(s.pos) or s.hazards.has(s.pos) or s.pos == s.stairs or at_castle_gate():
		note = "足元に道具を置けない。"
		return false
	var item := remove_bag(index,inside)
	var label := item_name(item)
	if Items.type_of(item) == "trap":
		if not s.has("traps"): s.traps = {}
		s.traps[s.pos] = {"kind":item.kind, "uses":Items.spec(item.kind).uses}
		note = "%sを設置した。敵が踏むまで作動しない。" % label
	else:
		s.items[s.pos] = item
		note = "%sを置いた。" % label
	end_turn(Items.type_of(item) == "trap")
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
	return put_bundle_many(bundle_index,[item_index])

## 挿入の順序（合成のベース）を保ち、すべて検証してから一括で1ターンだけ進める。
func put_bundle_many(bundle_index: int, indices: Array) -> bool:
	if bundle_index < 0 or bundle_index >= s.bag.size() or Items.type_of(s.bag[bundle_index]) != "bundle": return false
	var bundle: Dictionary = s.bag[bundle_index]
	if indices.is_empty() or indices.size() > Items.spec(bundle.kind).capacity - bundle.used:
		note = "残りの容量を確認しよう。"
		return false
	var allowed := storable_indices(bundle_index)
	var pending := []
	var unique := {}
	for i in indices:
		if not i is int or not i in allowed or unique.has(i):
			note = "入れられない道具だ。装備品は外してから。"
			return false
		unique[i] = true
		pending.append(s.bag[i])
	if not can_act(): return false
	var descending := indices.duplicate()
	descending.sort(); descending.reverse()
	for i in descending: remove_bag(i)
	for item in pending: apply_bundle_insert(bundle,item)
	if pending.size() > 1: say("%d個の道具をまとめて入れた。" % pending.size())
	end_turn()
	return true

func apply_bundle_insert(bundle: Dictionary, stored: Dictionary):
	var data := Items.spec(bundle.kind)
	var item := stored
	var original := item_name(item)
	bundle.used += 1
	var combined := false
	if data.get("magic",false):
		item = Items.magic_result(rng, item, is_castle())
		if Items.slot_of(item) != "": item.known = false
	elif data.get("identify",false):
		identify_item(item)
	elif data.get("merge",false) and Items.slot_of(item) != "":
		for base in bundle.contents:
			if Items.slot_of(base) == Items.slot_of(item):
				base.plus += item.plus
				base.merge_slots = base.get("merge_slots",1) + 1
				note = "強化値を合成して%sになった！" % item_name(base)
				combined = true
				break
	if not combined:
		bundle.contents.append(item)
		note = "%sを入れた。" % original
		if data.get("magic",false) or data.get("identify",false):
			say("%sになった。" % item_name(item))

func get_bundle(bundle_index: int, item_index: int) -> bool:
	if item_index < 0 or item_at(bundle_index,item_index).is_empty(): return false
	if not can_act(): return false
	var bundle: Dictionary = s.bag[bundle_index]
	var item: Dictionary = bundle.contents[item_index]
	var label := item_name(item)
	var ready: bool = item.get("quick",false)
	if not add_bag(item):
		note = "持ち物がいっぱいだ。"
		return false
	remove_stored(bundle,item_index)
	if ready: s.ammo_equipped = item.kind
	note = "%sを取り出した。" % label
	end_turn()
	return true

func free_drop_cells(at: Vector2i) -> Array:
	var cells := []
	for p in s.walk:
		if can_land_item(p): cells.append(p)
	cells.sort_custom(func(a: Vector2i,b: Vector2i): return distance(at,a) < distance(at,b))
	return cells

## 先に全員分の置き場所を確保する。置ききれない時は容器も中身もそのまま。
func pry_bundle(index: int) -> bool:
	var bundle := item_at(index)
	if Items.type_of(bundle) != "bundle" or not can_act(): return false
	if bundle.contents.is_empty():
		note = "中は空だ。"
		return false
	var spots := free_drop_cells(s.pos)
	if spots.size() < bundle.contents.size():
		note = "中身を全部置ける床がない。"
		return false
	remove_bag(index)
	var count: int = bundle.contents.size()
	for i in count:
		s.items[spots[i]] = remove_stored(bundle,0)
	note = "バンドルをこじ開けた。中の道具%d個が床に落ちた。" % count
	end_turn()
	return true

func read_leaf(index: int, inside := -1) -> bool:
	var item := item_at(index,inside)
	if Items.type_of(item) != "leaf" or not can_act(): return false
	remove_bag(index,inside)
	identify_item(item)
	note = "%sを読んだ。" % item.kind
	var effect: String = Items.spec(item.kind).leaf
	match effect:
		"damage","ice":
			# 爆発や回復で配列が変化しても、読んだ時の対象を一体ずつ処理する。
			var targets: Array = s.enemies.filter(func(e): return map_in_sight(e.pos) and not buried(e))
			for e in targets:
				if not s.enemies.has(e): continue
				if effect == "damage": enemy_harmed(e,45,true)
				else: apply_crystal("ice",e)
			if targets.is_empty(): say("範囲内に敵はいなかった。")
		"gold":
			var boost := 3 if rng.randi_range(1,5) == 5 else 1
			var changed := false
			for slot in SLOTS:
				var gear := gear_item(slot)
				if gear.is_empty(): continue
				gear.plus += boost
				changed = true
				say("%sの強化値が＋%d！" % [gear.kind,boost])
			if not changed: say("強化できる装備がなかった。")
		"curse": say("何も起きなかった。")
	end_turn()
	return true

func attack() -> bool:
	if not can_act(): return false
	note = ""
	if timed("confusion"): s.face = confused_direction()
	var weapon := gear_spec("剣")
	var can_powder: bool = s.hp == s.max_hp and (s.floor_status.has("kinako_food") or
		(weapon.get("mastery",false) and s.sword_kills.get("kinako",0) >= 3))
	var hit := false
	var cell: Vector2i = s.pos
	var reach: int = weapon.get("reach",1) if s.hp == s.max_hp else 1
	for i in reach:
		if not passable(cell,s.face,true): break
		cell += s.face
		Hazards.reveal(self,cell)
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
	var last := -1
	for i in s.bag.size():
		if not Items.type_of(s.bag[i]) in ["shot","crystal"]: continue
		if s.bag[i].kind == s.get("ammo_equipped",""): return i
		if s.bag[i].kind == s.shot_kind: last = i
		if fallback == -1: fallback = i
	return last if last != -1 else fallback

func shot_source() -> Vector2i:
	var stored := stored_ammo()
	return stored if stored.x >= 0 else Vector2i(selected_shot(),-1)

func shoot(index := -1, inside := -1) -> bool:
	if not can_act(): return false
	if index < 0:
		var source := shot_source()
		index = source.x
		inside = source.y
	if not Items.type_of(item_at(index,inside)) in ["shot","crystal"]:
		note = "撃てる道具を持っていない。"
		return false
	return launch_stack(index,false,inside)

## 通常射撃は各弾固有の射程。「投げる」ではどの道具も最大20マス。
func launch_stack(index: int, generic_throw: bool, inside := -1) -> bool:
	var item := item_at(index,inside)
	var kind: String = item.kind
	var label := item_name(item)
	var data := Items.spec(kind).duplicate()
	if generic_throw: data.range = 20
	else: s.shot_kind = kind
	item.count -= 1
	if item.count == 0: remove_bag(index,inside)
	note = "%sを%s！" % [label,"投げた" if generic_throw else "飛ばした"]
	if timed("confusion"): s.face = confused_direction()
	var origin: Vector2i = s.pos
	fire(data,kind)
	end_turn(false,Landing.STEP if origin != s.pos else Landing.NONE)
	return true

func throw_item(index: int, inside := -1) -> bool:
	if not can_act(): return false
	var item := item_at(index,inside)
	if item.is_empty(): return false
	if Items.type_of(item) in ["shot","crystal"]: return launch_stack(index,true,inside)
	if timed("confusion"): s.face = confused_direction()
	# 装備や中身入りのバンドルもその個体のまま着地。投げた罠は未設置。
	var origin: Vector2i = s.pos
	var p := origin
	var landing := origin if can_land_item(origin) else Vector2i(-1,-1)
	for step in 20:
		if not in_bounds(p+s.face) or not passable(p,s.face,true): break
		p += s.face
		var target := enemy_at(p)
		if not target.is_empty():
			if not buried(target) and catch_throw(target,item):
				remove_bag(index,inside)
				effects.append({"kind":item.kind,"from":origin,"to":p})
				end_turn()
				return true
			break
		if extra_actor_at(p): break
		# 全フロアの空きマスを探すと、壁越しや射程外へ道具が落ちてしまう。
		if can_land_item(p): landing = p
	if landing == Vector2i(-1,-1):
		note = "投げた道具が着地できる床がない。"
		return false
	s.items[landing] = remove_bag(index,inside)
	note = "%sを投げた。" % item_name(item)
	effects.append({"kind":item.kind, "from":origin, "to":p})
	end_turn()
	return true

func catch_throw(target: Dictionary, item: Dictionary) -> bool:
	if Items.spec(item.kind).get("leaf","") == "curse":
		s.exiled_family = Monsters.family_of(target.kind)
		identify_item(item)
		note = "%sの一族の出現を封じた！" % target.kind
		return true
	var capacity: int = spec(target).get("smith",0)
	var slot := Items.slot_of(item)
	if slot.is_empty() or target.get("forge_count",0) >= capacity: return false
	if not target.has("forge"): target.forge = {}
	target.forge_count = target.get("forge_count",0)+1
	if target.forge.has(slot):
		target.forge[slot].plus += item.plus
	else:
		target.forge[slot] = item
	note = "火山が%sを取り込んだ！ 合成 %d/%d" % [item.kind,target.forge_count,capacity]
	return true

func release_forged(enemy: Dictionary):
	for gear in enemy.get("forge",{}).values():
		if not drop_near(enemy.pos,gear): add_bag(gear)
		say("合成した%sが出てきた。" % item_name(gear))

func extra_actor_at(p: Vector2i) -> bool:
	for group in ["allies","npcs"]:
		for actor in s.get(group,[]):
			if actor.pos == p and actor.hp > 0: return true
	return false

func fire(data: Dictionary, kind: String) -> bool:
	var origin: Vector2i = s.pos
	var cell := origin
	var last_landing := origin
	var hit := false
	var pierce: bool = data.get("pierce",false)
	var reach: int = data.range if data.range > 0 else maxi(SIZE.x,SIZE.y)
	for step in reach:
		var next: Vector2i = cell + s.face
		if not in_bounds(next): break
		if not pierce and not passable(cell,s.face,true): break
		cell = next
		var enemy := enemy_at(cell)
		if enemy.is_empty():
			if extra_actor_at(cell):
				if not pierce: break
			elif s.walk.has(cell): last_landing = cell
			continue
		hit = true
		var m := spec(enemy)
		if buried(enemy):
			say("%sは地中にいる！" % enemy.kind)
			if not pierce: break
			continue
		if m.get("reflect_shots",false):
			say("%sが飛び道具をはじいた！" % enemy.kind)
			effects.append({"kind":kind, "from":origin, "to":cell})
			return true
		if data.get("crystal","") == "warp": break
		if m.get("shot_immune",false):
			say("%sには飛び道具が効かなかった。" % enemy.kind)
		elif data.has("crystal"):
			apply_crystal(data.crystal,enemy)
		else:
			hit_enemy(enemy,data.damage)
		if not pierce or s.hp <= 0: break
	if data.get("crystal","") == "warp":
		# 敵・壁・水路に着地しない。最後の歩けるマスがなければ現在地。
		set_position(last_landing)
		say("結晶が消え、着地点にワープした。")
	effects.append({"kind":kind, "from":origin, "to":cell})
	return hit

func apply_crystal(effect: String, e: Dictionary):
	if buried(e): return
	var st: Dictionary = e.conditions
	match effect:
		"magic": enemy_harmed(e,15,true)
		"ice":
			st.frozen = true
			st.ice_until = s.turns + 15
			st.slow_since = s.turns
			say("%sは凍りついた！" % e.kind)
		"swap":
			if not s.walk.has(e.pos):
				say("その場所には立てない。")
				return
			var old: Vector2i = s.pos
			set_position(e.pos)
			e.pos = old
			st.erase("frozen")
			say("場所が入れ替わった！")
			trigger_enemy_trap(e)
		"poison":
			st.poison_until = s.turns + 10
			st.slow_since = s.turns
			say("%sは毒と鈍足になった。" % e.kind)
		"flame": ignite_chain(e)

## 全ての生きた対象を同一の座標グラフに載せる。プレイヤーの代理レコードには
## 依存しない。延焼集合を先に求め、途中で倒れた中継点の先にも一度だけ届く。
func combat_actors() -> Array:
	var result := []
	if s.hp > 0: result.append({"group":"player","actor":s})
	for group in ["enemies","allies","npcs"]:
		for a in s.get(group,[]):
			if a.hp > 0 and not a.get("conditions",{}).get("bursting",false):
				result.append({"group":group,"actor":a})
	return result

func actor_lives(ref: Dictionary) -> bool:
	return ref.actor.hp > 0 and (ref.group == "player" or s.get(ref.group,[]).has(ref.actor))

func change_hp(actor: Dictionary, amount: int, show_number := true) -> int:
	var before: int = actor.hp
	actor.hp = mini(actor.max_hp,before+amount) if amount > 0 else maxi(0,before+amount)
	var delta: int = actor.hp - before
	if show_number and delta != 0: hp_changed.emit(actor,delta)
	return delta

func hurt_actor(ref: Dictionary, amount: int, source: Dictionary, kind: String, by_player: bool):
	if not actor_lives(ref) or amount <= 0: return
	if ref.group == "player":
		receive_damage(amount,source,kind)
	elif ref.group == "enemies":
		enemy_harmed(ref.actor,amount,by_player)
	else:
		var a: Dictionary = ref.actor
		change_hp(a,-amount)
		if a.hp <= 0: s[ref.group].erase(a)

func ignite_chain(seed_enemy: Dictionary):
	var actors := combat_actors().filter(func(ref): return ref.group != "enemies" or not buried(ref.actor))
	var queue: Array = []
	var seen := {}
	for i in actors.size():
		if actors[i].group == "enemies" and is_same(actors[i].actor,seed_enemy):
			queue.append(i)
			seen[i] = true
			break
	var cursor := 0
	while cursor < queue.size():
		var origin: Vector2i = actors[queue[cursor]].actor.pos
		cursor += 1
		for i in actors.size():
			if not seen.has(i) and distance(origin,actors[i].actor.pos) <= 1:
				seen[i] = true
				queue.append(i)
	for i in queue:
		var ref: Dictionary = actors[i]
		if not actor_lives(ref): continue
		var a: Dictionary = ref.actor
		if ref.group == "enemies" and spec(a).get("flammable",false):
			enemy_harmed(a,a.hp,true)
			continue
		if not (ref.group == "player" and s.floor_status.has("zunda_food")):
			if not a.has("conditions"): a.conditions = {}
			# 初撃の20とは別に、次の世界ターンから計10回。重複命中は期間のみ更新。
			a.conditions.burn_from = s.turns + 1
			a.conditions.burn_until = s.turns + 11
		hurt_actor(ref,20,{},"fire",true)
	say("隣り合った者たちに炎が燃え移った！")

## 1世界ターンに一度だけ。倍速移動の途中では毒や炎を二重加算しない。
func process_world_status():
	for ref in combat_actors():
		if not actor_lives(ref): continue
		var st: Dictionary = ref.actor.get("conditions",{})
		if st.has("poison_until"):
			if s.turns < st.poison_until:
				hurt_actor(ref,10,{},"poison",true)
			else: st.erase("poison_until")
		if not actor_lives(ref): continue
		if st.has("burn_until"):
			if s.turns >= st.burn_until:
				st.erase("burn_until")
				st.erase("burn_from")
			elif s.turns >= st.get("burn_from",0): hurt_actor(ref,5,{},"fire",true)

func is_enemy_slow(e: Dictionary) -> bool:
	var st: Dictionary = e.conditions
	return spec(e).get("slow",false) or st.get("permaslow",false) or st.get("trap_slow_until",0) > s.turns or st.get("ice_until",0) > s.turns or st.get("poison_until",0) > s.turns

func enemy_can_act(e: Dictionary) -> bool:
	if e.conditions.get("frozen",false): return false
	return not is_enemy_slow(e) or (s.turns - int(e.conditions.get("slow_since",0))) % 2 != 0

func enemy_move_budget(e: Dictionary) -> int:
	return 1 if is_enemy_slow(e) else int(spec(e).get("moves",1))

func trigger_enemy_trap(e: Dictionary) -> bool:
	if not s.enemies.has(e) or buried(e) or not s.get("traps",{}).has(e.pos): return false
	var p: Vector2i = e.pos
	var trap: Dictionary = s.traps[p]
	var data := Items.spec(trap.kind)
	match data.get("trap",""):
		"zunda":
			# 道具を埋めたり失ったりしない。残り1なら壊れた罠そのもののマスを使える。
			var near := free_drop_cells(p)
			var can_land_here: bool = trap.uses == 1 and s.walk.has(p) and not s.items.has(p) and p != s.stairs
			if not can_land_here and near.is_empty(): return false
			var landing: Vector2i = p if can_land_here else near[0]
			s.enemies.erase(e)
			s.items[landing] = Items.make("ずんだもち")
			release_forged(e)
			if e.get("loot",0) > 0 and not drop_near(p,{"kind":"円","amount":e.loot}): s.gold += e.loot
			say("%sが食料のずんだもちに変わった！" % e.kind)
		"kinako": enemy_harmed(e,50,true)
		"anko":
			var st: Dictionary = e.conditions
			st.slow_since = s.turns
			if e.get("boss",false) or spec(e).get("boss",false) or Monsters.family_of(e.kind) == "king":
				st.trap_slow_until = s.turns + 15
			else: st.permaslow = true
			say("%sが鈍足になった！" % e.kind)
		_: return false
	trap.uses -= 1
	if trap.uses <= 0: s.traps.erase(p)
	return true

## 接触か自分の直接攻撃。毒・反射・敵同士の攻撃はenemy_harmed経由で再反射しない。
func hit_enemy(enemy: Dictionary, damage: int):
	var m := spec(enemy)
	if m.has("rust"): rust_gear(m.rust)
	if m.has("thorns"):
		var backlash := floori(float(damage) * m.thorns[0] / m.thorns[1])
		receive_damage(backlash,enemy,"recoil")
	enemy_harmed(enemy,damage,true)

func buried(enemy: Dictionary) -> bool:
	return spec(enemy).has("burrow") and distance(enemy.pos,s.pos) > 1

func enemy_harmed(target: Dictionary, damage: int, by_player: bool):
	if damage <= 0 or not s.enemies.has(target) or target.get("conditions",{}).get("bursting",false): return
	if buried(target):
		say("%sは地面に潜っている！" % target.kind)
		return
	var endure: bool = is_castle() and s.floor%10==9 and target.hp>1 and damage>=target.hp
	if endure: damage = target.hp-1
	var lost := -change_hp(target,-damage)
	target.conditions.erase("frozen")
	say("%sに %d ダメージ！" % [target.kind,lost])
	if endure:
		say("%sは根性で耐えた！" % target.kind)
		return
	if target.hp <= 0:
		defeat(target,by_player)
		return
	if spec(target).has("blast") and target.hp * 5 <= target.max_hp:
		burst_mochi(target,by_player)
		return
	# 他の敵が実際にダメージを受け、生存した時だけ反応（空振り・致死・自分自身は対象外）。
	for healer in s.enemies:
		if is_same(healer,target) or not enemy_heal_reaches(healer,target): continue
		var power: int = spec(healer).heal
		change_hp(target,target.max_hp if power < 0 else power)
		say("%sが%sを回復した。" % [healer.kind,target.kind])
		if target.hp == target.max_hp: break

func enemy_heal_reaches(healer: Dictionary, target: Dictionary) -> bool:
	if healer.get("conditions",{}).get("frozen",false): return false
	match spec(healer).get("heal_area",""):
		"near": return distance(healer.pos,target.pos) <= 1
		"room": return s.rooms.has(healer.pos) and s.rooms.get(target.pos,-1) == s.rooms[healer.pos]
		"floor": return true
	return false

func burst_mochi(bomb: Dictionary, by_player: bool):
	bomb.conditions.bursting = true
	var level: int = spec(bomb).blast
	say("%sがはじけた！" % bomb.kind)
	for ref in combat_actors():
		if not actor_lives(ref) or distance(bomb.pos,ref.actor.pos) > 1: continue
		var hp: int = ref.actor.hp
		var amount: int
		match level:
			1: amount = floori(hp / 4.0)
			2: amount = floori(hp / 3.0)
			3: amount = floori(hp / 2.0)
			_: amount = hp - maxi(1,ceili(hp / 10.0))
		hurt_actor(ref,amount,bomb,"blast",by_player)
	defeat(bomb,by_player)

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
	release_forged(enemy)
	if enemy.get("loot", 0) > 0:
		var stolen := {"kind":"円", "amount":enemy.loot}
		if drop_near(enemy.pos,stolen): say("盗まれた%d円が落ちた。" % enemy.loot)
		else: s.gold += enemy.loot
	if m.has("loot") and rng.randf() < m.loot.chance:
		var ammo := Items.make(m.loot.kind,m.loot.count)
		if drop_near(enemy.pos,ammo): say("%sが落ちた。" % item_name(ammo))
	if not by_player: return
	var gained: int = enemy.get("xp",m.get("xp",0))
	s.xp += gained
	say("%sを倒した！ 経験値＋%d" % [enemy.kind, gained])
	while s.xp >= xp_for(s.level + 1):
		s.level += 1
		s.atk += 1
		s.max_hp = max_hp_for(s.level)
		if s.hp > 0: change_hp(s,HP_PER_LEVEL)
		say("レベル %d に上がった！" % s.level)
	var element := Monsters.family_of(enemy.kind)
	if s.hp <= 0 or not element in ELEMENTS or not gear_spec("剣").get("mastery",false): return
	var kills: int = s.sword_kills.get(element,0) + 1
	s.sword_kills[element] = kills
	if kills == 3:
		match element:
			"zunda":
				change_hp(s,s.max_hp)
				say("宝刀のずんだの力でHPが全回復！")
			"kinako": say("宝刀にきなこの力が宿った！")
			"anko":
				set_effect("sword_anko",31)
				say("宝刀の攻撃力が30ターンの間2倍！")

func can_land_item(at: Vector2i) -> bool:
	if s.get("area")=="field" and at==Expedition.CASTLE_GATE: return false
	return s.walk.has(at) and not s.items.has(at) and not s.get("traps",{}).has(at) and not s.hazards.has(at) and at != s.stairs and enemy_at(at).is_empty() and not extra_actor_at(at)

func drop_near(at: Vector2i, item: Dictionary) -> bool:
	if can_land_item(at):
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
			remove_stored(bundle,i)
			restore_revival()
			return true
	return false

func restore_revival():
	change_hp(s,s.max_hp)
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
	if kind in ["ranged","powder"] and data.get("ranged_guard",false):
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
	if damage >= s.hp and s.hp >= 2 and uses_shield:
		if element == "zunda" or (data.has("grit") and rng.randf() < data.grit):
			damage = s.hp - 1
			say("踏ん張って耐えた！")
	if is_castle() and s.hp > 1 and damage >= s.hp and kind != "hunger" and rng.randf() < .3:
		damage = s.hp-1
		say("根性で耐えた！")
	var lost := -change_hp(s,-damage)
	match kind:
		"hunger": say("空腹で体力が減っている！")
		"powder": say("%sの粉が盾を貫通！ %d ダメージ" % [enemy.kind,lost])
		"recoil": say("%d ダメージを跳ね返された！" % lost)
		"fire": say("炎で %d ダメージ！" % lost)
		"blast": say("爆風で %d ダメージ！" % lost)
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
			enemy_harmed(enemy,back,true)
			say("%d ダメージを跳ね返した！" % back)
	return lost

func descend(house := false) -> bool:
	if s.get("area") == "field": return enter_cave()
	if not can_act(): return false
	s.floor += 1
	s.floor_status.clear()
	s.sword_kills.clear()
	effects.clear()
	generate(house)
	note = "%s　地下 %d 階に下りた。" % [s.dungeon_id,s.floor]
	if house: note = "偽階段だ！　地下%d階はモンスターハウスだ！" % s.floor
	return true

func wait_turn() -> bool:
	if response_pending() or s.hp<=0 or s.get("area") == "field": return false
	note = "その場で足踏みした。"
	end_turn(true)
	return true

func end_turn(force_world := false, landing := Landing.NONE):
	if s.get("area") == "field": return
	if s.hp <= 0:
		finalize_death()
		return
	var advances: bool = force_world or not timed("speed") or s.fast_phase != 0
	if landing != Landing.NONE and Hazards.trigger(self,landing==Landing.DELIBERATE,advances): return
	if not advances:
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
		change_hp(s,natural_recovery(s.max_hp),false)
	s.regen = 0 # 旧版の中断データと互換性を保つために残す。
	# Crystal burns/poison and actors advance once per world turn, never per input or render frame.
	if s.hp>0: process_world_status()
	run_enemies(s.enemies.duplicate())

func response_pending() -> bool:
	return pending_attack.is_valid()

func resolve_response():
	if not response_pending(): return
	delay_enemy_attacks = false
	var strike := pending_attack
	pending_attack = Callable()
	var rest := remaining_enemies
	remaining_enemies = []
	strike.call()
	run_enemies(rest)

func run_enemies(actors: Array):
	for i in actors.size():
		if s.hp <= 0: break
		if not s.enemies.has(actors[i]): continue
		act(actors[i])
		if response_pending():
			remaining_enemies = actors.slice(i+1)
			return
	s.turns += 1
	s.floor_turns += 1
	if s.hp>0 and s.floor_turns % spawn_interval(s.floor) == 0: spawn_floor_enemy(rng)
	s.rng_state = rng.state
	for key in s.timed.keys():
		if not timed(key): s.timed.erase(key)
	if s.hp<=0: finalize_death()

func finalize_death():
	s.hp = 0
	var who: String = s.get("killer", "")
	note = ("%sにやられてしまった…" % who) if who != "" and who != "空腹" else "力尽きてしまった…"
	for path in [save_path, save_path+".bak", save_path+".tmp"]:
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
		for d in DIRS:
			if dist.has(p+d) or not passable(p,d,swim): continue
			dist[p+d] = dist[p]+1
			queue.append(p+d)
	return dist

func adjacent(e: Dictionary, target: Vector2i) -> bool:
	if distance(e.pos,target) != 1: return false
	var m := spec(e)
	return m.get("float",false) or passable(e.pos,target-e.pos,m.get("swim",false))

## Same-room vision extends one tile beyond any edge; a corridor has only a 3×3 local view.
func visible_from(origin: Vector2i, cell: Vector2i) -> bool:
	if distance(origin,cell)<=1: return true
	var rid: int = s.rooms.get(origin,-1)
	if rid<0: return false
	if s.rooms.get(cell,-1)==rid: return true
	for d in DIRS:
		if s.rooms.get(cell+d,-1)==rid: return true
	return false

func vision_visible(cell: Vector2i) -> bool:
	return not s.get("obscured",false) or visible_from(s.pos,cell)

## 小地図の現在視界。部屋から外へつながる通路の先頭だけを入口として扱う。
## 敵の追跡と通常画面の視界設定には影響させない。
func map_in_sight(cell: Vector2i) -> bool:
	var room: int = s.rooms.get(s.pos,-1)
	if room < 0: return distance(s.pos,cell) <= 1
	if s.rooms.has(cell): return s.rooms[cell] == room
	if not s.walk.has(cell): return false
	for d in CARDINALS:
		if s.rooms.get(cell + d,-1) == room: return true
	return false

func reset_exploration():
	s.explored = {}
	reveal_map()

func set_position(cell: Vector2i):
	s.pos = cell
	reveal_map()

func reveal_map():
	if s.rooms.has(s.pos):
		for cell in s.walk:
			if map_in_sight(cell): s.explored[cell] = true
	else:
		s.explored[s.pos] = true
		for d in DIRS:
			var cell: Vector2i = s.pos + d
			if terrain_open(cell,true): s.explored[cell] = true

func nav(goal: Vector2i, swim := false) -> Dictionary:
	var key := Vector3i(goal.x,goal.y,1 if swim else 0)
	if not nav_cache.has(key):
		if nav_cache.size()>=64: nav_cache.clear()
		nav_cache[key] = distances(goal,swim)
	return nav_cache[key]

func setup_patrol(e: Dictionary):
	if e.has("patrol") and not e.patrol.is_empty(): return
	var anchor: Vector2i = e.pos
	var m := spec(e)
	var swim: bool = m.get("swim",false)
	var routes := []
	var rid: int = s.rooms.get(anchor,-1)
	var candidates: Array = s.walk.keys()
	if swim: candidates.append_array(s.water.keys())
	for c in candidates:
		var gap := distance(anchor,c)
		if gap<2 or gap>7 or (rid>=0 and s.rooms.get(c,-1)!=rid): continue
		routes.append(c)
	var other := anchor
	if not routes.is_empty():
		# Stable patrol for this actor, independent of combat RNG and preserved while out chasing.
		var n := posmod(int(e.id)*7919+anchor.x*167+anchor.y*31,routes.size())
		other = routes[n]
	e.patrol = [anchor,other]
	e.patrol_index = 1

func patrol(e: Dictionary):
	setup_patrol(e)
	e.brain = "patrol"
	if e.pos == e.patrol[e.patrol_index]:
		e.patrol_index = (e.patrol_index+1)%e.patrol.size()
	var goal: Vector2i = e.patrol[e.patrol_index]
	approach(e,goal,nav(goal,spec(e).get("swim",false)))

func act(e: Dictionary, first_move := 0):
	if not enemy_can_act(e): return
	setup_patrol(e)
	var m := spec(e)
	var swim: bool = m.get("swim",false)
	var swings: int = m.get("attacks",1)
	var moves := enemy_move_budget(e)
	var hunting: bool = m.get("hunt",false) or e.get("loot",0)>0
	for n in range(first_move,moves):
		if s.hp<=0 or not s.enemies.has(e): return
		var origin: Vector2i = e.pos
		var sees_player: bool = hunting or visible_from(e.pos,s.pos)
		var target: Vector2i = s.pos
		var bait := {}
		var best := distance(e.pos,s.pos) if sees_player else 10000
		if not m.get("prey",false) and not hunting:
			for other in s.enemies:
				if other.id==e.id or not spec(other).get("prey",false) or not visible_from(e.pos,other.pos): continue
				var gap := distance(e.pos,other.pos)
				if gap<best or (gap==best and gap==1):
					best = gap
					bait = other
					target = other.pos
		if sees_player or not bait.is_empty():
			e.brain = "visible"
			if adjacent(e,target):
				if bait.is_empty() and m.get("flank",false) and flank(e): pass
				elif swings<=0: return
				elif delay_enemy_attacks and (bait.is_empty() or vision_visible(e.pos)):
					pending_attack = act.bind(e,n)
					return
				else:
					swings -= 1
					if bait.is_empty(): melee(e)
					else:
						enemy_attack.emit(e,bait.pos)
						enemy_harmed(bait,hit_damage(e.atk,bait.def),false)
			elif bait.is_empty() and m.get("powder",false) and n==0 and powder(e): return
			else: approach(e,target,nav(target,swim))
		else:
			var trail := {}
			for i in range(s.scent.size()-1,-1,-1):
				var mark: Dictionary = s.scent[i]
				if mark.step<=e.get("scent_seen",0) or not visible_from(e.pos,mark.pos): continue
				trail = mark
				break
			if not trail.is_empty() and e.pos==trail.pos:
				e.scent_seen = trail.step
				trail = {}
			if not trail.is_empty():
				e.brain = "scent"
				approach(e,trail.pos,nav(trail.pos,swim))
				if e.pos==trail.pos: e.scent_seen = trail.step
			else: patrol(e)
		if not s.enemies.has(e): return
		if e.pos!=origin:
			enemy_step.emit(e,origin)
			if trigger_enemy_trap(e) and (not s.enemies.has(e) or is_enemy_slow(e)): return
		elif not adjacent(e,target): return

func flank(e: Dictionary) -> bool:
	var d: Vector2i = s.pos - e.pos
	var dest: Vector2i = s.pos + d
	if enemy_at(e.pos-d).is_empty() or not passable(s.pos,d) or not enemy_at(dest).is_empty() or extra_actor_at(dest): return false
	e.pos = dest
	say("%sが地面に潜って後ろへ回り込んだ！" % e.kind)
	return true

func melee(e: Dictionary):
	var m := spec(e)
	enemy_attack.emit(e,s.pos)
	if m.has("steal") and s.gold > 0 and e.get("loot",0)==0:
		var amount := mini(s.gold, m.steal)
		s.gold -= amount
		e.loot = amount
		e.atk *= 1.25
		say("%sが%d円盗んで攻撃力1.25倍！" % [e.kind,amount])
	if m.has("sleep") and not timed("sleep") and not s.floor_status.has("zunda_food") and rng.randf() < .25:
		set_effect("sleep",m.sleep+1)
		say("%sに眠らされた！" % e.kind)
		return
	if m.get("pierce_shield",false) and gear_item("盾").get("kind","") != "木の盾":
		receive_damage(hit_damage(e.atk,s.def),e,"piercing")
	else:
		receive_damage(hit_damage(e.atk,defense()),e,"melee")

## きなこもち：部屋にいる場合だけ、一直線上へ盾の防御を貫通する粉を飛ばす。
func powder(e: Dictionary) -> bool:
	if not s.rooms.has(e.pos) or not visible_from(e.pos,s.pos): return false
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
	if delay_enemy_attacks: pending_attack = powder_hit.bind(e)
	else: powder_hit(e)
	return true

func powder_hit(e: Dictionary):
	enemy_attack.emit(e,s.pos)
	effects.append({"kind":"powder", "from":e.pos, "to":s.pos})
	receive_damage(hit_damage(e.atk,s.def),e,"powder")

func approach(e: Dictionary, target: Vector2i, dist: Dictionary):
	var m := spec(e)
	if m.get("float",false):
		var best := distance(e.pos,target)
		var dest: Vector2i = e.pos
		for d in DIRS:
			var c: Vector2i = e.pos + d
			if in_bounds(c) and c != s.pos and enemy_at(c).is_empty() and not extra_actor_at(c) and distance(c,target) < best:
				best = distance(c,target)
				dest = c
		e.pos = dest
		return
	var here: int = dist.get(e.pos,9999)
	if here==9999: return
	var dest2: Vector2i = e.pos
	for d in DIRS:
		var cell: Vector2i = e.pos + d
		if dist.get(cell,9999) < here and passable(e.pos,d,m.get("swim",false)) and enemy_at(cell).is_empty() and not extra_actor_at(cell) and cell != s.pos:
			dest2 = cell
			here = dist[cell]
	e.pos = dest2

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
		data.version = 3
	if data.get("version") == 3:
		if not data.get("seed") is int or not data.get("turns") is int or not data.get("floor") is int: return {}
		data.area = "dungeon"
		data.dungeon_id = "まんじゅうの洞窟"
		data.world_seed = data.seed
		data.identity_seed = data.seed
		var old_rng := RandomNumberGenerator.new()
		old_rng.seed = data.seed ^ 0x726f6775
		data.rng_state = old_rng.state
		data.biome = Expedition.biome_at(data.floor,data.world_seed)
		data.obscured = false
		data.floor_turns = 0
		data.scent = []
		data.scent_step = 0
		data.traps = {}
		data.npcs = []
		data.allies = []
		# 旧版の回復ゲージは150単位。現在の割合を新しい100単位へ移す。
		if data.get("regen") is int: data.regen = floori(data.regen * 100.0 / 150.0)
		data.version = VERSION
	if data.get("version") == VERSION:
		if not data.has("hazards"): data.hazards = {}
		if not data.has("house_room"): data.house_room = -1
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
		"strength","max_strength","hunger_fraction","fast_phase","world_seed","identity_seed","rng_state","floor_turns","scent_step"]:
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
		if not e.get("xp",0) is int or not e.get("forge",{}) is Dictionary: return {}
		if not e.get("forge_count",0) is int or e.get("forge_count",0) > spec(e).get("smith",0) or e.get("forge_count",0) < e.get("forge",{}).size(): return {}
		for slot in e.get("forge",{}):
			if not slot in SLOTS or not Items.valid(e.forge[slot]) or Items.slot_of(e.forge[slot]) != slot: return {}
	if not data.get("exiled_family","") is String: return {}
	for p in data.rooms:
		if not data.walk.has(p) or not data.rooms[p] is int: return {}
	for p in data.water:
		if not p is Vector2i or not in_bounds(p) or data.walk.has(p): return {}
	if not data.get("explored",{}) is Dictionary: return {}
	for p in data.get("explored",{}):
		if not p is Vector2i or not in_bounds(p) or not is_same(data.explored[p],true): return {}
	if not InventoryRules.valid_state(data): return {}
	var ammo = data.get("ammo_equipped","")
	if not ammo is String or (ammo!="" and not Items.spec(ammo).get("type","") in ["shot","crystal"]): return {}
	if not data.get("area") in ["field","dungeon"] or not data.get("dungeon_id") is String: return {}
	if not data.get("biome") is String or not data.get("obscured") is bool: return {}
	if not data.get("scent") is Array or data.scent.size()>4 or data.scent_step<0 or data.floor_turns<0: return {}
	var prev := -1
	for mark in data.scent:
		if not mark is Dictionary or not mark.get("pos") is Vector2i or not data.walk.has(mark.pos): return {}
		if not mark.get("step") is int or mark.step<=prev or mark.step>data.scent_step: return {}
		prev = mark.step
	if not data.get("traps") is Dictionary: return {}
	for p in data.traps:
		var trap = data.traps[p]
		if not p is Vector2i or not data.walk.has(p) or not trap is Dictionary or data.items.has(p): return {}
		if not trap.get("kind") is String or not trap.get("uses") is int: return {}
		var ts := Items.spec(trap.kind)
		if ts.get("type","")!="trap" or trap.uses<1 or trap.uses>ts.get("uses",0): return {}
	if not Hazards.valid(data): return {}
	for key in ["npcs","allies"]:
		if not data.get(key) is Array: return {}
		for actor in data[key]:
			if not actor is Dictionary or not actor.get("pos") is Vector2i or not in_bounds(actor.pos): return {}
			if not actor.get("hp") is int or not actor.get("max_hp") is int or not actor.get("conditions",{}) is Dictionary: return {}
	for key in data.timed:
		if not data.timed[key] is int: return {}
	for key in data.sword_kills:
		if not key in ELEMENTS or not data.sword_kills[key] is int: return {}
	return data

func suspend() -> bool:
	if response_pending(): return false
	s.rng_state = rng.state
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
	# 探索記録がない旧版と、野原の記録が空だった旧版の中断データに対応する。
	if not s.has("explored") or s.explored.is_empty(): reset_exploration()
	rng.state = s.rng_state
	nav_cache.clear()
	effects.clear()
	note = "冒険を再開した！"
	return true
