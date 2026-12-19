extends RefCounted
## 24px native tiles. The same tile always renders the same way; animation never changes
## collision, sampling or RNG state. Values: motif, ground, ground shadow, ground light,
## wall interior, wall body, ridge, distinguishing wall detail.
const SIZE := 24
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
	return posmod(p.x*73 + p.y*137 + p.x*p.y*19 + (p.x^p.y)*13, 7)

static func border(p: Vector2i, walk: Dictionary) -> int:
	var mask := 0
	for i in DIRS.size():
		if walk.has(p+DIRS[i]): mask |= 1<<i
	return mask

## Intrinsic pixel base. Borders are separate so 16 masks don't multiply GPU residency.
static func base(biome: String, kind: String, v: int) -> Image:
	var im := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	var c := palette(biome)
	match kind:
		"floor":
			im.fill(c[1])
			_ground(im,c,v)
		"wall","interior":
			im.fill(c[4])
			_rock(im,c,v,kind=="wall")
		"water","sea":
			var deep := Color("467e8d") if kind=="water" else Color("609da0")
			im.fill(deep)
			for i in range(2 if kind=="water" else 3):
				var u := 2+(v*11+i*5)%14
				var w := 3+(v*2+i*7)%15
				line(im,u,w,3+v%4,deep.lightened(.105))
				line(im,u+2,w-1,2,deep.lightened(.07))
	return im

static func dot(im: Image,x:int,y:int,w:int,h:int,c:Color):
	if w<=0 or h<=0:return
	im.fill_rect(Rect2i(x,y,w,h).intersection(Rect2i(0,0,SIZE,SIZE)),c)

static func line(im: Image,x:int,y:int,w:int,c:Color):
	dot(im,x,y,w,1,c)

static func _grass(im: Image,x:int,y:int,c:Color):
	line(im,x+1,y,1,c)
	line(im,x+2,y+1,1,c)
	line(im,x+5,y,1,c)
	line(im,x+3,y+2,2,c)

static func _diamond(im: Image,x:int,y:int,c:Color):
	line(im,x,y-1,1,c)
	line(im,x-1,y,3,c)
	line(im,x,y+1,1,c)

static func _ground(im: Image,c:Array,v:int):
	var x := 3+(v*7)%12
	var y := 3+(v*13)%13
	var dark: Color = c[1].lerp(c[2],.78)
	var light: Color = c[1].lerp(c[3],.76)
	# Subtle motifs leave high-contrast character and item silhouettes untouched.
	match c[0]:
		"meadow","forest","jungle","moss":
			_grass(im,x,y,dark)
			if v%3==0: _grass(im,2+(x+7)%14,2+(y+9)%15,light)
			if c[0]=="meadow" and v==5:
				_diamond(im,8,10,Color("f1dea0"))
				line(im,8,10,1,Color("cf9a63"))
			if c[0]=="forest" and v%2==0:
				line(im,x+2,y+4,4,light); line(im,x+1,y+5,3,dark)
			if c[0]=="jungle":
				line(im,x,y+1,5,dark); line(im,x+1,y,4,light)
			if c[0]=="moss": dot(im,x-2,y+4,3,2,light)
		"sand","gorge","sky","reef","snow":
			line(im,x,y,6,light); line(im,x-2,y+1,3,light)
			if c[0]=="sand" or c[0]=="gorge":
				line(im,x+4,y+3,7,dark); line(im,x+10,y+2,3,dark)
			elif c[0]=="reef":
				line(im,x-1,y+2,2,light); line(im,x+7,y-1,3,dark)
			elif c[0]=="snow" and v%3==0: _diamond(im,x+6,y+3,c[3])
			elif c[0]=="sky": line(im,x+1,y+3,4,light)
		"ruins":
			var offset := 3 + (v%3)*7
			line(im,0,18,24,dark)
			dot(im,offset,0,1,18,dark); dot(im,(offset+11)%24,19,1,5,dark)
			line(im,1,19,21,light)
			if v==0: line(im,5,9,4,light); dot(im,7,7,1,4,light)
		_:
			# Stones, sandstone grit, basalt cracks and loose crystal flecks.
			line(im,x,y,4,dark); line(im,x+1,y-1,2,light)
			if v%2==0: line(im,x+3,y+6,3,light)
			if c[0] in ["volcano","red"] and v%3==0:
				line(im,x-2,y+2,3,dark); line(im,x-3,y+3,2,dark)
			if c[0] in ["gems","gold"] and v==0: _diamond(im,x+7,y+6,light)

static func _rock(im: Image,c:Array,v:int,edge:bool):
	if not edge:
		if v%3==0:
			line(im,5+v,12,6,c[4].lerp(c[5],.27))
			line(im,8+v,11,3,c[4].lerp(c[5],.17))
		return
	im.fill(c[5])
	var x := 3+(v*5)%9
	# A strong, continuous ledge along the upper surface, with a chipped face below.
	dot(im,0,0,24,8,c[6]); line(im,0,8,22,c[4])
	line(im,2,1,15-v,c[6].lightened(.13)); line(im,14,4,8,c[5])
	line(im,x,12,8,c[4].lerp(c[5],.36)); line(im,x+2,13,5,c[5].lightened(.12))
	line(im,1,20,7,c[4].lerp(c[5],.4)); line(im,13,19,8,c[4].lerp(c[5],.4))
	match c[0]:
		"meadow","moss","forest","jungle":
			var leaves: Color = c[6].lerp(c[7],.42)
			dot(im,0,0,24,4,leaves)
			for i in 3:
				var at := 1+(v*3+i*7)%19
				dot(im,at,3,4,2+(i+v)%4,leaves)
				line(im,at,1,3,c[7].lerp(leaves,.57))
			if c[0]=="jungle": dot(im,x+6,4,2,10,c[6]); dot(im,x+4,11,3,2,c[7])
			elif c[0]=="forest": dot(im,x+1,10,2,9,c[4]); line(im,x+2,14,4,c[6])
			elif c[0]=="moss": dot(im,x,15,4,2,c[6])
		"snow","sky":
			dot(im,0,0,24,4,c[7]); dot(im,x,4,9,2,c[7])
			if c[0]=="snow": dot(im,x+5,5,2,4,c[7])
			else: line(im,x+3,13,7,c[6]); line(im,x+6,12,5,c[6])
		"sand","gorge","earth","red":
			for i in 3:
				var y := 4+i*6
				line(im,x-3,y,14,c[6].lerp(c[7],.28)); line(im,x+9,y-1,7,c[6])
		"ruins":
			for y in [5,13,20]: line(im,0,y,24,c[4])
			for i in 3: dot(im,(v*3+i*11)%23,6+i*7,1,7,c[4])
			if v==1: dot(im,8,6,8,6,c[6]); line(im,10,8,4,c[7]); dot(im,11,7,1,4,c[7])
		"reef":
			var coral: Color = c[7].lerp(c[5],.14)
			if v%2==0:
				dot(im,x+4,4,2,10,coral); dot(im,x,6,2,4,coral); line(im,x+1,10,5,coral)
				dot(im,x+8,3,2,5,coral); line(im,x+5,8,4,coral)
		"volcano","gold":
			if v%2==0 or c[0]=="gold" and v==1:
				for i in 4:
					dot(im,x+3-i,3+i*3,2,4,c[7].darkened(.16))
					if i%2==0: line(im,x+4-i,4+i*3,3,c[7])
				if c[0]=="gold": _diamond(im,x+6,9,c[7])
		"gems":
			var facet: Color = [c[7],Color("d5a8df"),Color("9dbaf1")][v%3]
			_diamond(im,x+4,6,facet); dot(im,x+3,7,3,4,facet.darkened(.15))
			dot(im,x+9,8,2,5,facet); line(im,x+2,7,2,Color("e9edf3"))
		"cavern":
			dot(im,x,4,4,5,c[6]); dot(im,x+1,8,2,5,c[6])
			line(im,x+1,7,1,c[7])
