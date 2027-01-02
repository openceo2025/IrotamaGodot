extends SceneTree
## Production title→field→cave and inventory sort input, without touching a player save.
## Headless CI uses CPU pixel data from the production tile generator + world draw functions.
## Optional -- fixtures writes visible verification images and a sound sample under user://.
const Main = preload("res://main.tscn")
const Art = preload("res://art.gd")
const Terrain = preload("res://terrain_art.gd")
const Sound = preload("res://sound.gd")
const Items = preload("res://items.gd")
var failures := 0
var checks := 0

class PixelCanvas extends "res://art.gd":
	var pixels := Image.create_empty(480,270,false,Image.FORMAT_RGBA8)
	var rgb_tiles := {}
	func box(x,y,w,h,c):
		var bounds := Rect2i(roundi(x),roundi(y),int(w),int(h)).intersection(Rect2i(0,0,480,270))
		if not bounds.has_area(): return
		var tint := Color(c)
		if tint.a==1: pixels.fill_rect(bounds,tint)
		else:
			for yy in range(bounds.position.y,bounds.end.y):
				for xx in range(bounds.position.x,bounds.end.x):
					pixels.set_pixel(xx,yy,pixels.get_pixel(xx,yy).blend(tint))
	func paint_tile_base(x:int,y:int,biome:String,kind:String,v:int):
		var key := "%s/%s/%d"%[biome,kind,v]
		var tall := kind in ["wall","interior"]
		if not rgb_tiles.has(key):
			var im := Terrain.base(biome,kind,v)
			if not tall: im.resize(CELL.x,CELL.y,Image.INTERPOLATE_NEAREST)
			rgb_tiles[key] = im
		var image: Image = rgb_tiles[key]
		pixels.blit_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),Vector2i(x,y-8 if tall else y))
	func paint_sprite(key:String,origin:Vector2i,zoom:=1):
		var source := sprite_image(key)
		pixels.blend_rect(source,Rect2i(0,0,32,32),origin)

func _initialize(): run.call_deferred()

func check(value:bool, message:String):
	checks+=1
	if not value: failures+=1; printerr("FAIL: ",message)

func key(code:Key):
	for down:bool in [true,false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
		Input.flush_buffered_events()

func tonal_power(pcm:PackedByteArray, t:float, freq:float) -> float:
	var mid := roundi(t*Sound.RATE)
	var count := roundi(.027*Sound.RATE)
	var re := 0.0
	var im := 0.0
	for i in count:
		var w := .5-.5*cos(TAU*i/count)
		var value := pcm.decode_s16((mid+i)*2)/32768.0*w
		re += value*cos(TAU*i*freq/Sound.RATE)
		im += value*sin(TAU*i*freq/Sound.RATE)
	return re*re+im*im

func audio_checks():
	var fingerprints := []
	for id in Sound.PATCHES:
		var stream := Sound.stream_for(id)
		check(stream!=null and stream.mix_rate==22050 and not stream.stereo and stream.loop_mode==AudioStreamWAV.LOOP_DISABLED,"one-shot "+id)
		var bytes := stream.data
		var peak := 0
		for i in int(bytes.size()/2): peak = maxi(peak,absi(bytes.decode_s16(2*i)))
		check(peak>1800 and peak<30000, "audible and has headroom "+id)
		check(absi(bytes.decode_s16(0))<=1 and absi(bytes.decode_s16(bytes.size()-2))<=2,"no edge click "+id)
		check(not bytes in fingerprints, "distinct patch "+id); fingerprints.append(bytes)
	var sorted := Sound.stream_for("sort")
	var pitches := [784.0,1046.5,1318.5]
	for i in 3:
		var at: float = [.010,.076,.146][i]
		var power := tonal_power(sorted.data,at,pitches[i])
		for j in 3:
			if j!=i: check(power>5*tonal_power(sorted.data,at,pitches[j]),"sort: rising three-note ピロリ (%d)"%i)
	check(Sound.stream_for("sort")==sorted, "lazy audio cache")
	check(Sound.stream_for("unknown")==null, "unknown cue ignored")
	if "fixtures" in OS.get_cmdline_user_args(): sorted.save_to_wav("user://art-sort.wav")

func graphics_checks():
	var atlas := Image.create_empty(12*32,3*Terrain.BIOMES.size()*32,false,Image.FORMAT_RGBA8)
	var floor_ids: Array = []
	var wall_ids: Array = []
	var line := 0
	for name_ in Terrain.BIOMES:
		var top := Terrain.base(name_,"floor",2).get_data()
		var edge := Terrain.base(name_,"wall",2).get_data()
		check(not top in floor_ids and not edge in wall_ids, "unique terrain floor + wall: "+name_)
		check(top!=edge and edge!=Terrain.base(name_,"interior",2).get_data(),"floor/wall/interior distinct: "+name_)
		check(top!=Terrain.base(name_,"floor",4).get_data(),"natural variants: "+name_)
		check(top==Terrain.base(name_,"floor",2).get_data(),"no time/RNG-dependent pattern")
		floor_ids.append(top); wall_ids.append(edge)
		for k in 12:
			for j in 3:
				var im := Terrain.base(name_,["interior","wall","floor"][j],k)
				check(im.get_size()==Vector2i(32,32),"32x32 texture "+name_)
				atlas.blit_rect(im,Rect2i(0,0,32,32),Vector2i(k*32,(line+j)*32))
		line+=3
	var expected: Dictionary = {}
	for name_ in Items.CATALOG:
		var item := {"kind":name_}
		var id := Art.icon_key(item)
		check(id in Art.ICONS,"genre for "+name_)
		var texture := Art.category_icon(item)
		check(texture.get_size()==Vector2(32,32),"natural icon size")
		if expected.has(id): check(texture==expected[id],"same genre has identical texture "+name_)
		expected[id]=texture
		item.known = false
		check(texture==Art.category_icon(item),"identification doesn't leak: "+name_)
	var each := []
	for id in Art.ICONS:
		var pix := Art.sprite_image(id)
		check(pix.get_used_rect().size.x>5 and pix.get_used_rect().size.y>5,"readable "+id)
		check(not pix.get_data() in each,"silhouette distinct "+id); each.append(pix.get_data())
	if "fixtures" in OS.get_cmdline_user_args(): atlas.save_png("user://art-biomes.png")

func run():
	graphics_checks()
	audio_checks()
	var app = Main.instantiate()
	app.game.save_path = "user://art-smoke-%d.sav" % OS.get_process_id()
	root.add_child(app)
	await process_frame
	key(KEY_J)
	var g = app.game
	check(app.mode=="play" and g.s.area=="field","title opens the 10x10 field")
	var canvas := PixelCanvas.new()
	canvas.app = app
	canvas.tick = 0
	canvas.world()
	check(canvas.pixels.get_pixel(20,86)!=canvas.pixels.get_pixel(210,90),"coast is visibly different from grass")
	check(Color(Art.ObjectSprites.CAVE_INK) in colors(canvas.pixels,Rect2i(306,34,28,32)),"cave mouth visible below HUD on first step")
	check(Color(Art.GOLD) in colors(canvas.pixels,Rect2i(144,29,32,32)),"western castle visible below HUD")
	if "fixtures" in OS.get_cmdline_user_args(): canvas.pixels.save_png("user://art-field.png")
	for i in 5:
		app.finish_walk()
		key(KEY_E)
	if app.mode=="stairs": key(KEY_J)
	app.finish_walk()
	check(app.mode=="play" and g.s.area=="dungeon" and g.s.floor==1,"walk to cave via normal movement")
	g.s.enemies.clear(); g.s.obscured=false
	g.s.bag=[Items.make("木の盾"),Items.make("小さなまんじゅう")]
	key(KEY_I); key(KEY_J); key(KEY_U)
	check(app.mode=="bag" and app.sound.last_cue=="sort","U in actual inventory plays original sort phrase")
	for i in 2: key(KEY_K)
	var at: Vector2i=g.s.pos+Vector2i.RIGHT
	g.s.items.erase(at)
	g.s.traps.erase(at)
	canvas.world()
	var empty := canvas.pixels.get_region(Rect2i(256,123,32,24)).get_data()
	g.s.items[at]=Items.make("ずんだわな")
	canvas.world()
	var packed_trap := canvas.pixels.get_region(Rect2i(256,123,32,24)).get_data()
	g.s.items.erase(at); g.s.traps[at]={"kind":"ずんだわな","uses":3}
	canvas.world()
	var armed := canvas.pixels.get_region(Rect2i(256,123,32,24)).get_data()
	check(armed!=packed_trap and empty!=armed,"unarmed loot, installed plate, and empty floor differ")
	if "fixtures" in OS.get_cmdline_user_args(): canvas.pixels.save_png("user://art-dungeon.png")
	# A restrictive corridor only reveals the immediate neighbours; overlays may not leak.
	g.s.obscured=true; g.s.rooms={}; var far: Vector2i=g.s.pos+Vector2i(3,0)
	g.s.traps[far]={"kind":"あんこわな","uses":1}; g.s.items[far]=Items.make("氷の結晶")
	g.spawn("ずんだもち",far)
	canvas.world()
	var fog := colors(canvas.pixels,Rect2i(320,123,32,24))
	check(fog.size()==1 and fog[0]==Color("241e30"),"fog hides terrain, items, armed traps and enemies")
	canvas.free()
	app.queue_free()
	await process_frame
	print("ART/AUDIO: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)

func colors(image:Image, rect:Rect2i) -> Array:
	var found := []
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			var color := image.get_pixel(x,y)
			if not color in found: found.append(color)
	return found
