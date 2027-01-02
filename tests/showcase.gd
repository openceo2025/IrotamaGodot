extends SceneTree
## 実際に使うスプライトと地形から一覧画像を作る。セーブ・乱数・操作設定は変更しない。
class Showcase extends "res://art.gd":
	var terrain := false
	const SHEET_SIZE := Vector2i(2016,1600)
	var face := SystemFont.new()
	func _ready():
		face.font_names = PackedStringArray(["Yu Gothic UI","Meiryo","Noto Sans CJK JP"])
		face.font_weight = 700
	func label(text:String,x:int,y:int,size:int,color:String,width:int):
		draw_string(face,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,width,size,Color(color))
	func _draw():
		if not terrain:
			monsters()
			return
		box(0,0,1440,810,"241b2e")
		label("色玉",24,48,34,GOLD,130)
		label("地形と壁",124,47,30,"fff0d1",460)
		label("%d 種類"%Terrain.BIOMES.size(),1310,47,24,GOLD,108)
		box(24,66,1392,2,"b77c62")
		biomes()

	func biomes():
		var i := 0
		for biome in Terrain.BIOMES:
			var x := 25+350*(i%4)
			var y := 82+179*(i/4)
			var walk := {}
			for col in range(-1,6):
				for row in range(1,4): walk[Vector2i(col,row)] = true
			draw_set_transform(Vector2(x,y+16),0,Vector2(2,2))
			for row in 3:
				for col in 5: tile(32*col,24*row,Vector2i(col,row),walk,{},biome)
			draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
			box(x,y+122,320,38,"21182cdb")
			label(biome,x+14,y+148,21,"fff0d1",300)
			i+=1
	func name_lines(name_: String) -> Array:
		if face.get_string_size(name_,-1,-1,17).x<=129: return [name_]
		for suffix in ["パイナップルン","まんじゅう","マネキネコ","ドリンク","キャット","スネーク","ダルマ","兵の亡骸"]:
			if name_.ends_with(suffix): return [name_.trim_suffix(suffix),suffix]
		return [name_.left(7), name_.substr(7)]

	func monsters():
		box(0,0,SHEET_SIZE.x,SHEET_SIZE.y,"20172b")
		box(0,0,SHEET_SIZE.x,99,"2b1f34")
		box(30,98,SHEET_SIZE.x-60,2,"b77c62")
		label("色玉",36,66,46,GOLD,148)
		label("まもの図鑑",190,64,39,"fff0d1",340)
		label("26 系統　104 体",650,61,26,GOLD,420)
		label("登場中  %d体"%Monsters.MONSTERS.size(),1480,61,23,"a5dfb6",235)
		label("能力値未定  %d体"%Monsters.PENDING.size(),1720,61,23,"c1aac8",265)
		var families := {}
		var table := Monsters.MONSTERS.merged(Monsters.PENDING)
		for kind in table:
			var data: Dictionary = table[kind]
			if not families.has(data.family): families[data.family] = families.size()
			var i: int = families[data.family]*4+data.level-1
			var x := 30+243*(i%8)+(16 if i%8>=4 else 0)
			var y := 119+112*(i/8)
			var active := Monsters.MONSTERS.has(kind)
			box(x,y,239,105,"392a40" if i/8%2==0 else "32263c")
			box(x,y,239,2,"654656" if active else "453550")
			if data.level==1: box(x,y,3,105,"ce935c")
			box(x+22,y+83,64,7,"22192e")
			paint_sprite(kind,Vector2i(x+6,y+2),3)
			var lines := name_lines(kind)
			label(lines[0],x+105,y+(29 if lines.size()>1 else 41),17,"fff1d9",132)
			if lines.size()>1: label(lines[1],x+105,y+52,17,"fff1d9",132)
			label("Lv.%d" % data.level,x+105,y+80,16,GOLD,55)
			label("HP %d" % data.hp if active else "未定",x+160,y+80,16,"a5dfb6" if active else "c1aac8",79)

func _initialize(): run.call_deferred()

func run():
	if DisplayServer.get_name()=="headless":
		printerr("Use a 1440x810 window for preview captures.")
		quit(2)
		return
	var sheet := Showcase.new()
	var viewport := SubViewport.new()
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	viewport.add_child(sheet)
	for name_ in ["monsters","expedition-biomes"]:
		sheet.terrain = name_=="expedition-biomes"
		viewport.size = Vector2i(1440,810) if sheet.terrain else Showcase.SHEET_SIZE
		sheet.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var im := viewport.get_texture().get_image()
		if im.get_size()!=viewport.size or im.save_png("res://preview/"+name_+".png")!=OK:
			quit(1)
			return
		print("CAPTURE ",name_)
	viewport.queue_free()
	await process_frame
	quit()
