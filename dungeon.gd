extends RefCounted

const Monsters = preload("res://monsters.gd")
const SIZE := Vector2i(39, 27)
const DIRS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP,
	Vector2i(1,1), Vector2i(-1,1), Vector2i(-1,-1), Vector2i(1,-1)]
const BONUS := {"剣": 3, "盾": 2}
const VERSION := 2
## そのレベルに到達するのに必要な累計経験値（index = レベル-1）。
const XP_TABLE := [0, 10, 30, 60, 100, 150, 230, 330, 470, 670, 950, 1350, 1900, 2600, 3500,
	4600, 6000, 7700, 9800, 12500, 16000, 20500, 26000, 33000, 42000, 53000, 66000, 82000, 100000, 120000]
const BASE_HP := 15
const HP_PER_LEVEL := 3
const SIGHT := 12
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
	return Monsters.MONSTERS.get(enemy.kind, Monsters.MONSTERS["ずんだもち"])

static func item_name(item: Dictionary) -> String:
	if item.kind == "円": return "%d円" % item.amount
	var plus: int = item.get("plus", 0)
	if plus == 0: return item.kind
	return "%s%+d" % [item.kind, plus]

func start(seed_value: int = randi()):
	s = {"version": VERSION, "floor": 1, "level": 1, "xp": 0, "hp": BASE_HP, "max_hp": BASE_HP,
		"food": 1000, "max_food": 1000, "atk": 4, "def": 1, "turns": 0, "regen": 0, "gold": 0,
		"conditions": {}, "bag": [], "gear": {"剣": -1, "盾": -1}, "face": Vector2i.DOWN,
		"seed": seed_value, "next_id": 1}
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
	s.items = {}
	s.enemies = []
	var centers := []
	var rooms := {}
	for row in 3:
		for col in 3:
			var c := Vector2i(6 + col*13 + gen.randi_range(-1,1), 4 + row*9 + gen.randi_range(-1,1))
			var rx := gen.randi_range(3, 4)
			var ry := gen.randi_range(2, 3)
			for y in range(maxi(1,c.y-ry), mini(SIZE.y-1, c.y+ry+1)):
				for x in range(c.x-rx, c.x+rx+1):
					s.walk[Vector2i(x,y)] = true
					rooms[Vector2i(x,y)] = true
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
	var free := []
	for cell in s.walk:
		if cell != s.stairs and distance(s.pos,cell) > 5:
			free.append(cell)
	var take_free := func(): return free.pop_at(gen.randi_range(0, free.size()-1))
	# 1階の最初の部屋では、拾い方を両方すぐに試せるようにする。
	if s.floor == 1:
		s.items[s.pos + Vector2i(2,0)] = {"kind": "剣", "plus": 0}
		s.items[s.pos + Vector2i(-1,-2)] = {"kind": "盾", "plus": 0}
	else:
		for item in BONUS:
			s.items[take_free.call()] = {"kind": item, "plus": 0}
	for i in gen.randi_range(1, 3):
		s.items[take_free.call()] = {"kind": "円", "amount": gen.randi_range(20, 60) + s.floor * 15}
	var roster := Monsters.roster(s.floor)
	for i in mini(5 + s.floor - 1, 12):
		var kind: String = roster[gen.randi_range(0, roster.size()-1)]
		var p: Vector2i = take_free.call()
		if Monsters.MONSTERS[kind].get("blocker", false):
			# とおせんりゅう枠は通路の上に陣取る。
			var corridor := free.filter(func(c): return not rooms.has(c))
			if not corridor.is_empty():
				free.append(p)
				p = corridor[gen.randi_range(0, corridor.size()-1)]
				free.erase(p)
		spawn(kind, p)
	if s.floor == 1:
		s.enemies[0].pos = s.pos + Vector2i(3,-1)

func tunnel(a: Vector2i, b: Vector2i, horizontal: bool):
	while a != b:
		if (horizontal and a.x != b.x) or a.y == b.y:
			a.x += signi(b.x-a.x)
		else:
			a.y += signi(b.y-a.y)
		s.walk[a] = true

func distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x-b.x),absi(a.y-b.y))

func passable(p: Vector2i, d: Vector2i) -> bool:
	if not s.walk.has(p+d): return false
	return not (d.x and d.y) or (s.walk.has(p+Vector2i(d.x,0)) and s.walk.has(p+Vector2i(0,d.y)))

func in_bounds(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < SIZE.x and p.y < SIZE.y

func enemy_at(p: Vector2i) -> Dictionary:
	for enemy in s.enemies:
		if enemy.pos == p: return enemy
	return {}

func gear_item(kind: String) -> Dictionary:
	var slot: int = s.gear[kind]
	return s.bag[slot] if slot >= 0 else {}

func gear_bonus(kind: String) -> int:
	var item := gear_item(kind)
	return BONUS[kind] + item.get("plus", 0) if not item.is_empty() else 0

func attack_power() -> int:
	return maxi(1, s.atk + gear_bonus("剣"))

func defense() -> int:
	return maxi(0, s.def + gear_bonus("盾"))

## 防御力1ごとに約6%軽減する掛け算式。
func hit_damage(atk: int, def: int) -> int:
	var value := atk * pow(15.0/16.0, def)
	if spread: value *= rng.randf_range(.875, 1.125)
	return maxi(1, roundi(value))

func say(text: String):
	note = text if note == "" else note + "　" + text
	# メッセージ欄に収まるよう、古い文から捨てる。
	while note.length() > 46 and note.contains("　"):
		note = note.substr(note.find("　") + 1)

func take() -> bool:
	if not s.items.has(s.pos):
		note = "足元には何もない。"
		return false
	var item: Dictionary = s.items[s.pos]
	if item.kind == "円":
		s.gold += item.amount
		s.items.erase(s.pos)
		note = "%d円を拾った。" % item.amount
		return true
	if s.bag.size() >= 20:
		note = "持ち物がいっぱいだ。"
		return false
	s.bag.append(item)
	s.items.erase(s.pos)
	note = item_name(item) + "を拾った。I で持ち物を開いて装備しよう。"
	return true

func equip(index: int):
	var item: Dictionary = s.bag[index]
	var remove: bool = s.gear[item.kind] == index
	s.gear[item.kind] = -1 if remove else index
	note = item_name(item) + ("を外した。" if remove else "を装備した！")
	end_turn()

func move(d: Vector2i, dash: bool) -> bool:
	s.face = d
	if not passable(s.pos,d) or not enemy_at(s.pos+d).is_empty(): return false
	s.pos += d
	note = ""
	if s.items.has(s.pos):
		if dash: note = "足元に%sがある。I → 足元 で拾える。" % item_name(s.items[s.pos])
		else: take()
	end_turn()
	return true

func attack() -> bool:
	note = ""
	var enemy := enemy_at(s.pos + s.face)
	var hit := not enemy.is_empty() and passable(s.pos,s.face)
	if hit:
		var m := spec(enemy)
		var dmg := hit_damage(attack_power(), enemy.def)
		enemy.hp -= dmg
		say("%sに %d ダメージ！" % [enemy.kind, dmg])
		if m.get("blocker", false): enemy.awake = true
		if m.has("rust") and s.gear["剣"] >= 0 and rng.randf() < .5:
			gear_item("剣").plus -= m.rust
			say("剣の強化値が %d 下がった！" % m.rust)
		if m.has("thorns"):
			var back: int = dmg * m.thorns[0] / m.thorns[1]
			if back > 0:
				s.hp -= back
				say("%d ダメージを跳ね返された！" % back)
				if s.hp <= 0: s.killer = enemy.kind
		if enemy.hp <= 0: defeat(enemy)
	else: note = "空振りした。"
	end_turn()
	return hit

func defeat(enemy: Dictionary):
	var m := spec(enemy)
	s.enemies.erase(enemy)
	s.xp += m.xp
	say("%sを倒した！ 経験値＋%d" % [enemy.kind, m.xp])
	if enemy.get("loot", 0) > 0:
		drop_gold(enemy.pos, enemy.loot)
		say("盗まれた%d円が落ちた。" % enemy.loot)
	while s.xp >= xp_for(s.level + 1):
		s.level += 1
		s.atk += 1
		s.max_hp = max_hp_for(s.level)
		s.hp = mini(s.hp + HP_PER_LEVEL, s.max_hp)
		say("レベル %d に上がった！" % s.level)

func drop_gold(at: Vector2i, amount: int):
	# 落とす場所がふさがっていれば近くの空いた床を探す。
	for r in 4:
		for y in range(-r, r+1):
			for x in range(-r, r+1):
				var p := at + Vector2i(x, y)
				if s.walk.has(p) and not s.items.has(p) and p != s.stairs:
					s.items[p] = {"kind": "円", "amount": amount}
					return
	s.gold += amount

func descend():
	s.floor += 1
	generate()
	note = "まんじゅうの洞窟　地下 %d 階に下りた。" % s.floor

func end_turn():
	s.turns += 1
	s.food = maxi(s.food-1, 0)
	if s.food == 0:
		s.conditions["空腹"] = true
		s.hp -= 1
		say("空腹で体力が減っている！")
		if s.hp <= 0: s.killer = "空腹"
	elif s.hp < s.max_hp and s.hp > 0:
		# 自然回復：最大HP15なら約10ターンに1回復。
		s.regen += s.max_hp
		while s.regen >= 150:
			s.regen -= 150
			s.hp = mini(s.hp + 1, s.max_hp)
	else: s.regen = 0
	# このターンの全モンスター共通の距離マップ。
	var dist := {s.pos: 0}
	var queue := [s.pos]
	var i := 0
	while i < queue.size():
		var p: Vector2i = queue[i]
		i += 1
		if dist[p] >= SIGHT: continue
		for d in DIRS:
			if dist.has(p+d) or not passable(p,d): continue
			dist[p+d] = dist[p]+1
			queue.append(p+d)
	for e in s.enemies.duplicate():
		if s.hp <= 0: break
		if s.enemies.has(e): act(e, dist)
	if s.hp <= 0:
		s.hp = 0
		var who: String = s.get("killer", "")
		note = ("%sにやられてしまった…" % who) if who != "" and who != "空腹" else "力尽きてしまった…"
		for path in [save_path, save_path+".bak"]:
			if FileAccess.file_exists(path): DirAccess.remove_absolute(path)

func adjacent(e: Dictionary) -> bool:
	if distance(e.pos, s.pos) != 1: return false
	return spec(e).get("float", false) or passable(e.pos, s.pos - e.pos)

func act(e: Dictionary, dist: Dictionary):
	var m := spec(e)
	var speed: String = m.get("speed", "normal")
	if speed == "slow" and s.turns % 2 == 1: return
	var moves := 2 if speed in ["fast1", "fast2"] else 1
	var swings := 2 if speed == "fast2" else 1
	for n in moves:
		if s.hp <= 0: return
		if m.get("blocker", false):
			# 通路をふさぐだけ。攻撃されると反撃するが、決して動かない。
			if e.get("awake", false) and adjacent(e): melee(e)
			return
		if e.get("flee", false):
			flee(e, dist)
			continue
		if adjacent(e):
			if swings <= 0: return
			swings -= 1
			melee(e)
			if e.get("flee", false): return
		else:
			if m.get("powder", false) and n == 0 and powder(e): return
			approach(e, dist)

func melee(e: Dictionary):
	var m := spec(e)
	if m.has("steal") and s.gold > 0:
		var amount := mini(s.gold, m.steal)
		s.gold -= amount
		e.loot = e.get("loot", 0) + amount
		e.flee = true
		say("%sに %d円 盗まれた！" % [e.kind, amount])
		# 盗んだら離れた場所へワープして逃げる。
		var spots := []
		for c in s.walk:
			if distance(c, s.pos) > 6 and enemy_at(c).is_empty(): spots.append(c)
		if not spots.is_empty(): e.pos = spots[rng.randi_range(0, spots.size()-1)]
		return
	var dmg := hit_damage(e.atk, defense())
	s.hp -= dmg
	say("%sの攻撃！ %d ダメージ" % [e.kind, dmg])
	if s.hp <= 0: s.killer = e.kind

## きなこもち：一直線上なら盾を貫通する粉を飛ばす。
func powder(e: Dictionary) -> bool:
	var delta: Vector2i = s.pos - e.pos
	var d := Vector2i(signi(delta.x), signi(delta.y))
	var reach := distance(e.pos, s.pos)
	if reach < 2 or reach > 8: return false
	if delta.x != 0 and delta.y != 0 and absi(delta.x) != absi(delta.y): return false
	var p: Vector2i = e.pos
	for k in reach:
		if not passable(p, d): return false
		p += d
		if p != s.pos and not enemy_at(p).is_empty(): return false
	if rng.randf() >= .5: return false
	var dmg := hit_damage(e.atk, s.def)
	s.hp -= dmg
	effects.append({"kind": "powder", "from": e.pos, "to": s.pos})
	say("%sが粉を飛ばした！ 盾を貫通して %d ダメージ" % [e.kind, dmg])
	if s.hp <= 0: s.killer = e.kind
	return true

func approach(e: Dictionary, dist: Dictionary):
	if spec(e).get("float", false):
		# 壁を抜けて一直線に寄ってくる。
		if distance(e.pos, s.pos) > SIGHT: return
		var best := distance(e.pos, s.pos)
		var dest: Vector2i = e.pos
		for d in DIRS:
			var c: Vector2i = e.pos + d
			if in_bounds(c) and c != s.pos and enemy_at(c).is_empty() and distance(c, s.pos) < best:
				best = distance(c, s.pos)
				dest = c
		e.pos = dest
		return
	var here: int = dist.get(e.pos, 99)
	if here > SIGHT: return
	var dest2: Vector2i = e.pos
	for d in DIRS:
		var cell: Vector2i = e.pos+d
		if dist.get(cell,99) < here and passable(e.pos,d) and enemy_at(cell).is_empty() and cell != s.pos:
			dest2 = cell
			here = dist[cell]
	e.pos = dest2

func flee(e: Dictionary, dist: Dictionary):
	var here: int = dist.get(e.pos, 99)
	if here > SIGHT: return
	var dest: Vector2i = e.pos
	for d in DIRS:
		var cell: Vector2i = e.pos+d
		if dist.get(cell, 99) > here and dist.has(cell) and passable(e.pos,d) and enemy_at(cell).is_empty():
			dest = cell
			here = dist[cell]
	e.pos = dest

func has_save() -> bool:
	return FileAccess.file_exists(save_path) or FileAccess.file_exists(save_path+".bak")

## 旧形式（version 1）の中断データを今の形式に直す。
func migrate(data: Dictionary) -> Dictionary:
	if data.get("version") != 1: return data
	var bag := []
	for item in data.get("bag", []): bag.append({"kind": item, "plus": 0})
	var items := {}
	for p in data.get("items", {}): items[p] = {"kind": data.items[p], "plus": 0}
	var next := 1
	for e in data.get("enemies", []):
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
	if data.get("level") is int and data.get("xp") is int:
		data.xp = xp_for(data.level) + data.xp
		data.max_hp = max_hp_for(data.level)
		if data.get("hp") is int: data.hp = mini(data.hp, data.max_hp)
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
	for key in ["floor","level","xp","hp","max_hp","food","max_food","turns","atk","def","seed","gold","regen","next_id"]:
		if not data.get(key) is int: return {}
	for key in ["walk","items","gear","conditions"]:
		if not data.get(key) is Dictionary: return {}
	if not data.has_all(["pos","face","stairs","bag","enemies"]): return {}
	if not data.bag is Array or not data.enemies is Array: return {}
	if not data.walk.has_all([data.pos,data.stairs]) or not data.face in DIRS: return {}
	for item in data.bag:
		if not item is Dictionary or not item.get("kind") in BONUS or not item.get("plus") is int: return {}
	for p in data.items:
		var item = data.items[p]
		if not data.walk.has(p) or not item is Dictionary or not item.has("kind"): return {}
	for kind in BONUS:
		var slot = data.gear.get(kind)
		if not slot is int or slot < -1 or slot >= data.bag.size(): return {}
		if slot >= 0 and data.bag[slot].kind != kind: return {}
	for e in data.enemies:
		if not e is Dictionary or not e.has_all(["id","kind","pos","hp","max_hp","atk","def","conditions"]): return {}
		if not Monsters.MONSTERS.has(e.kind) or not in_bounds(e.pos): return {}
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
	note = "冒険を再開した！"
	return true
