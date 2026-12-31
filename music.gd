extends Node
## 冒険中の二声クロスフェード。階段やメニューで同じ曲を頭に戻さない。
const TRACKS := {
	"平原":"meadow","森":"forest","洞穴":"grotto","雪":"snow",
	"谷":"valley","砂漠":"dunes","遺跡":"ruins","洞窟":"cavern",
	"海底洞窟":"seabed","ジャングル":"jungle","火山":"volcano","苔の洞窟":"moss",
	"金鉱脈":"gold","宝石の洞窟":"gold","空域洞窟":"sky","赤い洞窟":"crimson"
}
const GAIN_DB := -9.0
const FADE_TIME := .85
var voices: Array[AudioStreamPlayer] = []
var current := ""
var active := 0
var progress := 1.0
var outgoing_gain := 0.0

func _ready():
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.volume_db = -80
		add_child(player)
		voices.append(player)
	set_process(false)

func _exit_tree():
	for player in voices:
		player.stop()
		player.stream = null

func set_biome(biome: String):
	var next: String = TRACKS.get(biome,"")
	if next == current: return
	var stream: AudioStreamOggVorbis
	if next != "":
		stream = load("res://music/%s.ogg" % next) as AudioStreamOggVorbis
		if stream == null: return
	current = next
	outgoing_gain = db_to_linear(voices[active].volume_db)
	active = 1-active
	var incoming := voices[active]
	incoming.stop()
	incoming.stream = stream
	incoming.volume_db = -80
	# ヘッドレス実行には音声出力先がない。読み込みとフェードの検証は共通で行う。
	if stream != null and DisplayServer.get_name()!="headless": incoming.play()
	progress = 0
	set_process(true)

func _process(delta: float):
	progress = minf(1.0,progress+delta/FADE_TIME)
	var arc := progress*PI*.5
	var old := voices[1-active]
	old.volume_db = linear_to_db(maxf(.0001,outgoing_gain*cos(arc)))
	voices[active].volume_db = GAIN_DB+linear_to_db(maxf(.0001,sin(arc)))
	if progress >= 1:
		old.stop()
		old.stream = null
		set_process(false)
