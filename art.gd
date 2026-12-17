extends Node2D

const Monsters = preload("res://monsters.gd")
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
## モンスターの形。文字の色はモンスターごとのパレットで決まる。
const SHAPES = {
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

func monster(kind: String, x, y):
	var m: Dictionary = Monsters.MONSTERS.get(kind, Monsters.MONSTERS["ずんだもち"])
	var shape = GREEN if m.shape == "zunda" else SHAPES[m.shape]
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

func tile(x,y,p,walk):
	var n := absi((p.x*73+p.y*137+p.x*p.y*19)%101)
	if walk.has(p):
		box(x,y,24,24,"a66750")
		box(x+1,y+1,23,22,["d79b69","dca16c","d99d68","d39561"][n%4])
		box(x+2,y+1,20,1,"edb77d")
		box(x+1,y+2,1,19,"eab279")
		box(x+2,y+22,19,1,"c4865d")
		box(x+3+n%12,y+4+n%15,3,1,"c38760")
		if n%4 == 0: box(x+7+n%8,y+4+n%9,2,2,"efb676")
		if not walk.has(p+Vector2i.UP):
			box(x,y,24,3,"9d5c4c")
			box(x,y+3,24,2,"ba7857")
		if not walk.has(p+Vector2i.LEFT): box(x,y,3,24,"b17255")
		return
	box(x,y,24,24,"322538")
	var edge: bool = walk.has(p+Vector2i.DOWN)
	var side: bool = walk.has(p+Vector2i.RIGHT) or walk.has(p+Vector2i.LEFT) or walk.has(p+Vector2i.UP)
	if not edge and not side:
		if n%3==0: box(x+5,y+5,3,2,"402b41")
		return
	var h := 10 if edge else 21
	box(x,y,24,h,"4d3549")
	box(x+1,y+1,21,h-2,"674357")
	box(x+2,y+1,19,2,"815066")
	box(x+4,y+4,6+n%8,2,"755062")
	if edge:
		box(x,y+10,23,12,"593546")
		box(x+1,y+10,21,4,"88505a")
		box(x+2,y+16,9,4,"724054")
		box(x+13,y+16,9,4,"754055")
		if n%8==0: lantern(x+11,y+6)
	if n%3!=0:
		box(x,y,14,4,"546044")
		box(x+2,y,9,2,"a9ac57")
		box(x+3,y+3,3,3+n%6,"627648")
		if n%6==1: bloom(x+8,y+2)

func world():
	var s: Dictionary = app.game.s
	var view: Vector2 = app.view_pos()
	var offset: Vector2i = Vector2i((Vector2(228,123) - view*24).round())
	var center := Vector2i(view.round())
	for y in range(center.y-7,center.y+8):
		for x in range(center.x-11,center.x+12):
			var p := Vector2i(x,y)
			var a := offset + p*24
			tile(a.x,a.y,p,s.walk)
	var step: Vector2i = offset+s.stairs*24
	box(step.x+1,step.y+1,22,22,"ffeead")
	box(step.x+2,step.y+2,20,20,NIGHT)
	for j in 4:
		box(step.x+4+j,step.y+4+j*4,16-j*2,2,["ffe9ac","edb775","b07a60","775062"][j])
	for p in s.items:
		var a: Vector2i = offset + p*24
		var kind: String = s.items[p].kind
		box(a.x+5,a.y+18,14,3,"915049")
		var bob := roundi(sin(tick*3))
		match kind:
			"剣": stamp(SWORD,a.x+5,a.y+4+bob)
			"盾": stamp(SHIELD,a.x+5,a.y+4+bob)
			_: stamp(COIN,a.x+7,a.y+7+bob)
		box(a.x+3,a.y+4,1,4,"fff2ae")
		box(a.x+2,a.y+5,3,1,"fff2ae")
	for e in s.enemies:
		var a: Vector2i = offset + Vector2i((app.enemy_view(e)*24).round())
		var m: Dictionary = Monsters.MONSTERS.get(e.kind, {})
		var floating: bool = m.get("float", false)
		box(a.x+4,a.y+17+(3 if floating else 0),16,4,"955047" if s.walk.has(e.pos) else "211627")
		monster(e.kind, a.x, a.y+1+roundi(sin(tick*4+e.id)) - (3 if floating else 0))
		if e.hp < e.max_hp:
			box(a.x+3,a.y-3,18,3,NIGHT)
			box(a.x+4,a.y-2,roundi(16.0*e.hp/e.max_hp),1,"ff7561")
	var hero := Vector2i(240,135)
	box(231,140,18,5,"975447")
	var push: Vector2i = s.face*roundi(app.swing*4)
	var hop := -roundi(absf(sin(app.walk_t*PI))*3) if app.walking() else roundi(sin(tick*3))
	stamp(WHITE,231+push.x,126+push.y+hop)
	var tip: Vector2i = hero+s.face*11
	disc(tip.x,tip.y+hop,3,NIGHT)
	disc(tip.x,tip.y+hop,2,GOLD)
	if app.swing>0:
		var center2: Vector2i = hero+s.face*20
		for i in 8:
			var pt: Vector2 = Vector2(center2)+Vector2.from_angle(i*PI/4)*9*(1-app.swing)
			box(pt.x,pt.y,3,3,"fff4ae")
	if app.fx_t > 0:
		for f in app.fx:
			var a2: Vector2 = Vector2(offset + f.from*24 + Vector2i(12,12))
			var b2: Vector2 = Vector2(offset + f.to*24 + Vector2i(12,12))
			var head: float = clampf((1 - app.fx_t/.35) * 1.4, 0, 1)
			for k in 6:
				var q: Vector2 = a2.lerp(b2, clampf(head - k*.06, 0, 1))
				disc(q.x, q.y, 3-k/2, ["fff0c0","f2d48a","e0b468"][k%3])

func _draw():
	if app.mode == "title": landscape()
	else: world()
