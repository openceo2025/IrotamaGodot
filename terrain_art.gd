extends RefCounted
## 32px native tiles. The same tile always renders the same way; animation never changes
## collision, sampling or RNG state. Values: motif, ground, ground shadow, ground light,
## wall interior, wall body, ridge, distinguishing wall detail.
const SIZE := 32
const BIOMES := {
	"平原": ["meadow","a2b76c","849657","b4c97c","283e37","415c45","658455","efce89"],
	"森": ["forest","839660","667d51","99ad6d","213d3a","345647","58825c","98ba6b"],
	"洞穴": ["earth","bd9068","9e7558","cfa784","3a3040","62454a","946956","c58b65"],
	"雪": ["snow","bdd7db","93b6c8","d8e5e1","384b66","506680","8198af","d4edf0"],
	"谷": ["gorge","ce9e7c","ae8268","e3b48a","4c384b","71515a","95625b","db966c"],
	"砂漠": ["sand","dcb775","c69c65","eccb88","56434e","795b56","a77d5f","e0a967"],
	"遺跡": ["ruins","a8a88d","8a8e78","c2c1a0","343e49","505b60","7a8277","c4ad74"],
	"洞窟": ["cavern","ab9bb3","8c829e","c3b1c3","2d293c","494055","705c71","aaa0ad"],
	"海底洞窟": ["reef","78a7a4","608e97","97bdb0","253e50","3a586a","527887","eaa797"],
	"ジャングル": ["jungle","81a76e","69905f","a0ba72","1e3e3a","315f4c","527f57","a7c55d"],
	"火山": ["volcano","a58d86","8a716d","b49b90","362d3a","564049","70515a","ff9353"],
	"苔の洞窟": ["moss","90a47a","758c68","a8b88a","283b3d","435756","5e7461","a8b660"],
	"金鉱脈": ["gold","baa98a","9c8b77","ccbb9a","34323f","574e58","76665f","f9c760"],
	"宝石の洞窟": ["gems","b0a2c5","998ab1","c4b5d4","332e4c","51435e","776186","8de6d9"],
	"空域洞窟": ["sky","abc4cb","8ba5b8","c8dada","39485d","53647a","79909f","d5ece7"],
	"赤い洞窟": ["red","c2968b","a27771","d5aa98","432e3c","68404e","895562","dc8779"],
}
# Clockwise cardinal mask, bits N E S W.
const N := 1
const E := 2
const S := 4
const W := 8
const DIRS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
static var _palettes := {}

static func palette(biome: String) -> Array:
	if _palettes.has(biome): return _palettes[biome]
	var source: Array = BIOMES.get(biome,BIOMES["洞窟"])
	var colors := [source[0]]
	for i in range(1,source.size()): colors.append(Color(source[i]))
	_palettes[biome] = colors
	return colors

static func variant(p: Vector2i) -> int:
	# 格子の偶奇が同じ場所に同じ花や割れ目が並ばないようにする。
	return posmod(hash(p),12)

static func border(p: Vector2i, walk: Dictionary) -> int:
	var mask := 0
	for i in DIRS.size():
		if walk.has(p+DIRS[i]): mask |= 1<<i
	return mask

## 32×32 の原画を地面、段差の上面、手前の岩肌で描き分ける。
## 位置ごとの種を使うため、ゲーム本体の乱数・当たり判定には影響しない。
static func base(biome: String, kind: String, v: int) -> Image:
	var im := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	var c := palette(biome)
	var rng := RandomNumberGenerator.new()
	rng.seed = 14513 * (v+1) + biome.hash()
	match kind:
		"floor": _ground(im,c,rng,v)
		"wall","interior": _wall(im,c,rng,kind=="wall",v)
		"water","sea":
			var deep := Color("457a91") if kind=="water" else Color("478f99")
			im.fill(deep)
			for i in 12:
				var x := rng.randi_range(-2,30)
				var y := rng.randi_range(0,31)
				var width := rng.randi_range(3,10)
				dot(im,x,y,width,2,deep.lerp(Color("20476f"),.14))
				line(im,x+2,y-1,width-2,deep.lightened(.09))
				if i%4==0: line(im,x+1,y-2,3,deep.lightened(.28))
	return im

static func dot(im: Image,x:int,y:int,w:int,h:int,c:Color):
	if w<=0 or h<=0: return
	var clipped := Rect2i(x,y,w,h).intersection(Rect2i(0,0,SIZE,SIZE))
	if clipped.has_area(): im.fill_rect(clipped,c)

static func line(im: Image,x:int,y:int,w:int,c:Color):
	dot(im,x,y,w,1,c)

static func _sprig(im: Image,x:int,y:int,c:Color):
	line(im,x,y,2,c)
	line(im,x+1,y+1,2,c)
	line(im,x+5,y,1,c)
	line(im,x+4,y+1,1,c)
	line(im,x+3,y+2,2,c)

static func _diamond(im: Image,x:int,y:int,c:Color):
	line(im,x,y-1,1,c)
	line(im,x-1,y,3,c)
	line(im,x,y+1,1,c)

static func _ground(im: Image,c:Array,rng:RandomNumberGenerator,v:int):
	var motif: String = c[0]
	var base_color: Color = c[1]
	var shade: Color = c[2]
	var light: Color = c[3]
	im.fill(base_color)
	# 低いコントラストで土の濃淡を重ね、道具の輪郭を埋もれさせない。
	for i in 16:
		var x := rng.randi_range(-5,31)
		var y := rng.randi_range(-4,31)
		var w := rng.randi_range(4,12)
		var h := rng.randi_range(2,6)
		var col := base_color.lerp(shade if i%2==0 else light,rng.randf_range(.12,.36))
		dot(im,x,y,w,h,col)
		dot(im,x+2,y-1,w-4,h+2,col)
	for i in 22:
		var x := rng.randi_range(0,31)
		var y := rng.randi_range(0,31)
		line(im,x,y,rng.randi_range(1,3),base_color.lerp(shade if i%3 else light,.52))
	var x := 3+(v*7)%22
	var y := 4+(v*13)%21
	match motif:
		"meadow","forest","moss","jungle":
			for i in (4 if motif=="meadow" else 6):
				var u := rng.randi_range(0,27)
				var j := rng.randi_range(3,28)
				_sprig(im,u,j,shade.darkened(.05 if i%3 else .13))
				line(im,u+2,j-1,1,light.lightened(.14))
				line(im,u+3,j,1,shade)
				line(im,u+5,j-1,2,light)
			if v in [1,7] or (v%3==0 and motif=="jungle"):
				var flower := Color("fff0a5") if v==1 else Color("ffd7bb")
				dot(im,x,y+1,1,3,shade.darkened(.16))
				line(im,x-2,y+2,2,shade)
				_diamond(im,x,y,flower)
				dot(im,x,y,1,1,Color("d98357"))
				line(im,x+3,y+3,2,flower)
				line(im,x+4,y+4,2,shade)
			elif v%3==0:
				line(im,x,y,5,shade)
				line(im,x+1,y-1,3,light)
		"ruins":
			for j in [0,16]:
				line(im,0,j,32,shade)
				line(im,0,j+1,32,light)
				dot(im,j,j,1,16,shade)
				dot(im,j+1,j+1,1,15,light)
			if v%4==0:
				for i in 8: line(im,x+i/3,y+i,1,shade)
				_sprig(im,18,13,Color("628250"))
		"sand","sky","snow":
			for i in 3:
				var u := rng.randi_range(-4,18)
				var j := rng.randi_range(2,29)
				for k in 3:
					line(im,u+4*k,j+k,6,base_color.lerp(light,.88))
					line(im,u+4*k,j+k+1,5,base_color.lerp(shade,.43))
			if motif!="sand" and v%3==1: _diamond(im,x,y,Color("f8fffd"))
		"reef":
			for i in 3:
				var u := rng.randi_range(1,19)
				var j := rng.randi_range(2,26)
				line(im,u,j,6,light)
				line(im,u+5,j+1,5,light)
			if v%3==0: _sprig(im,x,y,Color("4d8872"))
		_:
			for i in 5:
				var u := rng.randi_range(0,29)
				var j := rng.randi_range(2,30)
				line(im,u,j,3,shade)
				line(im,u,j-1,2,light)
			if v%3 == 0:
				for i in 6:
					line(im,x+i,y+i/2,2,shade)
					line(im,x+i,y+i/2+1,1,light)
			if motif in ["gold","gems","volcano","red"] and v%3==1:
				line(im,x,y,3,c[7])
				line(im,x+4,y-2,2,c[7])

static func _slab(im: Image,x:int,y:int,w:int,h:int,mid:Color,top:Color,low:Color):
	dot(im,x+2,y,w-4,h,low)
	dot(im,x,y+2,w,h-4,low)
	dot(im,x+1,y+1,w-2,h-2,mid)
	dot(im,x+2,y,w-4,2,top)
	dot(im,x+1,y+2,2,h-5,top)
	line(im,x+4,y+2,w/3,mid.lightened(.07))
	line(im,x+w/2,y+h-3,w/2-1,low)

static func _crown(im: Image,x:int,y:int,base:Color,light:Color,shade:Color):
	# 不規則に重ねた葉の房。明るい輪郭は上と左、右下は落ち影。
	dot(im,x+2,y+3,8,7,shade)
	dot(im,x,y+4,12,4,shade)
	dot(im,x+1,y+2,9,6,base)
	dot(im,x+3,y,5,9,base)
	dot(im,x+3,y+1,4,2,light)
	line(im,x+1,y+3,3,light)
	line(im,x+7,y+4,2,light)
	line(im,x+4,y+6,2,shade)
	line(im,x+5,y+7,2,shade)

static func _wall(im: Image,c:Array,rng:RandomNumberGenerator,edge:bool,v:int):
	var motif: String = c[0]
	var dark: Color = c[4]
	var mid: Color = c[5]
	var ridge: Color = c[6]
	var detail: Color = c[7]
	var leafy := motif in ["meadow","forest","jungle","moss"]
	var cap := 15 if edge else 32
	im.fill(dark.darkened(.16))
	# 崖の前面。水平の継ぎ目と縦の割れ目で高さを出す。
	if edge:
		for j in 2:
			var x := -rng.randi_range(2,10)
			while x<32:
				var w := rng.randi_range(9,19)
				var y := 14+j*9
				var face := mid.lerp(dark,.12+j*.35+rng.randf_range(0,.18))
				_slab(im,x,y,w,9,face,face.lerp(ridge,.41),dark)
				dot(im,x+w-4,y+3,2,4,dark.lerp(face,.46))
				x += w
		line(im,0,31,32,dark.darkened(.15))
	# 上面を不揃いの岩・草木で埋める。
	var base_color := mid.lerp(dark,.27 if edge else .67)
	dot(im,0,0,32,cap,base_color)
	for row in (2 if edge else 4):
		var x := -rng.randi_range(1,13)
		while x<32:
			var w := rng.randi_range(9,18)
			var y := row*8-rng.randi_range(1,3)
			var top := ridge.lerp(mid,.57) if edge else mid.lerp(dark,.36)
			var face := mid.lerp(dark,rng.randf_range(.06,.35) if edge else rng.randf_range(.45,.76))
			_slab(im,x,y,w,10,face,top,dark)
			if leafy: _sprig(im,x+w/2-2,y+2,top.lightened(.06))
			x += w
	if leafy:
		var green := ridge.lerp(mid,.45) if edge else mid.lerp(dark,.36)
		var count := 5 if edge else (8 if motif=="meadow" else 14)
		for i in count:
			var x := rng.randi_range(-5,29)
			var y := rng.randi_range(-5,cap-6)
			var base := green.lerp(dark,rng.randf_range(.0,.42))
			var lit := base.lerp(ridge,.62 if edge else .35)
			_crown(im,x,y,base,lit,dark.darkened(.12))
	elif not edge:
		for i in 5:
			var x := rng.randi_range(0,30)
			var y := rng.randi_range(0,30)
			line(im,x,y,3,dark.lightened(.1))
			line(im,x+1,y+1,2,dark)
		if v in [1,4,8,11] and motif in ["gold","gems","volcano","red","reef"]:
			var x := rng.randi_range(5,22)
			var y := rng.randi_range(5,22)
			_diamond(im,x,y,detail.lerp(dark,.38))
			line(im,x+3,y+3,2,detail.lerp(dark,.5))
	if not edge: return
	if leafy or motif in ["snow","sky"]:
		var rim := ridge if leafy else detail
		for x in range(0,32,4):
			var y := rng.randi_range(10,13)
			var depth := rng.randi_range(2,5)
			dot(im,x,9,4,y-7,rim)
			line(im,x,y+1,4,rim.lightened(.15))
			dot(im,x,y+2,2,depth,mid)
			if leafy and x%8==0:
				dot(im,x+2,y+2,1,rng.randi_range(3,9),ridge)
				_sprig(im,x-2,y-3,rim.lightened(.23))
			elif motif=="snow": dot(im,x+1,y+2,1,depth+1,Color("a4d6e6"))
	elif motif in ["volcano","red","gold","gems","reef"]:
		for i in 3:
			var x := rng.randi_range(2,29)
			var y := rng.randi_range(4,15)
			if motif in ["volcano","red"]:
				for k in rng.randi_range(4,9):
					x += rng.randi_range(-1,1)
					line(im,x-1,y+k,3,detail.darkened(.35))
					line(im,x,y+k,1,detail)
			else:
				var h := rng.randi_range(3,8)
				dot(im,x-1,y,4,h,dark)
				dot(im,x,y-1,2,h,detail)
				dot(im,x,y,1,h-2,detail.lightened(.42))
				line(im,x,y+h-1,3,detail.darkened(.34))
	elif motif=="ruins":
		line(im,0,12,32,detail)
		line(im,0,13,32,mid)
		if v%2==0: _diamond(im,15,19,detail)
	else:
		for i in 3: line(im,rng.randi_range(0,27),rng.randi_range(5,15),3,detail.lerp(mid,.38))
