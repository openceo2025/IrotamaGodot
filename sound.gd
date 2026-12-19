extends Node
## Original, asset-free one-shots. Nothing touches the run RNG or requires an audio file.
## Patch entries: [start ms, duration ms, start Hz, end Hz, timbre, gain].
const RATE := 22050
const MAX_VOICES := 4
const PATCHES := {
	"sort":[[0,82,784,784,"bell",.57],[58,95,1046.5,1046.5,"bell",.55],[123,185,1318.5,1318.5,"bell",.54]],
	"cursor":[[0,44,540,690,"pluck",.39]],
	"confirm":[[0,64,560,680,"pluck",.47],[44,97,850,850,"bell",.47]],
	"cancel":[[0,63,610,535,"pluck",.37],[39,73,420,392,"pluck",.42]],
	"move":[[0,36,155,85,"brush",.26]],
	"hit":[[0,66,480,100,"brush",.56],[7,101,150,56,"wood",.65]],
	"miss":[[0,86,850,215,"brush",.40]],
	"hurt":[[0,74,269,169,"wood",.52],[47,135,170,92,"reed",.50]],
	"pickup":[[0,92,660,680,"bell",.45],[69,132,988,988,"bell",.53]],
	"stairs":[[0,76,784,784,"pluck",.47],[72,80,659.3,659.3,"pluck",.47],[145,145,523.3,523.3,"bell",.55]],
	"throw":[[0,77,540,1070,"brush",.35],[43,63,970,430,"reed",.35]],
	"trap":[[0,43,175,110,"wood",.60],[32,63,590,510,"reed",.43],[81,77,740,790,"pluck",.46]],
	"equip":[[0,52,280,350,"wood",.47],[29,105,810,820,"bell",.50]],
	"eat":[[0,65,170,260,"wood",.57],[58,68,215,295,"wood",.55]],
	"death":[[0,118,330,295,"reed",.49],[100,132,246,235,"reed",.46],[213,235,175,153,"wood",.53]],
}
const LEGACY := {175:"hurt",260:"hit",390:"cancel",520:"cursor",660:"confirm",780:"pickup",990:"stairs"}
const ALIASES := {"step":"move","swing":"miss","attack":"hit","damage":"hurt","shot":"throw","shoot":"throw",
	"open":"confirm","select":"confirm","back":"cancel","descend":"stairs","field":"stairs","cave":"stairs"}
static var _streams := {}
var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0
var last_cue := ""

static func cue_name(event:Variant) -> String:
	var name_: String = LEGACY.get(event,"") if event is int else str(event)
	name_ = ALIASES.get(name_,name_)
	return name_ if PATCHES.has(name_) else ""

static func stream_for(event:Variant) -> AudioStreamWAV:
	var id := cue_name(event)
	if id.is_empty(): return null
	if _streams.has(id): return _streams[id]
	var patch: Array = PATCHES[id]
	var end_ms := 0
	for note in patch: end_ms = maxi(end_ms,int(note[0])+int(note[1]))
	var frames := ceili(end_ms*RATE/1000.0)
	var mix := PackedFloat32Array()
	mix.resize(frames)
	for k in patch.size():
		var note: Array = patch[k]
		var start := roundi(float(note[0])*RATE/1000.0)
		var n := mini(frames-start,roundi(float(note[1])*RATE/1000.0))
		var phase := 0.0
		var previous := 0.0
		var rng := RandomNumberGenerator.new()
		rng.seed = 91 + k + note[0]
		for i in n:
			var u := i/float(maxi(1,n-1))
			var t := i/float(RATE)
			var hz := lerpf(note[2],note[3],u)
			phase += TAU*hz/RATE
			var timbre: String = note[4]
			var sample := 0.0
			match timbre:
				"bell": sample = (.80*sin(phase)+.17*sin(phase*2.01)*exp(-14*t)+.08*sin(phase*3.99)*exp(-32*t))
				"pluck": sample = .70*sin(phase)+.24*sin(phase*2)*exp(-27*t)+.12*sin(phase*3)*exp(-32*t)
				"wood": sample = .67*sin(phase)+.27*sin(phase*1.58)*exp(-16*t)+.10*sin(phase*3.7)*exp(-33*t)
				"reed": sample = .69*sin(phase)+.17*sin(phase*3)+.07*sin(phase*5)
				"brush":
					previous = lerpf(previous,rng.randf_range(-1,1),.32)
					sample = previous*1.7 + .19*sin(phase)
			var envelope := minf(1.0,t/.004) * (1-u)*(1-u)
			mix[start+i] += sample * envelope * float(note[5])
	var pcm := PackedByteArray()
	pcm.resize(frames*2)
	for i in frames: pcm.encode_s16(i*2,roundi(clampf(mix[i],-.85,.85)*32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	stream.data = pcm
	_streams[id] = stream
	return stream

func play_cue(event:Variant) -> bool:
	var id := cue_name(event)
	if id.is_empty(): return false
	last_cue = id
	if not is_inside_tree(): return false
	# Headless Godot uses no audio device. Don't enqueue a dummy playback which may
	# otherwise outlive the scene on immediate shutdown. PCM is still testable via stream_for().
	if DisplayServer.get_name()=="headless": return true
	var stream := stream_for(id)
	var player: AudioStreamPlayer
	for candidate in _voices:
		if not candidate.playing:
			player = candidate
			break
	if not player and _voices.size() < MAX_VOICES:
		player = AudioStreamPlayer.new()
		player.volume_db = -10.0
		add_child(player)
		_voices.append(player)
	if not player:
		player = _voices[_next_voice]
		_next_voice = (_next_voice+1)%_voices.size()
	player.stream = stream
	player.play()
	return true

func _exit_tree():
	for player in _voices:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	_voices.clear()
