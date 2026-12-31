extends RefCounted
## 道具の定義。床落ちの重み・階層と、道具そのものの効果を分離する。
## 攻／防は装備の加算値。印はこの時点では固有の枠数（合成するのは強化値のみ）。
const STAPLE_FOODS := ["小さなまんじゅう","まんじゅう","大きなまんじゅう"]
const CATALOG := {
	"剣": {"type":"weapon", "power":3, "marks":0, "description":"旧版の剣。"},
	"盾": {"type":"shield", "power":2, "marks":0, "description":"旧版の盾。"},
	"木の刃": {"type":"weapon", "power":4, "marks":8, "min":1, "max":50, "weight":36, "rarity":"よく出る", "description":"特殊能力なし。"},
	"ナイフ": {"type":"weapon", "power":7, "marks":12, "min":1, "weight":32, "rarity":"よく出る", "hunger":1, "description":"装備中は満腹度の減りが3分の1。"},
	"ずんだもちの剣": {"type":"weapon", "power":12, "marks":8, "min":5, "weight":18, "rarity":"普通", "slays":["zunda"], "description":"ずんだもち系に2倍ダメージ。"},
	"ダブルソード": {"type":"weapon", "power":10, "marks":4, "min":1, "weight":14, "rarity":"普通", "double":0.25, "description":"25%の確率で追加で半分のダメージ。"},
	"あんこの斧": {"type":"weapon", "power":30, "marks":12, "min":10, "weight":14, "rarity":"普通", "two_handed":true, "hunger":6, "description":"満腹度の減りが2倍。盾と同時に装備できない。"},
	"ピコピコハンマー": {"type":"weapon", "power":4, "marks":15, "min":1, "weight":18, "rarity":"普通", "instakill":["yama","mogu"], "description":"やまー系・モグルン系を一撃で倒す。"},
	"ロングスピア": {"type":"weapon", "power":10, "marks":10, "min":1, "weight":6, "rarity":"少しレア", "reach":2, "description":"体力満タンの時だけ敵を貫通して2マス先まで届く。壁は貫通しない。"},
	"きね": {"type":"weapon", "power":15, "marks":2, "min":1, "weight":1.6, "rarity":"かなりレア", "slays":["zunda","kinako","anko","bomb","king"], "description":"3種の餅・爆弾まんじゅう系・まんじゅうキングに2倍。"},
	"まんじゅうの宝刀": {"type":"weapon", "power":20, "marks":4, "min":15, "weight":0.18, "rarity":"極めてレア", "mastery":true, "description":"3種の餅を各3体：全回復・満タンで粉・攻撃2倍30ターン。"},
	"木の盾": {"type":"shield", "power":3, "marks":10, "min":1, "max":80, "weight":55, "rarity":"一番よく出る", "rustproof":true, "description":"さびない。"},
	"鉄の盾": {"type":"shield", "power":6, "marks":6, "min":1, "weight":18, "rarity":"普通", "description":"特殊能力なし。"},
	"バトルシールド": {"type":"shield", "power":11, "marks":12, "min":1, "weight":16, "rarity":"普通", "half_chance":0.1, "description":"10%の確率で受けるダメージを半減。"},
	"ライオットシールド": {"type":"shield", "power":3, "marks":5, "min":1, "weight":6, "rarity":"少しレア", "ranged_guard":true, "description":"飛び道具と、普通の盾を貫通するきなこの粉を防ぐ。"},
	"パイナップルンの盾": {"type":"shield", "power":4, "marks":4, "min":1, "weight":16, "rarity":"普通", "thorns":true, "description":"攻撃相手に受けたダメージの半分を跳ね返す。"},
	"ずんだの盾": {"type":"shield", "power":8, "marks":9, "min":3, "weight":14, "rarity":"普通", "grit":0.25, "description":"HPが2以上なら致死ダメージに25%で踏ん張る。"},
	"あんこの盾": {"type":"shield", "power":10, "marks":6, "min":3, "weight":14, "rarity":"普通", "resist":["anko"], "factor":[1,2], "description":"あんこもち系からのダメージを半減。"},
	"うす": {"type":"shield", "power":15, "marks":5, "min":1, "weight":2, "rarity":"レア", "resist":["zunda","kinako","anko","bomb","soldier"], "factor":[2,3], "description":"3種の餅・爆弾・まんじゅう兵系からのダメージを2/3。"},
	"まんじゅうの宝盾": {"type":"shield", "power":20, "marks":6, "min":1, "weight":0.35, "rarity":"超レア", "charge":true, "description":"3種の餅から計50ダメージ。最後の属性を15ターン帯びる。"},
	"色玉の盾": {"type":"shield", "power":20, "marks":10, "min":10, "weight":0.35, "rarity":"超レア", "orb_guard":true, "description":"3種の餅からのダメージを25%の確率で無効化。"},
	"小さなまんじゅう": {"type":"food", "food":30, "heal":25, "min":1, "weight":40, "rarity":"とてもよく出る", "description":"満腹度30・HP25回復。"},
	"まんじゅう": {"type":"food", "food":50, "heal":100, "min":1, "weight":28, "rarity":"よく出る", "description":"満腹度50・HP100回復。"},
	"大きなまんじゅう": {"type":"food", "food":100, "heal":200, "min":1, "weight":24, "rarity":"よく出る", "description":"満腹度100・HP200回復。"},
	"ずんだもち": {"type":"food", "food":75, "status":"zunda_food", "min":1, "weight":10, "description":"満腹度75回復。この階で悪い状態変化を防ぐ。"},
	"きなこもち": {"type":"food", "food":75, "status":"kinako_food", "min":1, "weight":10, "description":"満腹度75回復。この階でHP満タンの時、攻撃と一緒に粉が飛ぶ。"},
	"あんこもち": {"type":"food", "food":100, "status":"anko_food", "min":1, "weight":10, "description":"満腹度100回復。この階で受けるダメージを2/3。"},
	"色玉": {"type":"food", "food":100, "revive":true, "min":1, "weight":1.8, "description":"満腹度100回復。持って倒れると消費して全快で復活。"},
	"力のまんじゅう": {"type":"food", "food":20, "strength":1, "min":1, "weight":8, "description":"満腹度20回復。ちからの上限と現在値が1上がる。"},
	"スピードアップのまんじゅう": {"type":"food", "food":20, "status":"speed", "turns":10, "min":1, "weight":7, "description":"満腹度20回復。10ターンの間、1ターンに2回行動。"},
	"すいみんまんじゅう": {"type":"food", "food":20, "status":"sleep", "turns":5, "min":1, "weight":7, "description":"満腹度20回復。5ターン眠る。"},
	"保護のまんじゅう": {"type":"food", "food":50, "status":"protection", "turns":20, "min":1, "weight":5, "description":"満腹度50回復。20ターンの間、空腹以外のダメージを防ぐ。"},
	"ワープまんじゅう": {"type":"food", "food":20, "status":"warp", "min":1, "weight":7, "description":"満腹度20回復。別の部屋の空いた床へ移動。"},
	"きなこ": {"type":"shot", "damage":10, "range":20, "stack":6, "min":1, "weight":20, "rarity":"普通", "description":"射程20。最初の敵に固定10ダメージ。"},
	"大きなきなこ": {"type":"shot", "damage":20, "range":40, "stack":6, "min":20, "weight":14, "description":"射程40。最初の敵に固定20ダメージ。"},
	"くさ": {"type":"shot", "damage":20, "range":0, "pierce":true, "stack":4, "min":10, "weight":6, "rarity":"少しレア", "description":"ダンジョンの端まで壁と敵を貫通。固定20ダメージ。"},
	"魔法の結晶": {"type":"crystal", "crystal":"magic", "damage":15, "range":20, "stack":10, "min":1, "weight":18, "description":"当たった敵に固定15ダメージ。"},
	"氷の結晶": {"type":"crystal", "crystal":"ice", "range":20, "stack":5, "min":1, "weight":18, "description":"敵を凍らせる。ダメージか場所替えで解けるが、命中から15ターンは鈍足。"},
	"入れ替えの結晶": {"type":"crystal", "crystal":"swap", "range":20, "stack":6, "min":1, "weight":18, "description":"命中した敵と自分の位置を交換する。"},
	"毒の結晶": {"type":"crystal", "crystal":"poison", "range":20, "stack":7, "min":10, "weight":12, "description":"敵を10ターン鈍足にする。毎ターン10ダメージ、計10回。"},
	"炎の結晶": {"type":"crystal", "crystal":"flame", "range":20, "stack":8, "min":1, "weight":18, "description":"隣り合う敵・自分・NPC・仲間に延焼。20ダメージの後、5ダメージ×10ターン。"},
	"ワープの結晶": {"type":"crystal", "crystal":"warp", "range":20, "stack":6, "min":1, "weight":18, "description":"衝突地点へワープ。壁や敵のマスには入らず、その手前に着地する。"},
	"ずんだわな": {"type":"trap", "trap":"zunda", "uses":3, "min":1, "weight":16, "description":"置いて設置。踏んだ敵を食料のずんだもちに変える（3回）。"},
	"きなこわな": {"type":"trap", "trap":"kinako", "uses":5, "min":6, "weight":12, "description":"置いて設置。踏んだ敵に固定50ダメージ（5回）。"},
	"あんこわな": {"type":"trap", "trap":"anko", "uses":3, "min":15, "weight":12, "description":"置いて設置。踏んだ敵を永久鈍足にする。ボスは15ターン（3回）。"},
	"バンドル": {"type":"bundle", "capacity":3, "min":1, "weight":13, "description":"道具を3つ出し入れできる。他のバンドルは入らない。"},
	"大きなバンドル": {"type":"bundle", "capacity":6, "min":1, "weight":8, "description":"道具を6つ出し入れできる。他のバンドルは入らない。"},
	"魔法のバンドル": {"type":"bundle", "capacity":4, "magic":true, "min":1, "weight":5, "description":"入れた道具が、レア度に関係なく別の道具に変化。"},
	"識別のバンドル": {"type":"bundle", "capacity":3, "identify":true, "min":1, "weight":7, "description":"入れた道具を識別する。のぞくと中身を使ったり取り出したりできる。"},
	"合成のバンドル": {"type":"bundle", "capacity":5, "merge":true, "min":1, "weight":1.2, "rarity":"かなりレア", "description":"最初の同種装備に強化値を加える。計5回入れられる。"},
	"ローンの葉っぱ": {"type":"leaf","leaf":"damage","min":1,"weight":40,"description":"部屋と入口の敵全員に45ダメージ。通路では周囲1マスに届く。"},
	"ほろらるの葉っぱ": {"type":"leaf","leaf":"ice","min":1,"weight":17,"description":"部屋と入口の敵全員を凍らせる。通路では周囲1マスに届く。"},
	"黄金の葉っぱ": {"type":"leaf","leaf":"gold","min":1,"weight":17,"description":"装備中の剣と盾の強化値が80％で＋1、20％で＋3される。"},
	"呪いの葉っぱ": {"type":"leaf","leaf":"curse","min":20,"weight":0.7,"description":"投げて当てた一族の出現を封じる。別の一族を封じると前の呪いは解ける。読むと消える。"},
}

static func spec(kind: String) -> Dictionary:
	return CATALOG.get(kind, {})

static func type_of(item: Dictionary) -> String:
	return spec(item.get("kind","")).get("type", "")

static func slot_of(item: Dictionary) -> String:
	match type_of(item):
		"weapon": return "剣"
		"shield": return "盾"
	return ""

static func name_of(item: Dictionary) -> String:
	var kind: String = item.kind
	if kind == "円": return "%d円" % item.amount
	var data := spec(kind)
	var type: String = data.get("type", "")
	if not item.get("known", true) and type in ["weapon","shield"]: return kind
	if type in ["shot","crystal"]: return "%s ×%d" % [kind, item.count]
	if type == "bundle": return "%s [%d/%d]" % [kind, item.used, data.capacity]
	var plus: int = item.get("plus", 0)
	return "%s%+d" % [kind, plus] if plus != 0 else kind

static func make(kind: String, amount := 0) -> Dictionary:
	var data := spec(kind)
	match data.get("type", ""):
		"weapon", "shield": return {"kind":kind, "plus":amount}
		"shot", "crystal": return {"kind":kind, "count":amount if amount > 0 else data.stack}
		"bundle": return {"kind":kind, "contents":[], "used":0}
	return {"kind":kind}

static func random_floor_item(rng: RandomNumberGenerator, floor_number: int, category := "", no_staples := false) -> Dictionary:
	var weights := {}
	var total := 0.0
	for kind in CATALOG:
		if no_staples and kind in STAPLE_FOODS: continue
		var data: Dictionary = CATALOG[kind]
		if not data.has("weight") or floor_number < data.min or floor_number > data.get("max", 99999999):
			continue
		if category != "" and data.type != category: continue
		weights[kind] = float(data.weight)
		total += weights[kind]
	var roll := rng.randf() * total
	for kind in weights:
		roll -= weights[kind]
		if roll < 0: return floor_instance(rng, kind, floor_number)
	if weights.is_empty(): return {}
	return floor_instance(rng, weights.keys()[-1], floor_number)

static func floor_instance(rng: RandomNumberGenerator, kind: String, _floor_number: int) -> Dictionary:
	var item := make(kind)
	if slot_of(item) != "":
		var roll := rng.randi_range(0,99)
		item.plus = 0 if roll < 65 else (1 if roll < 85 else (2 if roll < 95 else 3))
		item.known = false
	return item

static func magic_result(rng: RandomNumberGenerator, original: Dictionary, no_staples := false) -> Dictionary:
	var kinds := []
	for kind in CATALOG:
		if no_staples and kind in STAPLE_FOODS: continue
		var data: Dictionary = CATALOG[kind]
		# 魔法だけは出現階・重みを無視。それ自体とバンドルには化けない。
		if data.has("weight") and data.type != "bundle" and kind != original.kind:
			kinds.append(kind)
	return make(kinds[rng.randi_range(0, kinds.size() - 1)])

static func valid(item: Variant, nested := false, ground := false) -> bool:
	if not item is Dictionary or not item.get("kind") is String: return false
	if item.kind == "円": return ground and item.get("amount") is int and item.amount > 0
	var data := spec(item.kind)
	if data.is_empty() or not item.get("known", true) is bool: return false
	if item.has("quick") and (not nested or not data.type in ["shot","crystal"] or not item.quick is bool): return false
	if item.has("merge_slots") and (not nested or not data.type in ["weapon","shield"] or not item.merge_slots is int or item.merge_slots < 2 or item.merge_slots > 5): return false
	match data.type:
		"weapon", "shield": return item.get("plus") is int
		"shot", "crystal": return item.get("count") is int and item.count > 0
		"bundle":
			if nested or not item.get("contents") is Array or not item.get("used") is int: return false
			if item.used < item.contents.size() or item.used > data.capacity: return false
			if not data.get("merge",false) and item.used != item.contents.size(): return false
			var slots := 0
			for content in item.contents:
				if not valid(content, true): return false
				if ground and content.get("quick",false): return false
				slots += content.get("merge_slots",1)
			if slots > item.used: return false
			return true
		"food", "trap", "leaf": return true
	return false
