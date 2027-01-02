extends RefCounted
## 32px原寸のドット絵用。左上からの光、右下の反射光、輪郭の色を全素材で揃える。
const SIZE := 32
const INK := "22192e"
const BLACK := "140f20"
const SHINE := "fffde7"
const WHITE := ["8880aa","b4b0d0","e2dfe8","fff6ea","fffdf6"]
const PEARL := ["706592","a59fc4","dddcef","fbf6ff","ffffff"]
const LEMON := ["a34432","dd7c2c","ffc03a","ffe56d","fff7b5"]
const GOLD := ["883c2a","c76a26","f3a52c","ffda62","fff4aa"]
const GREEN := ["184649","227144","46ac45","8fda4b","d3f982"]
const JADE := ["173d40","17634e","229662","51ce7a","a8f0a2"]
const LIME := ["375632","77953a","adca3e","dbed59","fbff9a"]
const MOSS := ["663b2d","9c602b","c39738","ecc455","ffe89b"]
const RED := ["731e40","b32842","e44439","ff774b","ffba77"]
const ROSE := ["792045","b42b59","ec5377","ff92a0","ffcebb"]
const PINK := ["98475e","d86880","ff95a3","ffbbbf","ffe6cc"]
const ORANGE := ["913145","c34b2b","ef7628","ffad3e","ffe675"]
const PURPLE := ["40224d","663775","964ba5","cc7aca","f9b4eb"]
const LILAC := ["372355","603aa1","855be2","b88aff","ead1ff"]
const SKY := ["214575","2f7eb1","40b7db","77e3f6","dbfffd"]
const BLUE := ["222d64","2a4ca3","347bea","61b2fa","bbe8ff"]
const NAVY := ["191732","21274a","344375","536799","8b9ed5"]
const TEAL := ["173648","1f6172","199797","50d3bd","aff9da"]
const SOOT := ["140f23","241c38","35304a","524967","82728e"]
const GREY := ["382e48","564f69","827b8a","b3aeba","e3dce0"]
const STEEL := ["2d2d50","475571","778cad","b5cede","e4faff"]
const WOOD := ["502136","7c3b29","b46034","dc9652","f6c87e"]
const EARTH := ["402033","6b382e","955337","c58358","edb584"]
const WINE := ["321224","581735","7b193e","a63048","e45658"]

var im := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGBA8)

func px(x: int, y: int, c: String):
	if x>=0 and y>=0 and x<SIZE and y<SIZE: im.set_pixel(x,y,Color(c))

func rect(x: int, y: int, w: int, h: int, c: String):
	var r := Rect2i(x,y,w,h).intersection(Rect2i(0,0,SIZE,SIZE))
	if r.has_area(): im.fill_rect(r,Color(c))

func line(x: int, y: int, tx: int, ty: int, c: String):
	var n := maxi(absi(tx-x),absi(ty-y))
	if n == 0:
		px(x,y,c)
		return
	for i in n+1:
		px(x+roundi(float((tx-x)*i)/n),y+roundi(float((ty-y)*i)/n),c)

func stroke(points: Array, c: String):
	for i in range(2,points.size(),2):
		line(points[i-2],points[i-1],points[i],points[i+1],c)

## 整数座標の輪郭と、各走査線で交差する辺の間を塗る。
func poly(points: Array, c: String):
	var lo := SIZE
	var hi := 0
	for i in range(1,points.size(),2):
		lo = mini(lo,points[i])
		hi = maxi(hi,points[i])
	for y in range(lo,hi):
		var cuts := []
		for i in range(0,points.size(),2):
			var y1: int = points[i-1]
			var y2: int = points[i+1]
			if (y1<=y)==(y2<=y): continue
			cuts.append(roundi(lerpf(points[i-2],points[i],float(y-y1)/(y2-y1))))
		cuts.sort()
		for j in range(0,cuts.size()-1,2):
			rect(cuts[j],y,cuts[j+1]-cuts[j]+1,1,c)
	stroke(points,c)
	line(points[-2],points[-1],points[0],points[1],c)

func oval(x: int, y: int, rx: int, ry: int, c: String):
	for j in range(-ry,ry+1):
		var r := floori((rx+.45)*sqrt(maxf(0,1-pow(j/(ry+.35),2))))
		rect(x-r,y+j,2*r+1,1,c)

func shade(u: float, v: float) -> int:
	var edge := u*u+v*v
	var light := -.43*u-.71*v-.53*edge
	if light < -1.18: return 0 if v<.92 else 1
	if light < -.72: return 1
	if light < -.12: return 2
	if light < .27: return 3
	return 4

## 指定しなければ単色、下側の色を渡すと餅の上下を色分けする。
func ball(x: int, y: int, rx: int, ry: int, ramp: Array, bottom := []):
	for j in range(-ry,ry+1):
		var v := j/(ry+.35)
		var radius := floori((rx+.45)*sqrt(maxf(0,1-v*v)))
		for i in range(-radius,radius+1):
			var u := i/(rx+.45)
			var part: Array = bottom if not bottom.is_empty() and j>=roundi(1.1-u*u*2) else ramp
			px(x+i,y+j,part[shade(u,v)])

func gleam(x: int, y: int, c := SHINE):
	rect(x-1,y,3,1,c)
	rect(x,y-1,1,3,c)

func glint(x: int, y: int):
	rect(x,y,2,2,SHINE)
	px(x+2,y-1,SHINE)
	px(x-2,y+2,SHINE)

func eyes(x: int, y: int, gap := 4, w := 2, c := BLACK):
	for dx in [-gap,gap]:
		rect(x+dx-w/2,y-w,w,w*2,c)

func smile(x: int, y: int):
	stroke([x-3,y,x-2,y+1,x+2,y+1,x+3,y],BLACK)

func blush(x: int, y: int, gap := 7):
	for dx in [-gap,gap]:
		rect(x+dx-1,y,3,1,PINK[1])

## 遠景でも背景に溶け込まない1px輪郭。透明部分や細い角は潰さない。
func finish() -> Image:
	var raw := im.duplicate() as Image
	for y in SIZE:
		for x in SIZE:
			if raw.get_pixel(x,y).a>0: continue
			if (x>0 and raw.get_pixel(x-1,y).a>0) or (x<SIZE-1 and raw.get_pixel(x+1,y).a>0) or (y>0 and raw.get_pixel(x,y-1).a>0) or (y<SIZE-1 and raw.get_pixel(x,y+1).a>0):
				px(x,y,INK)
	return im
