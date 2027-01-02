extends RefCounted
## 冒険者が踏む床の罠。持ち物から設置する敵用の罠 (s.traps) とは別に管理する。
const SPIN := "グルグルスイッチ"
const MEOW := "猫の鳴き声"
const WARP := "やま―スイッチ"
const GLUE := "ねばねばの罠"
const STAIRS := "偽階段"
const FLOORS := {SPIN:[1,300], MEOW:[5,150], WARP:[1,300], GLUE:[1,300], STAIRS:[37,60]}
const STATUS := {SPIN:["confusion",3], MEOW:["weakened",25], GLUE:["stuck",5]}
const INFINITE := -1
const MIN_COUNT := 3
const MAX_COUNT := 5

static func available(kind: String, depth: int) -> bool:
	return FLOORS.has(kind) and depth >= FLOORS[kind][0] and depth <= FLOORS[kind][1]

static func room_floor(s: Dictionary, p: Vector2i) -> bool:
	if not s.rooms.has(p) or not s.walk.has(p): return false
	# 通路の端だけでなく、そのすぐ内側の出入口も空ける。
	for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		if s.walk.has(p+d) and not s.rooms.has(p+d): return false
	return true

static func place(g, gen: RandomNumberGenerator):
	var s: Dictionary = g.s
	var choices := FLOORS.keys().filter(func(kind): return available(kind,s.floor))
	if choices.is_empty(): return
	var cells := []
	for p in s.rooms:
		if p != s.pos and room_floor(s,p) and g.can_land_item(p): cells.append(p)
	for i in mini(cells.size(),gen.randi_range(MIN_COUNT,MAX_COUNT)):
		var p: Vector2i = cells.pop_at(gen.randi_range(0,cells.size()-1))
		var kind: String = choices[gen.randi_range(0,choices.size()-1)]
		var uses := gen.randi_range(2,4)
		if kind == WARP: uses = INFINITE
		if kind == STAIRS:
			uses = 1
			choices.erase(kind)
		s.hazards[p] = {"kind":kind, "uses":uses, "visible":kind == STAIRS}

static func reveal(g, p: Vector2i):
	var trap: Dictionary = g.s.hazards.get(p,{})
	if trap.is_empty() or trap.visible: return
	trap.visible = true
	g.say("%sを見つけた！" % trap.kind)

## true は階移動完了。到着直後に次の階の敵を行動させない。
static func trigger(g, deliberate: bool, advances: bool) -> bool:
	var s: Dictionary = g.s
	var trap: Dictionary = s.hazards.get(s.pos,{})
	if trap.is_empty() or (not deliberate and g.rng.randi_range(1,5) == 5): return false
	trap.visible = true
	var kind: String = trap.kind
	if trap.uses != INFINITE:
		trap.uses -= 1
		if trap.uses == 0: s.hazards.erase(s.pos)
	if kind == STAIRS:
		g.descend(true)
		return true
	g.say("%sを踏んだ！" % kind)
	if kind == WARP:
		var targets: Array = g.warp_targets()
		if targets.is_empty():
			g.say("移動先がない。")
		else:
			g.set_position(targets[g.rng.randi_range(0,targets.size()-1)])
			g.say("別の部屋に飛ばされた！")
	elif s.floor_status.has("zunda_food"):
		g.say("ずんだもちの力で防いだ！")
	else:
		# 発動した手番を除く。倍速の前半は世界のターンが進まない。
		g.set_effect(STATUS[kind][0], STATUS[kind][1] + int(advances))
		match kind:
			SPIN: g.say("3ターン混乱した！")
			MEOW: g.say("25ターン攻撃力が75％に下がった！")
			GLUE: g.say("5ターン、足が床にくっついた！")
	if trap.uses == 0: g.say("罠が壊れた。")
	return false

static func valid(s: Dictionary) -> bool:
	if not s.get("hazards") is Dictionary or not s.get("house_room") is int: return false
	if s.house_room != -1 and (s.area != "dungeon" or not s.house_room in s.rooms.values()): return false
	for p in s.hazards:
		if s.area != "dungeon" or not p is Vector2i or not room_floor(s,p): return false
		if s.items.has(p) or s.traps.has(p) or p == s.stairs: return false
		var t = s.hazards[p]
		if not t is Dictionary or not t.get("kind") is String or not available(t.kind,s.floor): return false
		if not t.get("uses") is int or not t.get("visible") is bool: return false
		match t.kind:
			WARP:
				if t.uses != INFINITE: return false
			STAIRS:
				if t.uses != 1 or not t.visible: return false
			_:
				if t.uses < 1 or t.uses > 4: return false
	return true
