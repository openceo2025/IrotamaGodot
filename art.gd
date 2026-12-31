extends Node2D

const Monsters = preload("res://monsters.gd")
const Items = preload("res://items.gd")
const Terrain = preload("res://terrain_art.gd")
const Expedition = preload("res://expedition.gd")
## 原画は32×32。地面の奥行きを3/4に縮め、壁の上側を8px高くする。
const CELL := Vector2i(32,24)
const CENTER := Vector2i(16,12)
const SPRITE := Vector2i(4,0)
static var _item_cache := {}
var _tile_cache := {}
var app
var tick := 0.0
const NIGHT = "291e36"
const GOLD = "ffce73"
const PAL = {
	"#":"291e36","w":"fff9de","s":"e9d9cf","d":"b49ca9","r":"fa9584","b":"60374a",
	"g":"b3df56","h":"def58c","m":"7fb744","l":"437445","f":"e0a355","o":"ffcf69",
	"t":"6cb2ba","a":"b4e7e0","c":"ff6856","k":"995043","p":"fdb1bb","u":"cf5c7f"}
const WHITE = [
	"      ######      ",
	"    ##wwwwww##    ",
	"   #wwwwwwwwww#   ",
	"  #wwwwwwwwwwww#  ",
	" #wwwwwwwwwwwwww# ",
	" #wwwwwwwwwwwwww# ",
	"#wwwwwwwwwwwwwwww#",
	"#wwww#wwwwww#wwww#",
	"#wwww#wwwwww#wwww#",
	"#wwrrwwwwwwwwrrww#",
	"#swwwwwwbbwwwwwws#",
	" #swwwwwwwwwwwws# ",
	" #sswwwwwwwwwwss# ",
	"  #dssssssssssd#  ",
	"   ##dddddddd##   ",
	"     ########     "]
const GREEN = [
	"          ###   ",
	"     ## ##hg#   ",
	"    #mg#ggm#    ",
	"     #ml###     ",
	"    #######     ",
	"  ##hhggggg##   ",
	" #ghggggggggg#  ",
	" #ggggggggggg#  ",
	"#ggg#ggggg#ggg# ",
	"#gggg#ggg#gggg# ",
	"#ggrrgggggrrgg# ",
	"#mggggbbbggggm# ",
	" #mmgggggggmm#  ",
	" #llmmmmmmmll#  ",
	"  ###########   "]
const SWORD = [
	"           ####","          #aww#","         #aww# ","        #aww#  ",
	"   ##  #aww#   ","  #oo##aww#    ","   #fo#ww#     ","    #fo##      ",
	"    #kfo#      ","   #ck#fo#     ","  #ck# #o#     "," #oo#   #      ","  ##           "]
const SHIELD = [
	"      ##      ","   ###oo###   ","###ooffffoo###","#ofttttttttfo#","#fttttaattttf#",
	"#ftttaowatttf#","#fttaowwoattf#","#ftttaowatttf#"," #ftttaatttf# "," #fottttttof# ",
	"  #fofttfof#  ","   #foooof#   ","    ##ff##    ","      ##      "]

const COIN = [
	"   ####   ","  #oooo#  "," #ooffoo# ","#oof##foo#","#ofoooofo#","#oooffooo#"," #fooook# ","  #kkkk#  ","   ####   "]
const BUN = [
	"    ######    ","  ##wwwwww##  "," #wwwwwwwwww# ","#wwwwwooowwww#",
	"#wwwwfoofwwww#","#ssssssssssss#"," #ssssssssss# ","  ##########  "]
const AMMO = [
	"     ###    ","    #ooo#   ","   #ooooo#  ","   #offfo#  ",
	" ####ff#### ","#fook##oofk#","#ffk#  #ffk#"," ###    ### "]
const BUNDLE = [
	"  ####    ","  #ff#    ","   ##     ","  #oo##   "," #oootf#  ","#oootttf# ",
	"#ofttttf# ","#fffffff# "," ######## "]
const CRYSTAL = [
	"       #      ","      #a#     ","     #aww#    ","    #aatww#   ","   #aaattww#  ",
	"   #attwwwt#  ","    #ttwwt#   ","     #ttt#    ","      #t#     ","       #      "]
const TRAP = [
	"    ######    ","  ##tttttt##  "," #taaaaatttt# ","#tthh##hhaatt#",
	"#ttt#ff#ttttt#"," #tt#oo#tttt# ","  ##tttttt##  ","   #f####f#   "]
const CAVE_MOUTH = [
	"         #######        ","      ###hhhhhmm##      ","    ##hggmmgggllll#     ",
	"   #ggmhgmmlllmmlld#    ","  #mmmllldddddlllssd#   ","  #mlddddsdddddssssd#   ",
	" #dlddssss####ssbssdd#  "," #ddssss##bbbb##ssssd#  ","#ddsss##bbb##bbb#ssssd# ",
	"#ddss#bbb######bb#sssd# ","#dsss#bb########b#ssssd#","#dss#bb##########b#ssdd#",
	"#dss#b###########b#ssdd#","#dss#b#############sssd#",
	"#dss###############ssd# ","#sss######bbbbbb###ssdd#",
	"#dds###bbbssssssbb#ddsd#"," ####bbddssssssssddbb## "]
const CAVE_PAL := {"#":"28273a","h":"b5c775","g":"849b61","m":"6b8960","l":"526e59",
	"d":"746960","s":"978a72","b":"493e46"}
const LEAF := [
	"         ###","     ####hg#","   ##hhgggm#","  #hhgggwgm#",
	" #hhgggwgml#"," #hgggwgmml#"," #gggwgmmll#"," #ggwgmmll# ",
	" #gwgmmll#  ","  #glll##   "," #l####     ","##          "]
const ICONS := {"leaf":LEAF,"weapon":SWORD,"shield":SHIELD,"food":BUN,"shot":AMMO,"crystal":CRYSTAL,
	"trap":TRAP,"bundle":BUNDLE,"coin":COIN}
## モンスターの形。文字の色はモンスターごとのパレットで決まる。
const SHAPES = {
	"aurora":[
		"       #       ","      #y#      ","     #hyx#     ","  ###xyxm###   ",
		" #hyyyyyymmm#  ","#hxxxxxxxxxms# ","#hmmmmmmmmmms# ",
		"#mm#mmmmm#mms# ","#mm#mmmmm#mms# ","#myym###myyms# ",
		" #xxxxxxxxxs#  ","  #ssssssss#   ","   ########    "],
	"daruma":[
		"      #x#      ","   ###xhx###   ","  #hhmmmmmms#  ",
		" #hmmmmmmmmms# "," #mxxxxxxxxxm# ","#mx##xxxxx##xm#",
		"#mxhx#xxx#xhxm#","#mxxeexxxeexxm#","#smxx#####xxms#",
		"#smmxxxxxxxmms#"," #mmyymxmmyym# "," #smymxxxmymms#",
		"  #ssmmxmmss#  ","   #########   "],
	"waraji":[
		"     ######     ","   ##hhhhmh##   ","  #hhm#mm#mmm#  ",
		" #hmm#hhmm#mmm# "," #mm#mmmmmm#mms#","#hm#hhmmmmm#sms#",
		"#mm#mmmmmms#mss#","#s#ssssssss#sss#"," ##xx####xx#### ",
		" #x#xxmmxx#xs#  ","#ys###ss###ssy# "," ## #x##x# ##   ",
		"     #  #       "],
	"electric":[
		"    #     #    "," #  #x#  #x#   "," #x##hx##xx# # ",
		" #xxhhhhhxx##x#","  #hhmmmmhmxx# "," #hmmmmmmmmms# ",
		"#xhm##mmm##msx#"," #hmxemmmexms# "," #hmxxx#xxxms# ",
		"#xxshmmmmmsmxx#"," ##xsssssss#x# ","  #x##xxx##  # ",
		" #x#  #x#      "," #     #       "],
	"bomb": [
		"          #y#   ","         #xx#   ","      ###x##    ","    ##hhxhm##   ",
		"   #hhmmmmmmm#  ","  #hmmmmmxmmmm# ","  #mm#mmmm#mmm# "," #mmm#mmmm#mmmm#",
		" #mrrmmmmmmrrmm#"," #mmmmm##mmmmmm#","  #smmmmmmmmms# ","   #sssssssss#  ",
		"  ##xx#####xx## ","   ##       ##  "],
	"drink": [
		"     ######     ","    #xxyyxx#    ","     #hhhh#     ","     #hmmh#     ",
		"    #hmmmmh#    ","   #hmmmmmmh#   ","  #hmmmmmmmmm#  ","  #m#mmmmmm#m#  ",
		"  #m#mmmmmm#m#  ","  #mrrmxxmrrm#  ","  #mmmyyyymms#  ","  #smmmyymmss#  ",
		"   #ssssssss#   ","    ########    "],
	"mole": [
		"   ##       ##  ","  #yy#     #y#  ","  #yx######xx#  ","   #hhhhhmmm#   ",
		"  #hmmmmmmmmm#  "," #mm#mmmmm#mmm# "," #mm#mmmmm#mmm# ","#mmrrmyyyymrrmm#",
		"#mmmmyyxxymmmmm#"," #smmm##mmmmmss#"," #xyy#mmmm#yyx# ","#yyx#ssssss#xyy#",
		" ### ###### ### "],
	"mochi": [
		"     ######     ",
		"   ##hhmmmm##   ",
		"  #hhmmxmmmmm#  ",
		" #hmmmmmmmxmmm# ",
		" #mmxmmmmmmmmm# ",
		"#mmmmmmmmmmmxmm#",
		"#mmm#mmmmmm#mmm#",
		"#mmm#mmmmmm#mmm#",
		"#mmrrmmmmmmrrmm#",
		"#smmmmm##mmmmms#",
		" #ssmmmmmmmmss# ",
		"  ##ssssssss##  ",
		"    ########    "],
	"sprout": [
		"  ###     ###   ",
		" #hhm#   #mhh#  ",
		" #hmmm# #mmmh#  ",
		"  #smmm#mmms#   ",
		"   ##s#x#s##    ",
		"      #x#       ",
		"     #xxx#      ",
		"    #xxxxx#     ",
		"   #x#xxx#x#    ",
		"   #xxxxxxx#    ",
		"   #x#####x#    ",
		"   #xx#r#xx#    ",
		"    #xxxxx#     ",
		"     #yyy#      ",
		"    # # # #     "],
	"rabbit": [
		"   ##     ##    ",
		"  #hm#   #hm#   ",
		"  #hm#   #hm#   ",
		"  #xm#   #xm#   ",
		"  #xm#   #xm#   ",
		"  #mm#####mm#   ",
		" #hmmmmmmmmmm#  ",
		"#hmmmmmmmmmmmm# ",
		"#mm#mmmmmm#mmm# ",
		"#mm#mmmmmm#mmm# ",
		"#mrrmmm#mmmrrm# ",
		"#smmmm#x#mmmms# ",
		" #ssmmmmmmmss#  ",
		"  #sss####sss#  ",
		"   ###    ###   "],
	"balloon": [
		"  ##        ##  ",
		" #hm#      #mh# ",
		" #hmm######mmh# ",
		" #hmmmmmmmmmmh# ",
		"#hmmmmmmmmmmmmm#",
		"#mmm#mmmmmm#mmm#",
		"#mmm#mmmmmm#mmm#",
		"#mrrmmmm#mmmrrm#",
		"#mmmmmm#y#mmmmm#",
		" #mmmmmmmmmmmm# ",
		"  #smmmmmmmms#  ",
		"   ##ssssss##   ",
		"     ##ss##     ",
		"       #x       ",
		"      #x        ",
		"       #x       "],
	"pine": [
		"     #  #  #    ",
		"    #y##y##y#   ",
		"     #yyyyy#    ",
		"    #yy#y#yy#   ",
		"    ##mmmmm##   ",
		"   #hmxmmmxmm#  ",
		"  #hmmmxmxmmmm# ",
		"  #mm#mmxm#mmm# ",
		"  #mm#mxmxm#mm# ",
		"  #mrrmmmmmrrm# ",
		"  #mxmmm#mmmxm# ",
		"  #smmxmmmxmms# ",
		"   #ssmmxmmss#  ",
		"    ##sssss##   ",
		"      #####     "],
	"dragon": [
		"  #y#     #y#   ",
		"  #yy#   #yy#   ",
		"   #hm###mm#    ",
		"  #hmmmmmmmm#   ",
		" #hmmmmmmmmmm#  ",
		" #mm##mmmm##m#  ",
		" #mm##mmmm##m#  ",
		" #mmmmmmmmmmmm# ",
		" #mxxxxxxxxxxm# ",
		" #mx#xx#xx#xxm# ",
		"  #mxxxxxxxxm#  ",
		" #smmmmmmmmmms# ",
		"#ssm#mmmmmm#mss#",
		"#s##s##ss##s##s#",
		" #  ##    ##  # "],
	"drop": [
		"       ##       ",
		"      #hm#      ",
		"     #hmmm#     ",
		"    #hmmmmm#    ",
		"   #hmmmmmmm#   ",
		"  #hmmmmmmmmm#  ",
		"  #hm#mmmmm#m#  ",
		" #hmm#mmmmm#mm# ",
		" #mmmmmmmmmmmm# ",
		" #mrrmmmmmmrrm# ",
		" #mmmmm#x#mmmm# ",
		" #smmmmmmmmmms# ",
		"  #ssmmmmmmss#  ",
		"   ##ssssss##   ",
		"     ######     "],
	"soldier": [
		"       ##       ",
		"      #yy#      ",
		"    ##xxxx##    ",
		"   #xxxxxxxx#   ",
		"  #xxhxxxxxxx#  ",
		" ############## ",
		" #mmmmmmmmmmmm# ",
		"#mm###mmmm###mm#",
		"#mm#e#mmmm#e#mm#",
		"#mm###mmmm###mm#",
		"#mmmmmm##mmmmmm#",
		"#smm#m#mm#m#mms#",
		" #ssmmmmmmmmss# ",
		"  ##ssssssss##  ",
		"    ########    "],
	"mountain": [
		"       ##       ",
		"      #yy#      ",
		"     #yyyy#     ",
		"    #yhmmyy#    ",
		"   #hmmmmmmm#   ",
		"   #mm#mm#mm#   ",
		"  #hmm#mm#mmm#  ",
		"  #mmmmmmmmmm#  ",
		" #mmrrm##mrrmm# ",
		" #mmmm#xx#mmmm# ",
		"#hmmmmm##mmmmms#",
		"#mmmmmmmmmmmmms#",
		"#smmmmmmmmmmmss#",
		"#ssssssssssssss#",
		"################"],
	"shell": [
		"      ####      ",
		"    ##hhmm##    ",
		"   #hmmxxxmm#   ",
		"  #hmxxmmmxmm#  ",
		"  #mxmmxxmxmm#  ",
		" #mmxmxmmxmxmm# ",
		" #mmxmmxxmmxmm# ",
		" #mmmxmmmmxmms# ",
		" #smmmxxxxmmss# ",
		"#yy#ssmmmmss#yy#",
		"#y#y#ssssss#y#y#",
		" #yyyyyyyyyyyy# ",
		"  ############  "],
	"cat": [
		" ##        ##   ",
		" #m#      #m# ##",
		" #mr######rm##m#",
		" #mmmmmmmmmm#mm#",
		"#mmmmmmmmmmmmmm#",
		"#mm#mmmmmm#mmm# ",
		"#mm#mmmmmm#mm#  ",
		"#mrrmm#mmmrrm#  ",
		"#mmmmm#y#mmmm#  ",
		" #mmmmmmmmmm#   ",
		" #xxxxxxxxxx#   ",
		" #mmmm#yy#mm#   ",
		" #mmm#yyyy#m#   ",
		" #smm#yyyy#s#   ",
		"  ###########   "],
	"snake": [
		"     #####      ",
		"    #hmmmm#     ",
		"   #hm#mm#m#    ",
		"   #mm#mm#m#    ",
		"   #mmmmmmm#    ",
		"    #mmrmm#     ",
		"     #mm#  ##   ",
		"     #mm# #x#   ",
		"   ##mmmm##x#   ",
		"  #hmmxxxmmm#   ",
		" #hmxmmmmmxmm#  ",
		" #mxmmmmmmmxm#  ",
		" #smmmmmmmmms#  ",
		"  ##ssssssss##  ",
		"    ########    "],
	"fish": [
		"           ##   ",
		"       ####hs#  ",
		"  ##  #hhmmms#  ",
		" #xx##hhmmmmmm# ",
		" #xxxmmmmmm#mmm#",
		"  #xxmsmmmmmmm# ",
		"  #xsmmmmmmmms# ",
		" #xx##myyyss#   ",
		"  ##  ######    "],
	"stone": [
		"      #####     ",
		"   ###hhhhm##   ",
		"  #hhhmmmmmmm#  ",
		" #hmmmmmsmmmmm# ",
		"#hmm#mmmsm#mmmm#",
		"#mmmmmmmmsmmmmm#",
		"#smmmmxyymmmmms#",
		" #ssssmmmmmsss# ",
		"  ##sssssss##   ",
		"    #######     "],
	"funst": [
		"      ####      ",
		"   ###hmmh###   ",
		"  #mmyymmmyxm#  ",
		" #hmmmmmmmmmmh# ",
		"#hmm#mmmmmm#mmh#",
		"#mmmmmmmymmmmmm#",
		" #smmm#yy#mmms# ",
		"  #ssssssssss#  ",
		"   #mm####mm#   ",
		"    ##    ##    "],
}

func box(x,y,w,h,c):
	draw_rect(Rect2(roundi(x),roundi(y),w,h), Color(c))

func disc(x,y,r,c):
	for j in range(-r,r+1):
		var span := roundi(sqrt(r*r-j*j))
		box(x-span,y+j,2*span+1,1,c)

func stamp(pattern, x, y, z=1, pal := {}):
	for row in pattern.size():
		var line: String = pattern[row]
		for col in line.length():
			var ch := line[col]
			if ch != " ":
				box(x+col*z,y+row*z,z,z,pal.get(ch, PAL.get(ch, NIGHT)))

## Both the item list and loot on the floor call this same category-only atlas.
## No kind-specific shapes, tints, quantity, or identification state are consulted.
static func icon_key(item: Dictionary) -> String:
	return "coin" if item.get("kind")=="円" else Items.type_of(item)

static func icon_image(key: String) -> Image:
	var im := Image.create_empty(16,16,false,Image.FORMAT_RGBA8)
	var rows: Array = ICONS.get(key,[])
	if rows.is_empty(): return im
	var width := 0
	for row: String in rows: width = maxi(width,row.length())
	var ox := floori((16-width)/2.0)
	var oy := floori((16-rows.size())/2.0)
	for y in rows.size():
		for x in rows[y].length():
			var ch: String = rows[y][x]
			if ch != " ": im.set_pixel(x+ox,y+oy,Color(PAL.get(ch,NIGHT)))
	return im

static func category_icon(item: Dictionary) -> Texture2D:
	var key := icon_key(item)
	if not _item_cache.has(key): _item_cache[key] = ImageTexture.create_from_image(icon_image(key))
	return _item_cache[key]

func item_sprite(item: Dictionary, x:int, y:int):
	draw_texture(category_icon(item), Vector2(x+4,y+4))

func monster(kind: String, x, y):
	var m: Dictionary = Monsters.MONSTERS.get(kind, Monsters.MONSTERS["ずんだもち"])
	var shape = GREEN if m.shape == "zunda" else SHAPES.get(m.shape,SHAPES["mochi"])
	var pal: Dictionary = {"#": NIGHT, "e": NIGHT, "r": "fa9584"}
	if m.shape == "zunda": pal = {}
	pal.merge(m.pal, true)
	var w: int = shape[0].length()
	stamp(shape, x + 12 - w/2, y + 20 - shape.size(), 1, pal)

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
	stamp(WHITE,318,161+roundi(sin(tick*2)),3)
	stamp(GREEN,384,177+roundi(sin(tick*3)),2)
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

func exit_marker(a: Vector2i, field:bool):
	if field:
		box(a.x+1,a.y+18,22,4,"738853")
		stamp(CAVE_MOUTH,a.x,a.y+1,1,CAVE_PAL)
		# Shallow steps visually lead into the solid dark arch, not off its side.
		box(a.x+6,a.y+19,12,2,"bcac8a"); box(a.x+5,a.y+21,14,1,"d6bc8e")
	else:
		box(a.x+1,a.y+1,22,22,"ffeead")
		box(a.x+2,a.y+2,20,20,NIGHT)
		for j in 4:
			box(a.x+4+j,a.y+4+j*4,16-j*2,2,["ffe9ac","edb775","b07a60","775062"][j])

func castle_marker(a: Vector2i):
	# 石垣、漆喰、二重の瓦屋根と金の鯱。
	var x := a.x+12
	var y := a.y+19
	box(x-13,y-1,26,4,"475348")
	box(x-12,y-3,24,5,"7f8581")
	for i in range(-11,11,5): box(x+i,y,4,1,"c7c2a0")
	for stage in 2:
		var h := y-9-stage*7
		var w := 10-stage*4
		box(x-w-1,h-1,w*2+2,8,NIGHT)
		box(x-w,h,w*2,6,"e7cc9c")
		box(x-w,h+1,w*2,2,"fff5ca")
		for side in [-1,1]:
			box(x+side*(w-2)-1,h+1,2,3,"714247")
			box(x+side*(w+2)-1,h-3,2,3,GOLD)
		for j in 4:
			var width := w+1-j*2
			box(x-width,h-j-1,width*2,2,NIGHT)
			box(x-width,h-j-2,width*2,1,["518583","376569","4c8e91","99c5ac"][j])
		box(x-2,h-6,4,1,GOLD)
	box(x-4,y-7,8,8,"af4141")
	box(x-2,y-6,4,7,NIGHT)
	box(x-5,y+1,10,1,"eee0b6")
	box(x-6,y+2,12,1,"bcab8a")
	box(x-7,y+3,14,1,"efcd96")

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

func trap_plate(a:Vector2i, uses:int):
	# Arming unfolds a recognizable low plate, unlike the tied portable trap sprite.
	# Once armed charges are public; the pressure plate never spoils its hidden subtype.
	box(a.x+2,a.y+14,20,5,NIGHT); box(a.x+4,a.y+9,16,8,NIGHT)
	box(a.x+5,a.y+10,14,5,"6c8490"); box(a.x+3,a.y+15,18,2,"55636e")
	box(a.x+7,a.y+11,10,1,"a9cdca")
	box(a.x+10,a.y+10,4,5,"dfaf7e"); box(a.x+9,a.y+11,6,2,"ffe09b")
	for i in clampi(uses,0,5): box(a.x+5+i*3,a.y+17,2,1,"f3cc8b")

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
	if _seen(s.stairs): exit_marker(offset+s.stairs*CELL+SPRITE,field)
	if field: castle_marker(offset+Expedition.CASTLE_GATE*CELL+SPRITE)
	for p: Vector2i in s.get("traps",{}):
		if _seen(p): trap_plate(offset+p*CELL+SPRITE,s.traps[p].get("uses",0))
	for p: Vector2i in s.items:
		if not _seen(p): continue
		var a: Vector2i = offset + p*CELL + SPRITE
		box(a.x+5,a.y+18,14,3,"382d4748")
		var bob := roundi(sin(tick*3))
		item_sprite(s.items[p],a.x,a.y+bob)
		box(a.x+3,a.y+4,1,4,"fff2ae")
		box(a.x+2,a.y+5,3,1,"fff2ae")
	for e in s.enemies:
		if not _seen(e.pos): continue
		var a := offset + Vector2i((app.enemy_view(e)*Vector2(CELL)).round()) + SPRITE
		if app.display_game.buried(e):
			box(a.x+4,a.y+15,16,3,"33233880")
			for i in 3:
				var bump := roundi(sin(tick*6+i*2)*2)
				box(a.x+5+i*5,a.y+13+bump,5,4,Monsters.MONSTERS[e.kind].burrow)
				box(a.x+5+i*5,a.y+13+bump,4,1,"edbe85")
			continue
		var m: Dictionary = Monsters.MONSTERS.get(e.kind, {})
		var floating: bool = m.get("float", false)
		box(a.x+4,a.y+17+(3 if floating else 0),16,4,"30283c60")
		var lunge: Vector2 = app.strike_motion(e)
		a += Vector2i(lunge.round())
		if lunge.length() > 4:
			var hit := a+Vector2i(12,12)+Vector2i((lunge*1.8).round())
			box(hit.x-3,hit.y,7,1,"ff8b63")
			box(hit.x,hit.y-3,1,7,"ffe5b2")
			box(hit.x-1,hit.y-1,3,3,"fff7dc")
		monster(e.kind, a.x, a.y+1+roundi(sin(tick*4+e.id)) - (3 if floating else 0))
		condition_marks(a,e.get("conditions",{}),s.turns)
	for group in ["npcs","allies"]:
		var tint := {"w":"ffb186","s":"ed8367","d":"c55b50"} if group=="npcs" else {"w":"ddcfff","s":"b99ce9","d":"8368bb"}
		for actor in s.get(group,[]):
			if actor.hp <= 0 or not _seen(actor.pos): continue
			var a: Vector2i = offset + actor.pos*CELL + SPRITE
			box(a.x+4,a.y+17,16,4,"30283c60")
			stamp(WHITE,a.x+3,a.y+3+roundi(sin(tick*3)),1,tint)
			condition_marks(a,actor.get("conditions",{}),s.turns)
	var hero := offset + Vector2i((hero_view*Vector2(CELL)).round()) + CENTER
	box(hero.x-9,hero.y+5,18,5,"30283c69")
	var push: Vector2i = s.face*roundi(app.swing*4)
	var hop := -roundi(absf(sin(app.walk_t*PI))*3) if app.walking() else roundi(sin(tick*3))
	var hero_tint := {}
	if app.display_game.timed("protection"): hero_tint = {"s":"b9e7de","d":"83bbc6"}
	if app.display_game.timed("sleep"): hero_tint["w"] = "dfd3ef"
	stamp(WHITE,hero.x-9+push.x,hero.y-9+push.y+hop,1,hero_tint)
	var tip: Vector2i = hero+s.face*11
	disc(tip.x,tip.y+hop,3,NIGHT)
	disc(tip.x,tip.y+hop,2,GOLD)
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
