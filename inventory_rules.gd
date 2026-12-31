extends RefCounted
## 冒険の間だけの「見た目」「メモ」「識別」を、道具の種類・強化値から分離する。
const Items = preload("res://items.gd")
const STAPLES := ["円", "小さなまんじゅう", "まんじゅう", "大きなまんじゅう"]
const SUFFIX := {"food":"まんじゅう", "shot":"きなこ", "crystal":"結晶", "bundle":"バンドル", "trap":"わな", "leaf":"葉っぱ"}
const WORDS := ["琥珀", "こがね", "夕凪", "あかね", "若草", "雨音", "白波", "薄氷", "木漏れ日", "朝露", "冬空", "さざ波", "山吹", "夕霧", "銀砂", "紫紺", "星影", "瑠璃", "千草", "月影", "東雲", "虹色", "風花", "青磁"]
const UNKNOWN := "ffe079"
const NAMED := "92ead2"
const KNOWN := "fff0cc"
const MAX_ALIAS := 16
var cached_seed: int
var appearances := {}

func appearance(seed_value: int, kind: String, category: String) -> String:
	if appearances.is_empty() or seed_value != cached_seed:
		cached_seed = seed_value
		appearances.clear()
		for group in SUFFIX:
			var dice := RandomNumberGenerator.new()
			dice.seed = seed_value ^ String(group).hash()
			var words := WORDS.duplicate()
			for i in range(words.size()-1, 0, -1):
				var j := dice.randi_range(0, i)
				var tmp = words[i]; words[i] = words[j]; words[j] = tmp
			var kinds := Items.CATALOG.keys(); kinds.sort()
			var idx := 0
			for id in kinds:
				if id not in STAPLES and Items.CATALOG[id].type == group:
					var serial := "" if idx < words.size() else str(1 + idx / words.size())
					appearances[id] = "%s%sの%s" % [words[idx % words.size()], serial, SUFFIX[group]]
					idx += 1
	return appearances.get(kind, "不思議な" + str(SUFFIX.get(category, "道具")))

static func known(s: Dictionary, item: Dictionary) -> bool:
	if item.is_empty(): return false
	if item.kind in STAPLES: return true
	if Items.slot_of(item) != "": return item.get("known", true)
	return item.get("known", false) or s.get("identified_kinds", {}).get(item.kind, false)

static func can_name(s: Dictionary, item: Dictionary) -> bool:
	if Items.type_of(item) == "bundle": return true
	return not item.is_empty() and Items.slot_of(item) == "" and not known(s,item)

func display(s: Dictionary, item: Dictionary) -> String:
	if item.is_empty(): return ""
	if item.kind == "円": return "%d円" % item.amount
	var kind: String = item.kind
	var type := Items.type_of(item)
	if Items.slot_of(item) != "":
		return "%s%+d" % [kind,item.get("plus",0)] if known(s,item) else kind
	var label: String = s.get("user_names",{}).get(kind, "") if can_name(s,item) else ""
	if label == "":
		label = kind if known(s,item) else appearance(s.get("identity_seed",s.get("seed",0)),kind,type)
	if type in ["shot","crystal"]: return "%s ×%d" % [label,item.count]
	if type == "bundle": return "%s [%d/%d]" % [label,item.used,Items.spec(kind).capacity]
	return label

static func color(s: Dictionary, item: Dictionary) -> String:
	if can_name(s,item) and s.get("user_names",{}).has(item.kind): return NAMED
	return KNOWN if known(s,item) else UNKNOWN

static func identify(s: Dictionary, item: Dictionary):
	if Items.slot_of(item) != "":
		item.known = true
	elif Items.type_of(item) != "bundle" and not item.kind in STAPLES:
		if not s.has("identified_kinds"): s.identified_kinds = {}
		s.identified_kinds[item.kind] = true
		if s.has("user_names"): s.user_names.erase(item.kind)

static func acceptable_alias(text: String) -> bool:
	if text.length() > MAX_ALIAS: return false
	for c in text:
		var u: int = c.unicode_at(0)
		if u < 32 or (u >= 127 and u < 160) or u in [0x2028,0x2029]: return false
	return true

static func assign(s: Dictionary, item: Dictionary, text: String) -> bool:
	if not can_name(s,item) or not acceptable_alias(text): return false
	var name_text := text.strip_edges()
	if not s.has("user_names"): s.user_names = {}
	if name_text.is_empty(): s.user_names.erase(item.kind)
	else: s.user_names[item.kind] = name_text
	return true

static func valid_state(s: Dictionary) -> bool:
	for key in ["user_names","identified_kinds"]:
		if not s.get(key,{}) is Dictionary: return false
		for kind in s.get(key,{}):
			if not kind is String or not Items.CATALOG.has(kind): return false
			var v = s[key][kind]
			if key == "user_names" and (not v is String or not acceptable_alias(v)): return false
			if key == "identified_kinds" and not v is bool: return false
	return true
