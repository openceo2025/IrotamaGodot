extends SceneTree
## 実際に使うスプライトと地形から一覧画像を作る。セーブ・乱数・操作設定は変更しない。
class Showcase extends "res://art.gd":
	var terrain := false
	var face := SystemFont.new()
	func _ready():
		face.font_names = PackedStringArray(["Yu Gothic UI","Meiryo","Noto Sans CJK JP"])
		face.font_weight = 700
	func label(text:String,x:int,y:int,size:int,color:String,width:int):
		draw_string(face,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,width,size,Color(color))
	func _draw():
		box(0,0,1440,810,"241b2e")
		label("色玉",24,48,34,GOLD,130)
		label("地形と壁" if terrain else "モンスター",124,47,30,"fff0d1",460)
		label("%d 種類"%Terrain.BIOMES.size() if terrain else "%d 体"%Monsters.MONSTERS.size(),1310,47,24,GOLD,108)
		box(24,66,1392,2,"b77c62")
		if terrain: biomes()
		else: monsters()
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
	func monsters():
		var i := 0
		for kind in Monsters.MONSTERS:
			var data: Dictionary = Monsters.MONSTERS[kind]
			var x := 24+155*(i%9)
			var y := 83+71*(i/9)
			box(x,y,151,67,"413246" if i/9%2==0 else "35293e")
			box(x+5,y+48,42,6,"281c31")
			draw_set_transform(Vector2(x+2,y+8),0,Vector2(2,2))
			monster(kind,0,0)
			draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
			var size := 14 if kind.length()<=7 else 12
			if kind.length()>8:
				label(kind.left(7),x+51,y+18,size,"fff1d9",100)
				label(kind.substr(7),x+51,y+34,size,"fff1d9",100)
			else: label(kind,x+51,y+28,size,"fff1d9",100)
			label("Lv.%d   HP %d"%[data.level,data.hp],x+51,y+52,12,"f2c37f",98)
			i+=1

func _initialize(): run.call_deferred()

func run():
	if DisplayServer.get_name()=="headless":
		printerr("Use a 1440x810 window for preview captures.")
		quit(2)
		return
	var sheet := Showcase.new()
	root.add_child(sheet)
	for name_ in ["monsters","expedition-biomes"]:
		sheet.terrain = name_=="expedition-biomes"
		sheet.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		if im.get_size()!=Vector2i(1440,810) or im.save_png("res://preview/"+name_+".png")!=OK:
			quit(1)
			return
		print("CAPTURE ",name_)
	sheet.queue_free()
	await process_frame
	quit()
