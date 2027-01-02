extends RefCounted
## 設定は冒険と独立。中断データを消費しても次の冒険で同じ値を使う。
const SLOW_TIME := .285
const FAST_TIME := .16
const SLOW_DASH := .105
const FAST_DASH := .065
var path := "user://game_options.cfg"
var opacity := 25
var fast := false
var grid := false

func restore():
	var cfg := ConfigFile.new()
	if path.is_empty() or cfg.load(path) != OK: return
	var value = cfg.get_value("display","opacity",25)
	opacity = clampi(value,0,100) if value is int else 25
	grid = is_same(cfg.get_value("display","grid",false),true)
	fast = is_same(cfg.get_value("display","fast",false),true)

func save() -> bool:
	if path.is_empty(): return true
	var cfg := ConfigFile.new()
	cfg.set_value("display","opacity",opacity)
	cfg.set_value("display","fast",fast)
	cfg.set_value("display","grid",grid)
	return cfg.save(path) == OK

func duration(dashing := false) -> float:
	if dashing: return FAST_DASH if fast else SLOW_DASH
	return FAST_TIME if fast else SLOW_TIME
