extends Node2D

const Monsters = preload("res://monsters.gd")
const Items = preload("res://items.gd")
const Terrain = preload("res://terrain_art.gd")
const Expedition = preload("res://expedition.gd")
## 原画は32×32。地面の奥行きを3/4に縮め、壁の上側を8px高くする。
const CELL := Vector2i(32,24)
const CENTER := Vector2i(16,12)
const SPRITE := Vector2i(0,-6)
const MonsterSprites = preload("res://monster_sprites.gd")
const ObjectSprites = preload("res://object_sprites.gd")
const ICONS := ObjectSprites.ICONS
static var _images := {}
static var _textures := {}
var _tile_cache := {}
var app
var tick := 0.0
const NIGHT = "291e36"
const GOLD = "ffce73"

func _init():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func box(x,y,w,h,c):
	draw_rect(Rect2(roundi(x),roundi(y),w,h), Color(c))

func disc(x,y,r,c):
	for j in range(-r,r+1):
		var span := roundi(sqrt(r*r-j*j))
		box(x-span,y+j,2*span+1,1,c)

## 共通の原寸画像。道具は種類・未識別名・装備状態を見ず分類だけで描く。
static func icon_key(item: Dictionary) -> String:
	return "coin" if item.get("kind")=="円" else Items.type_of(item)

static func sprite_image(key: String) -> Image:
	if not _images.has(key):
		var m: Dictionary = Monsters.MONSTERS.get(key,Monsters.PENDING.get(key,{}))
		if not m.is_empty(): _images[key] = MonsterSprites.new().make(m.family,m.level)
		else: _images[key] = ObjectSprites.new().make(key)
	return _images[key]

static func sprite_texture(key: String) -> Texture2D:
	if not _textures.has(key): _textures[key] = ImageTexture.create_from_image(sprite_image(key))
	return _textures[key]

static func category_icon(item: Dictionary) -> Texture2D:
	return sprite_texture(icon_key(item))

func paint_sprite(key: String, origin: Vector2i, zoom := 1):
	if zoom == 1: draw_texture(sprite_texture(key),origin)
	else: draw_texture_rect(sprite_texture(key),Rect2i(origin,Vector2i(32,32)*zoom),false)

func shadow(a: Vector2i, half_width := 11):
	var x := a.x+16
	var y := a.y+26
	box(x-half_width,y-2,half_width*2+1,5,"21142c43")
	box(x-half_width+3,y-3,half_width*2-5,7,"21142c30")
	box(x-half_width+5,y,half_width*2-8,2,"21142c48")

func bloom(x,y,z=1):
	for v in [Vector2i(-2,0),Vector2i(0,-2),Vector2i(2,0),Vector2i(-1,2),Vector2i(1,2)]:
		box(x+v.x*z,y+v.y*z,2*z,2*z,"ffb8ae")
	box(x,y,2*z,2*z,"ffe29c")

func lantern(x,y,z=1):
	box(x-z,y-5*z,2*z,6*z,NIGHT)
	box(x-4*z,y,8*z,12*z,"6a2e42")
	box(x-5*z,y+2*z,10*z,8*z,"ef5143")
	box(x-3*z,y+2*z,6*z,8*z,"ffad4f")
	box(x-2*z,y+3*z,3*z,5*z,"ffe6a1")
	for j in [0,11]: box(x-4*z,y+j*z,8*z,2*z,NIGHT)
	box(x-z,y+13*z,2*z,4*z,"f0594c")

func landscape():
	# Dusk over the confectionery hills, painted back to front.
	var sky := ["463153","59395e","744165","934866","b85a6d","dd6b70","ed806e","fa996f","ffb576","ffd591"]
	for i in 10: box(0,16*i,480,16,sky[i])
	box(0,160,480,110,"ffda97")
	for i in 44:
		var x := (i*71+11)%480
		var y := (i*i*13+5)%95
		box(x,y,1,1,"ffdb9d")
		if i%7==0:
			box(x-1,y,3,1,"ffeeb8")
			box(x,y-1,1,3,"ffeeb8")
	disc(350,90,49,"ffb576")
	disc(350,90,46,"ffe4a1")
	disc(350,90,42,"ffefbc")
	for p in [Vector2i(275,87),Vector2i(422,56),Vector2i(368,114),Vector2i(176,97),Vector2i(200,129),Vector2i(24,130)]:
		for k in 3:
			box(p.x-k*8,p.y+k*3,26+k*17,2,"ffcc8c")
			box(p.x+19,p.y-2,13,2,"ffcc8c")
	for layer in 3:
		for x in range(0,480,2):
			var y := int(148+layer*17 + sin(x*.033+layer*2.3)*15 + cos(x*.074+layer)*6 + sin(x*.13)*2)
			box(x,y,2,270-y,["b9636b","824565","523757"][layer])
			if layer==2 and x%8==0:
				var h := int(6+5*sin(x*27))
				for j in h: box(x-floori(j/3.0),y-h+j,1+2*floori(j/3.0),2,"523757")
	# Vermilion gate.
	for x in [303,392]:
		box(x,111,9,96,"42253a")
		box(x+1,111,5,92,"ac4041")
		box(x+1,114,2,73,"e66444")
		box(x-2,188,13,16,"39263c")
	box(294,128,116,5,"4b293b")
	box(295,128,114,2,"dc5942")
	box(349,109,5,22,"7e3241")
	box(285,106,134,9,"812c3b")
	box(285,109,134,3,"df5540")
	for j in 6:
		box(278+j*4,99+j,148-j*8,3,"372439")
	box(277,98,8,2,"372439")
	box(419,98,8,2,"372439")
	box(345,111,13,16,"ffc975")
	box(346,112,11,14,"41223b")
	bloom(350,118)
	for x in [292,412]: lantern(x,118)
	for x in range(0,480,2):
		var y := int(211+sin(x*.046)*4+sin(x*.11)*2)
		box(x,y,2,270-y,"39263b")
		box(x,y,2,5,"824751")
		box(x,y-1,2,3,"f08e5b")
		if x%8==0: box(x,y+11,5,2,"663b50")
	for i in 5:
		box(328-i*10,214+i*11,55+i*19,8,"573445")
		box(328-i*10,214+i*11,54+i*19,2,"a75952")
	# Silhouetted cherry branches and windblown petals.
	for i in 90:
		box(480-i,69-int(i*.55),2,10,"382339")
		box(i,58-int(i*.45),2,8,"382339")
	for i in 72:
		var x := (i*41)%130
		var y := int(44-x*.44+sin(i*47)*15)
		if i%2==0: x = 480-x
		disc(x,y,6+i%9,["572644","872f50","bf4562","df6171"][i%4])
		if i%3==0: bloom(x,y+5)
	for i in 23:
		var px := 243+int(fmod(i*89+tick*5,237))
		var py := int(fmod(i*47+tick*8,247))
		box(px,py,3,2,"ffc0ae")
		box(px+2,py-1,2,1,"ffc0ae")
	for i in 12:
		bloom(245+(i*47)%225,210+(i*31)%47)
	box(318,207,53,4,"5d3447")
	box(389,206,25,3,"5d3447")
	paint_sprite("hero",Vector2i(312,149+roundi(sin(tick*2))),2)
	paint_sprite("ずんだもち",Vector2i(369,150+roundi(sin(tick*3))),2)
	box(450,39,2,104,"42253a")
	box(261,115,2,47,"42253a")
	box(253,114,38,3,"42253a")
	lantern(451,153,3)
	lantern(262,170,2)
	for i in 3:
		var t := fmod(tick*.45+i*.32,1.0)
		box(338+sin(t*8)*5,154-t*20,2,4,"ffddaa")

## Spatial pattern is anchored to tile coordinates, not scrolling or time. Only water
## highlights animate. Shadows and shorelines sit on the correct side of the cell.
func paint_tile_base(x:int,y:int,biome:String,kind:String,v:int):
	var key := "%s:%s:%d"%[biome,kind,v]
	if not _tile_cache.has(key):
		_tile_cache[key]=ImageTexture.create_from_image(Terrain.base(biome,kind,v))
	if kind in ["wall","interior"]:
		draw_texture(_tile_cache[key],Vector2(x,y-8))
	else:
		draw_texture_rect(_tile_cache[key],Rect2(Vector2(x,y),CELL),false)

func tile(x:int, y:int, p:Vector2i, walk:Dictionary, water:Dictionary, biome: String="洞窟", field:bool=false):
	var v := Terrain.variant(p)
	var mask := Terrain.border(p,walk)
	var floor_here := walk.has(p)
	var kind := "floor" if floor_here else ("wall" if mask&Terrain.S or water.has(p+Vector2i.DOWN) else "interior")
	if field and not floor_here: kind = "sea"
	elif water.has(p): kind = "water"
	paint_tile_base(x,y,biome,kind,v)
	if kind=="water" or kind=="sea":
		if v==1 or v==5:
			var wave := floori(tick*.9+v)%4
			box(x+6+wave,y+17,3,1,"94c7c4")
		return
	if not floor_here:
		var ridge: Color = Terrain.palette(biome)[6]
		if mask&Terrain.W: box(x,y-8,2,32,ridge)
		if mask&Terrain.E: box(x+30,y-8,2,32,ridge.darkened(.18))
		if mask&Terrain.N: box(x,y-8,32,2,ridge.lightened(.18))
		return
	var c := Terrain.palette(biome)
	if field:
		# Sand, cliff and foam outline the 10×10 island without suggesting collectible loot.
		if not mask&Terrain.N: box(x,y,32,4,"d4ba8b"); box(x,y,32,1,"c2ded0")
		for side in [-1,1]:
			if mask & (Terrain.E if side>0 else Terrain.W): continue
			var edge := x+32 if side>0 else x
			for j in 6:
				var width := 3+posmod(v+j*j,4)
				var offset := edge-width if side>0 else edge
				box(offset,y+j*4,width,4,"d9bc87")
				box(offset if side<0 else edge-1,y+j*4,1,4,"ecdbac")
				box(offset+width-1 if side<0 else offset,y+j*4,1,4,"b4b576")
				if j%3==0: box(offset+1,y+j*4+2,2,1,"bd946e")
		if not mask&Terrain.S: box(x,y+18,32,3,"b59d72"); box(x,y+21,32,2,"c8af81"); box(x,y+23,32,1,"c2ded0")
		return
	if not mask&Terrain.N:
		box(x,y,32,5,"241a3926")
		box(x,y,32,2,"241a3933")
	if not mask&Terrain.W: box(x,y,4,24,"241a392e")
	if not mask&Terrain.E: box(x+30,y,2,24,c[2])
	if not mask&Terrain.S: box(x,y+14,32,2,c[2])

func paving_stone(x:int,y:int,w:int,h:int,shade:String):
	box(x-w/2,y-h/2+1,w,h,"9b965e")
	box(x-w/2,y-h/2,w,h-1,shade)
	box(x-w/2+1,y-h/2-1,w-2,h,shade)
	box(x-w/2+1,y-h/2-1,w-3,1,"e3d29b")
	box(x+w/2-2,y+h/2-2,2,1,"bfaa78")

func coast_bush(x:int,y:int,sakura:bool):
	# 彩りは島の外周に寄せ、通れるマスの中央を空ける。
	var colors := ["924558","c55e6c","e88c87","ffc8ac"] if sakura else ["43583c","597746","73964d","b3cb6c"]
	box(x-11,y+2,24,5,"2d423751")
	for j in 4:
		var u: int = x+[-5,5,-1,3][j]
		var v: int = y+[0,0,-5,1][j]
		disc(u,v,5,colors[0])
		disc(u,v-1,4,colors[1])
		disc(u-1,v-2,3,colors[2])
		box(u-3,v-4,3,1,colors[3])
		box(u-4,v-3,1,2,colors[3])
		box(u+1,v-2,2,1,colors[3])

func field_detail(p:Vector2i,a:Vector2i):
	# These low shoreline decorations are background marks, never collectible objects.
	var x := a.x
	var y := a.y
	if p.x==2 and p.y in [3,4,5,6]:
		for i in 3:
			var sway := posmod(p.y*5+i*7,5)-2
			paving_stone(x+12+sway,y+i*8+4,8,5,"d9c28d")
			paving_stone(x+21+sway,y+i*8+5,6,4,"cfbc86")
	elif p.x+p.y==9 and p.x in range(3,7):
		for i in 4:
			paving_stone(x+4+8*i,y+21-6*i,9,5,"d5bc83")
			paving_stone(x+9+8*i,y+25-6*i,6,4,"d9c68d")
	elif p in [Vector2i(0,0),Vector2i(0,5),Vector2i(0,8),Vector2i(9,3),Vector2i(9,8),Vector2i(9,1)]:
		coast_bush(x+(3 if p.x==0 else 29),y+9,p.y in [1,5,8])
	elif p in [Vector2i(1,0),Vector2i(3,0),Vector2i(5,0),Vector2i(7,0),Vector2i(2,9),Vector2i(6,9),Vector2i(8,9)]:
		coast_bush(x+15,y+(1 if p.y==0 else 21),p.x in [3,6,7])
	elif p.x in [-1,10] and p.y>=0 and p.y<10:
		var wave := roundi(sin(tick*1.7+p.y)*2)
		for i in 4:
			var u := 4+wave+posmod(i+2*p.y,4)
			var shore := x+32-u if p.x==-1 else x+u
			box(shore-2,y+6*i,5,6,"63ada9")
			box(shore-1,y+6*i,2,5,"aad8bf")
			box(shore-1,y+6*i+2,2,2,"e3f0d6")
	if p in [Vector2i(0,2), Vector2i(1,8), Vector2i(8,1), Vector2i(9,6)]:
		for i in 3:
			var dx: int = [4,13,8][i]
			var dy: int = [16,12,6][i]
			box(x+dx,y+dy,3,2,"758b53"); box(x+dx-1,y+dy-1,1,1,"758b53")
			box(x+dx,y+dy-2,3,1,"eed39b"); box(x+dx+1,y+dy-3,1,1,"ffe7aa")
	elif p in [Vector2i(-1,3),Vector2i(7,10),Vector2i(10,4),Vector2i(3,-1)]:
		box(x+3,y+16,16,1,"90bdb0"); box(x+4,y+14,12,2,"567e79")
		box(x+6,y+11,8,4,"6e8980"); box(x+8,y+10,5,1,"a1a58a")
		box(x+16,y+15,3,1,"91b3a7")

func wait_clock(hero: Vector2i):
	var p := hero+Vector2i(0,-20)
	disc(p.x,p.y,7,NIGHT)
	disc(p.x,p.y,6,"ffffff")
	disc(p.x,p.y,5,"43354a")
	var hand := Vector2.from_angle(tick*TAU*2.6-PI*.5)
	for i in 6:
		box(p.x+i*hand.x,p.y+i*hand.y,1,1,"ffffff")
	box(p.x,p.y-3,1,4,"ffffff")
	disc(p.x,p.y,1,"ffffff")

func condition_marks(a:Vector2i, conditions:Dictionary, turn:int):
	# Different silhouettes as well as colors; no item names or hidden effects shown.
	var x := a.x+1
	var y := a.y
	if conditions.get("frozen",false):
		box(x,y+2,5,1,NIGHT); box(x+2,y,1,5,NIGHT)
		box(x+1,y+2,3,1,"c1f2fb"); box(x+2,y+1,1,3,"c1f2fb"); x+=6
	if conditions.get("poison_until",0)>turn:
		box(x,y+2,5,3,NIGHT); box(x+1,y+1,3,3,"aae875"); x+=6
	if conditions.get("burn_until",0)>turn:
		box(x,y+2,5,3,NIGHT); box(x+1,y+1,3,3,"f68b5e"); box(x+3,y,1,2,"ffcd72"); x+=6
	if conditions.get("permaslow",false) or conditions.get("trap_slow_until",0)>turn or conditions.get("ice_until",0)>turn:
		box(x,y+2,5,3,NIGHT); box(x,y+2,5,1,"e6bfdb"); box(x+1,y+3,3,1,"d6a4c5")

func _seen(p:Vector2i) -> bool:
	return app.display_game.vision_visible(p)

func camera_center() -> Vector2:
	var hero_view: Vector2 = app.view_pos()
	# Frame the small island between the HUD and the log. The cave is visible on
	# arrival and the player stays clear of the overlays even at its coast.
	return Vector2(4.5,clampf(hero_view.y,3.5,5.55)) if app.display_game.s.area=="field" else hero_view

func grid_overlay(offset: Vector2i, center: Vector2i):
	if not app.options.grid and not app.turning: return
	var s: Dictionary = app.display_game.s
	for y in range(center.y-6,center.y+7):
		for x in range(center.x-8,center.x+9):
			var p := Vector2i(x,y)
			if not _seen(p) or not app.display_game.terrain_open(p,true): continue
			var a := offset+p*CELL
			box(a.x,a.y,CELL.x,1,"fcf8ce91")
			box(a.x,a.y,1,CELL.y,"fcf8ce91")
			box(a.x,a.y+CELL.y-1,CELL.x,1,"34233d78")
			box(a.x+CELL.x-1,a.y,1,CELL.y,"34233d78")
	if app.turning:
		var a: Vector2i = offset+(s.pos+s.face)*CELL
		box(a.x,a.y,CELL.x,CELL.y,"ff213c8c")
		box(a.x,a.y,CELL.x,1,"ff354e")
		box(a.x,a.y+CELL.y-1,CELL.x,1,"ff354e")
		box(a.x,a.y,1,CELL.y,"ff354e")
		box(a.x+CELL.x-1,a.y,1,CELL.y,"ff354e")

func enemy_sprite(e: Dictionary, a: Vector2i):
	if app.display_game.buried(e):
		shadow(a)
		for i in 3:
			var bump := roundi(sin(tick*6+i*2)*2)
			box(a.x+7+i*6,a.y+21+bump,6,5,Monsters.MONSTERS[e.kind].burrow)
			box(a.x+8+i*6,a.y+21+bump,4,1,"edbe85")
		return
	var floating: bool = Monsters.MONSTERS[e.kind].get("float",false)
	var bounds := sprite_image(e.kind).get_used_rect()
	shadow(a,clampi(bounds.size.x/2-1,8,14))
	var lunge: Vector2 = app.strike_motion(e)
	a += Vector2i(lunge.round())
	var bob := roundi(sin(tick*4+e.id)) - (3 if floating else 0)
	paint_sprite(e.kind,a+Vector2i(0,bob))
	if lunge.length() > 4:
		var hit := a+Vector2i(16,17)+Vector2i((lunge*1.8).round())
		box(hit.x-3,hit.y,7,1,"ff8b63")
		box(hit.x,hit.y-3,1,7,"ffe5b2")
		box(hit.x-1,hit.y-1,3,3,"fff7dc")
	condition_marks(a,e.get("conditions",{}),app.display_game.s.turns)

func hero_sprite(a: Vector2i):
	var s: Dictionary = app.display_game.s
	var hero := a-SPRITE+CENTER
	shadow(a,12)
	var push: Vector2i = s.face*roundi(app.swing*4)
	var hop := -roundi(absf(sin(app.walk_t*PI))*3) if app.walking() else roundi(sin(tick*3))
	var key := "hero"
	if app.display_game.timed("protection"): key = "protected"
	if app.display_game.timed("sleep"): key = "asleep"
	paint_sprite(key,a+push+Vector2i(0,hop))
	var tip: Vector2i = hero+s.face*Vector2i(13,12)
	disc(tip.x,tip.y+hop,3,NIGHT)
	disc(tip.x,tip.y+hop,2,"ff6364" if app.turning else GOLD)

# 奥のマスから手前へ。大きい敵の頭やプレイヤーの足元が不自然に重ならないようにする。
func actors(offset: Vector2i):
	var s: Dictionary = app.display_game.s
	var sprites := [["hero",s,app.view_pos()]]
	for group in ["enemies","npcs","allies"]:
		for actor in s[group]:
			if actor.hp<=0 or not _seen(actor.pos): continue
			var pos: Vector2 = app.enemy_view(actor) if group=="enemies" else Vector2(actor.pos)
			sprites.append([group,actor,pos])
	sprites.sort_custom(func(a,b): return a[2].y < b[2].y)
	for row in sprites:
		var a := offset + Vector2i((Vector2(row[2])*Vector2(CELL)).round()) + SPRITE
		match row[0]:
			"hero": hero_sprite(a)
			"enemies": enemy_sprite(row[1],a)
			_:
				shadow(a)
				paint_sprite(row[0],a+Vector2i(0,roundi(sin(tick*3))))
				condition_marks(a,row[1].get("conditions",{}),s.turns)

func floor_objects(offset: Vector2i, field: bool):
	var s: Dictionary = app.display_game.s
	if _seen(s.stairs): paint_sprite("cave" if field else "stairs",offset+s.stairs*CELL+SPRITE)
	if field: paint_sprite("castle",offset+Expedition.CASTLE_GATE*CELL+SPRITE)
	for p: Vector2i in s.traps:
		if not _seen(p): continue
		var a := offset+p*CELL+SPRITE
		paint_sprite("plate",a)
		for i in clampi(s.traps[p].uses,0,5): box(a.x+9+i*3,a.y+26,2,1,GOLD)
	for p: Vector2i in s.hazards:
		if _seen(p) and s.hazards[p].visible:
			paint_sprite(s.hazards[p].kind,offset+p*CELL+SPRITE)
	for p: Vector2i in s.items:
		if not _seen(p): continue
		var a := offset+p*CELL+SPRITE
		shadow(a,9)
		paint_sprite(icon_key(s.items[p]),a+Vector2i(0,roundi(sin(tick*3))))
		box(a.x+5,a.y+6,1,4,"fff2ae")
		box(a.x+4,a.y+7,3,1,"fff2ae")

func facing_frame(offset: Vector2i):
	var s: Dictionary = app.display_game.s
	# 敵、床の道具、階段に隠れないよう選択マスの四隅は最後に描く。
	var a: Vector2i = offset+(s.pos+s.face)*CELL
	for x in [0,CELL.x-1]:
		for y in [0,CELL.y-1]:
			box(a.x+x-(6 if x else 0),a.y+y-(1 if y else 0),7,2,"ff354e")
			box(a.x+x-(1 if x else 0),a.y+y-(6 if y else 0),2,7,"ff354e")
			box(a.x+x,a.y+y,1,1,"fff3cc")

func world():
	var s: Dictionary = app.display_game.s
	var hero_view: Vector2 = app.view_pos()
	var field: bool = s.get("area","dungeon")=="field"
	var view := camera_center()
	var offset := Vector2i((Vector2(224,123) - view*Vector2(CELL)).round())
	var center := Vector2i(view.round())
	var biome: String = s.get("biome","洞窟")
	for y in range(center.y-7,center.y+8):
		for x in range(center.x-9,center.x+10):
			var p := Vector2i(x,y)
			var a := offset + p*CELL
			if _seen(p):
				tile(a.x,a.y,p,s.walk,s.water,biome,field)
			else: box(a.x,a.y,CELL.x,CELL.y,"241e30")
	if field:
		for y in range(-1,11):
			for x in range(-1,11):
				var p := Vector2i(x,y)
				field_detail(p,offset+p*CELL)
	grid_overlay(offset,center)
	floor_objects(offset,field)
	actors(offset)
	if app.turning: facing_frame(offset)
	var hero := offset + Vector2i((hero_view*Vector2(CELL)).round()) + CENTER
	if app.diagonal:
		for d in [Vector2i(-1,-1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(1,1)]:
			var corner: Vector2i = hero + d*Vector2i(15,12)
			for i in 5:
				box(corner.x-d.x*i,corner.y,1,1,"fff1b0")
				box(corner.x,corner.y-d.y*i,1,1,"fff1b0")
	if app.wait_spin > 0: wait_clock(hero)
	if app.swing>0:
		var center2: Vector2i = hero+s.face*20
		for i in 8:
			var pt: Vector2 = Vector2(center2)+Vector2.from_angle(i*PI/4)*9*(1-app.swing)
			box(pt.x,pt.y,3,3,"fff4ae")
	if app.fx_t > 0:
		for f in app.fx:
			var a2: Vector2 = Vector2(offset + f.from*CELL + CENTER)
			var b2: Vector2 = Vector2(offset + f.to*CELL + CENTER)
			var head: float = clampf((1 - app.fx_t/.35) * 1.4, 0, 1)
			for k in 6:
				var q: Vector2 = a2.lerp(b2, clampf(head - k*.06, 0, 1))
				if not _seen(Vector2i(((q-Vector2(offset))/Vector2(CELL)).floor())): continue
				var category := Items.type_of({"kind":f.kind})
				var colors := ["c9f4ed","99ccdf","82a3c0"] if category=="crystal" else ["fff0c0","f2d48a","e0b468"]
				disc(q.x, q.y, 3-k/2, colors[k%3])

func _draw():
	if app.mode == "title": landscape()
	else: world()
