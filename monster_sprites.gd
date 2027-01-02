extends "res://pixel_brush.gd"
## 1系統4段階。未出現の個体も同じ原寸で図鑑に載せる。
func make(family: String, level: int) -> Image:
	var i := level-1
	match family:
		"zunda","kinako","anko": mochi(family,i)
		"sprout": grass(i)
		"rabbit": rabbit(i)
		"pine": pineapple(i)
		"dragon": tree(i)
		"drop": droplet(i)
		"soldier": soldier(i)
		"yama": mountain(i)
		"fish": fish(i)
		"shell": shell(i)
		"thief": lucky_cat(i)
		"cat": cat(i)
		"bomb": firecracker(i)
		"funst": flame(i)
		"sleep_cat": wool(i)
		"snake": snakes(i)
		"drink": drink(i)
		"stone": stone(i)
		"mogu": mole(i)
		"stick": stick(i)
		"aurora": aurora(i)
		"daruma": daruma(i)
		"waraji": woodlouse(i)
		"electric": electric(i)
		_: push_error("姿が未定義の種族: "+family)
	return finish()

func mochi(family: String, i: int):
	var r: int = [8,10,12,14][i]
	var y := 29-r
	var top: Array = {"zunda":GREEN,"kinako":MOSS,"anko":PURPLE}[family]
	ball(16,y,r,r-1,top,WHITE)
	# 上面の餡の粒と、薄い粉の反射。
	glint(16-r/2,y-r/2)
	for k in i+1:
		px(16+k*2,y-r+2+k,top[4])
		px(17+k*2,y-r+3+k,top[2])
	eyes(16,y+1,3+i,2+i/2)

func blade(x: int, y: int, dx: int, dy: int, p: Array):
	var bend := x + roundi(dx*.36)
	poly([x-3,y, bend-2,y+dy/2, x+dx,y+dy, bend+2,y+dy/2, x+3,y],p[1])
	poly([x-2,y, bend-1,y+dy/2, x+dx,y+dy, x+1,y],p[3])
	line(bend-1,y+dy/2,x+dx,y+dy,p[4])
	line(x,y,bend,y+dy/2,p[2])

func grass(i: int):
	var p: Array = [GREEN,JADE,MOSS,RED][i]
	for side in [-1,1]:
		var x: int = 16+side*7
		blade(x,23,side*7,-12+i,p)
		blade(x,18,side*5,-14,p)
		ball(16+7*side,27,4,2,p)
	blade(15,17,2,-15,p)
	if i==3:
		for x in [6,18,26]: oval(x,6 if x!=18 else 3,2,1,ORANGE[3])
	ball(16,19,10,8,p)
	for side in [-1,1]:
		blade(16+8*side,26,6*side,-6,p)
		stroke([16+side*6,18,16+side*4,16,16+side*2,18],BLACK)
	blush(16,20)
	poly([12,20,20,20,18,24,14,24],INK)
	rect(14,22,5,2,PINK[1])
	if i==3:
		for x in [13,18]: poly([x,20,x+1,20,x,22],SHINE)

func rabbit(i: int):
	var p: Array = [LEMON,GREEN,GREY,RED][i]
	var pad: Array = PINK if i<2 else LEMON
	for side in [-1,1]:
		var x: int = 16+6*side
		oval(x,10,4,8,p[1])
		ball(x,9,4,7,p)
		oval(x,9,2,5,pad[1])
		oval(x,10,1,4,pad[3])
	ball(16,18,10,9,p)
	ball(16,23,6,4,WHITE)
	eyes(16,18)
	blush(16,20)
	oval(16,22,3,3,BLACK)
	rect(14,23,5,2,ROSE[3])
	rect(15,20,3,1,SHINE)
	for side in [-1,1]:
		var x: int = 16+10*side
		oval(x,23,4,5,INK)
		ball(x,23,3,4,p)
		oval(x,24,2,1,pad[2])
		for d in [-2,0,2]: px(x+d,21+absi(d)/2,pad[3])
		ball(16+side*5,28,3,1,p)

func pineapple(i: int):
	var p: Array = [LEMON,BLUE,TEAL,RED][i]
	var stem: Array = [GREEN,GREEN,MOSS,SOOT][i]
	for dx in [-11,10,-7,7,0]: blade(16,13,dx,-11+absi(dx)/2,stem)
	for side in [-1,1]:
		for y in [12,17,22]:
			var x: int = 16+8*side
			poly([x,y,x+side*5,y-2,x+side*2,y+4,x,y+5],p[1])
			line(x,y,x+side*5,y-2,p[3])
	ball(16,19,10,10,p)
	for row in 4:
		for j in 3:
			var x := 10+5*j+2*(row%2)
			var y := 13+row*4
			stroke([x-2,y-1,x,y+1,x+2,y-1],p[1])
			px(x-1,y-1,p[4])
	eyes(16,19,4)
	stroke([10,15,13,16],INK)
	stroke([19,16,22,15],INK)
	smile(16,22)

func tree(i: int):
	var p: Array = [GREEN,BLUE,LEMON,RED][i]
	for side in [-1,1]:
		var x: int = 16+6*side
		poly([x-side*2,21,x+side*5,17,x+side*7,13,x+side*7,19,x,24],WOOD[1])
		line(x,21,x+6*side,17,WOOD[3])
		poly([x,23,x+side*6,28,x-side*1,28,x-side*4,29,x-side*5,24],WOOD[1])
		line(x-side*3,25,x+side*4,28,WOOD[3])
	rect(10,13,13,15,WOOD[1])
	rect(11,14,9,13,WOOD[2])
	rect(11,15,2,10,WOOD[3])
	for x in [10,14,19,21]: line(x,25,x-1,28,WOOD[0])
	eyes(16,20,3)
	smile(16,23)
	for tip in [[8,11,6],[24,11,6],[16,8,7],[12,12,5],[20,13,4]]:
		oval(tip[0],tip[1]+1,tip[2],tip[2]-1,p[0])
		ball(tip[0],tip[1],tip[2],tip[2]-1,p)
	for leaf in [[5,11],[12,7],[21,12],[24,8],[16,4],[9,14],[17,12]]:
		stroke([leaf[0]-1,leaf[1],leaf[0],leaf[1]+1,leaf[0]+2,leaf[1]-1],p[4])
	for x in [7,25]: ball(x,15,1,2,ORANGE if i!=3 else GOLD)

func droplet(i: int):
	var p: Array = [SKY,LILAC,EARTH,SOOT][i]
	var ring: Array = LIME if i==1 else LILAC
	poly([6,16,12,9,17,2,18,5,25,15],p[2])
	poly([9,14,16,4,17,2,15,13],p[3])
	ball(16,19,11,10,p)
	glint(10,14)
	rect(17,5,1,3,p[4])
	eyes(16,18,4,2,BLACK if i<3 else SHINE)
	blush(16,21)
	oval(16,23,5,2,ring[0])
	oval(16,22,4,2,ring[3])
	ball(16,23,2,2,ring)
	oval(16,26,2,2,ring[1])
	oval(16,26,1,1,ring[4])
	px(16,26,INK)

func soldier(i: int):
	var p: Array = [GREEN,BLUE,RED,SOOT][i]
	for x in [11,19]:
		oval(x,28,4,2,p[0])
		oval(x-1,27,3,1,p[3])
	rect(9,17,13,9,NAVY[1])
	for y in [19,22,25]:
		rect(10,y,12,2,STEEL[2])
		rect(12,y,5,1,STEEL[4])
	rect(15,17,2,9,RED[1])
	oval(15,12,10,9,INK)
	ball(15,12,9,8,p)
	for x in [11,19]:
		oval(x,11,3,3,p[0])
		oval(x,11,2,2,SHINE)
		rect(x-(0 if x<15 else 1),10,2,3,BLACK if i<3 else RED[2])
		px(x-1,10,SHINE)
	poly([8,14,11,15,19,15,22,14,19,19,11,19],INK)
	for x in [10,13,16,19]:
		rect(x,16,2,2 if x in [10,19] else 3,WHITE[4])
	if i<3:
		rect(3,8,2,21,WOOD[1])
		rect(3,10,1,18,GOLD[3])
		for x in [1,4,7]:
			var top := 2 if x==4 else 4
			rect(x,top,1,10-top,STEEL[4])
			px(x+1,top+1,STEEL[2])
		stroke([1,9,2,10,6,10,7,9],STEEL[3])
		rect(3,11,3,2,GOLD[2])
	else:
		poly([1,6,4,1,6,5,5,16,2,16],WHITE[2])
		poly([1,6,4,1,3,14,1,15],SKY[4])
		line(4,4,4,15,TEAL[2])
		rect(3,17,2,11,RED[3])
		rect(1,16,6,2,LEMON[3])
		ball(4,16,1,1,GREEN)
		ball(4,28,1,1,GOLD)
	ball(5,21,2,2,p)
	# 金の盾と、三色の餡をはめた宝盾。
	oval(24,21,6,8,INK)
	ball(24,21,5,7,GOLD)
	oval(24,21,4,5,WOOD[1])
	ball(24,21,3,4,GOLD if i<3 else WHITE)
	if i==3:
		ball(24,19,2,2,GREEN)
		ball(22,23,2,2,LEMON)
		ball(26,23,2,2,PURPLE)
	else: gleam(24,21)

func mountain(i: int):
	var p: Array = [GREEN,LEMON,RED,EARTH][i]
	var volcano := i==3
	var peak := 8 if volcano else 11
	for side in [-1,1]:
		for j in 2:
			var x: int = 16+side*(9 if j==0 else 0)
			var y: int = (15 if j==0 else 10)
			if j and (side==1 or i==0): continue
			if volcano:
				oval(x,y-6,3,2,SOOT[2])
				ball(x+1,y-8,2,2,GREY)
				continue
			if i==2:
				poly([x-4,y+4,x+3*side,y-8,x+3,y+3],p[1])
				poly([x-4,y+3,x+3*side,y-8,x-1,y],p[3])
			else:
				rect(x-1,y-3,3,8,WOOD[1])
				rect(x-1,y-3,1,7,WOOD[3])
				ball(x,y-5,4,4,p)
				px(x-2,y-6,SHINE)
	poly([2,26,7,17,11,peak,21,peak,25,17,30,26,25,29,7,29],p[1])
	poly([2,26,11,peak,20,peak,26,27,12,28],p[2])
	poly([2,25,11,peak,15,peak+1,8,23],p[3])
	poly([22,14,30,26,27,28,25,23],p[0])
	for x in [5,9,16,23,27]:
		rect(x,26+(x%2),3,1,p[0])
		px(x,25+(x%2),p[3])
	if volcano:
		poly([10,9,16,4,22,7,24,16,20,12,19,16,16,10,8,15],RED[2])
		oval(16,7,6,2,ORANGE[2])
		oval(16,7,4,1,LEMON[4])
		stroke([16,7,13,9,11,13,8,15,6,20],ORANGE[3])
		stroke([19,8,21,10,22,14],LEMON[3])
		px(11,3,RED[3])
		px(21,2,GOLD[3])
	else: oval(16,12,6,2,p[3])
	eyes(16,20)
	smile(16,23)

func fish(i: int):
	var p: Array = [SKY,SKY,BLUE,BLUE][i]
	if i==0:
		poly([17,22,24,18,23,22,24,25],p[2])
		poly([12,20,16,16,17,20],p[1])
		ball(13,22,6,4,p,WHITE)
		line(10,20,14,20,SHINE)
		return
	var y := 18 if i==3 else 20
	var r := 11 if i==3 else 8
	poly([20,y,29,y-8,28,y,30,y+6],p[1])
	poly([21,y,29,y-8,27,y-2],p[3])
	poly([10,y-4,17,y-9,21,y-r-4,19,y-4],p[1])
	line(13,y-7,21,y-r-4,p[3])
	ball(13,y,r,r-2,p,WHITE)
	oval(9,y-2,3,3,WHITE[4])
	oval(8,y-2,1,2,INK)
	px(8,y-3,SHINE)
	poly([16,y+1,23,y+1,21,y+5,17,y+4],p[1])
	line(16,y+1,22,y+2,p[3])
	if i==3:
		poly([4,20,10,20,15,18,12,24,8,25,6,24],WINE[1])
		for x in [5,8,11]:
			poly([x,20,x+2,20,x+1,22],SHINE)
			px(x+2,23,SHINE)
		stroke([5,13,9,14,12,12],INK)
		for x in [15,17,19]: line(x,16,x+1,14,p[1])
	else: stroke([6,y+1,8,y+2,11,y+1],INK)

func shell(i: int):
	var p: Array = [SKY,NAVY,WHITE,LEMON][i]
	for x in [6,11,16,21,26]:
		ball(x,15+absi(16-x)/3,4,7,p)
	ball(16,19,12,10,p)
	oval(16,14,10,6,p[1])
	oval(16,15,9,5,BLACK)
	for x in [12,20]:
		oval(x,14,3,3,WHITE[4])
		rect(x-1,13,2,4,BLACK if i<3 else RED[2])
		px(x-1,13,SHINE)
	oval(16,22,11,4,p[3])
	poly([5,22,10,27,16,29,23,27,27,22,20,24,11,24],p[2])
	for side in [-1,0,1]:
		var x: int = 16+side*6
		line(x,20,16+side*3,27,ORANGE[2] if i==2 else p[1])
		line(x+1,20,17+side*3,27,ORANGE[3] if i==2 else p[4])
	stroke([6,19,10,18,22,18,26,19],p[4])

func cat_head(p: Array, y: int, lucky := false, zunda := false):
	for side in [-1,1]:
		var x: int = 16+8*side
		poly([x-3*side,y-5,x+2*side,y-11,x+2*side,y-1],p[2])
		poly([x-side,y-4,x+side,y-8,x+side,y-3],PINK[2])
	ball(16,y,10,7,p,WHITE if lucky or zunda else [])
	if lucky:
		oval(15,y-5,3,2,ORANGE[2])
		oval(20,y-5,2,1,SOOT[2])
		for x in [12,20]: stroke([x-2,y,x-1,y-1,x+1,y-1,x+2,y],INK)
	elif zunda:
		glint(12,y-4)
		eyes(16,y+1)
		return
	else:
		for x in [14,17,20]: line(x-1,y-6,x,y-4,p[1])
		eyes(16,y)
	blush(16,y+2,8)
	rect(15,y+2,3,1,ROSE[1])
	stroke([13,y+3,14,y+4,16,y+3,18,y+4,19,y+3],INK)
	for side in [-1,1]:
		for j in [1,3]: line(16+side*8,y+j,16+side*11,y+2*j-2,INK)

func lucky_cat(i: int):
	var p: Array = [WHITE,BLUE,RED,GOLD][i]
	ball(16,22,9,7,p)
	for x in [10,22]: ball(x,28,4,2,p)
	cat_head(p,12,true)
	rect(9,18,14,2,RED[1])
	rect(10,18,10,1,RED[3])
	ball(15,20,2,2,GOLD)
	# 手招きの前足、小判の縦の刻印。
	oval(6,17,4,9,INK)
	ball(6,17,3,8,p)
	ball(6,10,4,4,p)
	oval(6,11,2,1,PINK[2])
	for x in [4,6,8]: px(x,9,PINK[1])
	stroke([3,13,5,14,8,14],p[0])
	oval(20,24,6,6,INK)
	ball(20,24,5,6,GOLD)
	stroke([18,21,20,23,22,21],WOOD[0])
	rect(18,23,5,1,WOOD[0])
	rect(18,25,5,1,WOOD[0])
	rect(20,23,1,5,WOOD[0])
	ball(25,22,2,3,p)
	if i==3:
		gleam(27,6)
		gleam(11,24)

func cat(i: int):
	var p: Array = [BLUE,GREEN,PURPLE,GREEN][i]
	oval(24,22,5,6,p[0])
	oval(26,20,3,6,p[3])
	oval(27,16,2,3,WHITE[3])
	ball(16,23,8,6,p)
	oval(16,25,5,4,WHITE[2])
	for x in [11,20]: ball(x,28,3,2,p)
	rect(10,20,12,2,RED[1])
	ball(16,22,2,2,GOLD)
	cat_head(p,14,false,i==3)

func firecracker(i: int):
	# 花火のような丸い漆玉と縄、木箱、束、床に伏せた鋼の円盤。
	match i:
		0:
			ball(16,19,11,10,NAVY)
			stroke([6,16,9,18,23,18,26,16],GOLD[2])
			stroke([6,18,9,20,23,20,26,18],RED[2])
			rect(13,7,7,4,GOLD[1])
			rect(14,7,4,3,GOLD[3])
			glint(10,12)
			gleam(24,15,SKY[4])
		1:
			poly([4,11,10,7,27,7,27,25,22,29,4,29],WOOD[0])
			poly([5,11,10,8,26,8,21,11],WOOD[3])
			rect(5,12,17,17,RED[2])
			rect(5,12,17,2,RED[3])
			for x in [5,20]:
				rect(x,12,2,17,WOOD[3])
				rect(x,12,1,16,WOOD[4])
				for y in [13,27]: px(x,y,WOOD[0])
			for y in [15,20,25]: line(22,y,26,y-4,WOOD[2])
			rect(5,27,17,2,WOOD[3])
			rect(7,13,13,5,WINE[1])
			for x in [8,16]:
				rect(x,13,3,1,SHINE)
				rect(x+1,13,1,4,SHINE)
			stroke([12,16,12,13,14,16,14,13],SHINE)
		2:
			for x in [8,24,16]:
				var y := 7 if x==16 else 10
				rect(x-4,y,9,29-y,WINE[1])
				rect(x-3,y,7,28-y,RED[2])
				rect(x-2,y,2,28-y,RED[3])
				oval(x,y,4,2,WINE[1])
				oval(x,y,3,1,RED[4])
				px(x,y,SOOT[1])
			for y in [13,23]:
				rect(4,y,25,3,SOOT[2])
				rect(5,y,21,1,GREY[2])
		3:
			oval(16,24,14,6,SOOT[1])
			oval(16,21,14,6,STEEL[1])
			oval(16,20,13,5,STEEL[3])
			oval(16,18,11,5,NAVY[1])
			oval(16,16,9,4,RED[1])
			oval(16,14,8,3,RED[3])
			oval(14,13,4,1,RED[4])
			for x in [5,9,22,26]:
				rect(x,23,2,3,GOLD[2])
				px(x,23,LEMON[4])
	if i<3:
		stroke([16,8,16,5,18,3,21,3,22,4,24,4],WOOD[0])
		stroke([17,8,17,5,19,4,21,4,22,5,24,5],GOLD[3])
		oval(25,4,3,2,RED[2])
		stroke([22,1,28,7],ORANGE[2])
		stroke([22,7,28,1],ORANGE[2])
		gleam(25,4,LEMON[3])
		px(25,4,SHINE)
	var x := 13 if i==1 else 16
	var y: int = [20,22,19,17][i]
	oval(x,y,7,5,INK)
	ball(x,y,6,4,WHITE)
	eyes(x,y,2,1)
	blush(x,y+1,4)

func flame(i: int):
	var p: Array = [RED,LEMON,PURPLE,GREY][i]
	var core: Array = [LEMON,GREEN,GREY,WINE][i]
	poly([4,24,3,18,6,10,8,15,11,12,12,6,18,1,17,6,22,12,23,16,27,8,28,20,26,25,20,29,11,29],p[1])
	poly([5,23,4,19,6,13,8,18,13,11,13,6,18,1,15,8,21,13,22,19,26,13,26,21,21,26,9,27],p[2])
	poly([6,22,8,19,10,21,16,10,19,16,19,21,23,17,22,25,17,27,10,26],p[3])
	poly([9,24,11,16,13,19,16,12,20,20,23,18,23,24,18,28,13,28],core[2])
	oval(16,24,6,4,core[2])
	oval(16,26,4,2,core[3])
	eyes(16,21,3,2,BLACK if i<3 else LEMON[4])
	for x in [7,23]:
		px(x,5,p[2])
		rect(x-1,6,2,2,p[3])

func wool(i: int):
	var p: Array = [SKY,PURPLE,RED,SOOT][i]
	for x in [10,22]:
		rect(x-2,23,4,7,SOOT[2])
		rect(x-1,27,3,1,WOOD[3])
	for tuft in [[9,21],[22,22],[6,16],[25,16],[9,12],[22,11],[16,22]]:
		ball(tuft[0],tuft[1],5,5,p)
	for x in [8,24]:
		poly([x-3,12,x-1,3,x+1,3,x+4,13],p[2])
		poly([x-1,9,x,5,x+2,10],PINK[2])
	oval(16,17,8,8,p[0])
	ball(16,17,7,7,EARTH)
	oval(16,20,5,4,WHITE[3])
	stroke([10,16,12,17,14,16],INK)
	stroke([18,16,20,17,22,16],INK)
	rect(15,19,3,2,PINK[1])
	stroke([14,22,16,21,18,22],INK)
	for tuft in [[11,11],[21,10],[15,8],[18,11]]:
		ball(tuft[0],tuft[1],4,4,p)
	for x in [5,24,13]: px(x,12 if x==13 else 18,p[4])

func snakes(i: int):
	var p: Array = [GREEN,BLUE,RED,SOOT][i]
	for side in [-1,1]:
		var x: int = 16+side*7
		ball(x,27,4,2,p)
		for toe in [-2,0,2]: px(x+toe,29,SHINE)
		poly([x-3,10,x+3,10,x+2,17,16,21,15,25,x-3,20],p[1])
		rect(x-2,12,4,8,p[3])
		for y in [15,18,21]: rect(x-1,y,3,1,p[1])
		oval(x,10,6,6,p[0])
		ball(x,9,6,5,p)
		oval(x+side,12,4,2,LEMON[4])
		for dx in [-2,2]:
			oval(x+dx,9,1,2,SHINE)
			rect(x+dx,8,1,3,INK)
		stroke([x,13,x+side,16,x+side*3,17],ROSE[1])
		px(x,17,ROSE[1])
		if i==3: poly([x-2,6,x,2,x+2,6],RED[2])
	ball(16,23,8,4,p)
	oval(16,23,4,2,p[0])
	ball(16,25,7,2,p)
	stroke([11,26,14,25,17,26,20,25],p[4])

func drink(i: int):
	var p: Array = [BLUE,EARTH,LIME,LEMON][i]
	rect(12,6,9,9,STEEL[2])
	rect(13,6,6,9,SKY[4])
	oval(16,6,6,3,STEEL[1])
	rect(11,4,11,4,p[1])
	oval(16,4,5,2,p[3])
	for x in [12,14,16,18,20]: rect(x,6,1,2,p[3])
	poly([11,11,21,11,25,15,25,26,22,29,10,29,7,26,7,15],STEEL[2])
	poly([12,11,19,11,24,16,23,25,21,28,10,28,8,25,8,15],SKY[4])
	rect(9,16,15,10,p[1])
	rect(9,16,13,10,p[2])
	oval(16,16,7,2,p[3])
	oval(16,26,7,1,p[1])
	for x in [12,15,21]: px(x,15+x%2,p[4])
	rect(9,16,1,7,SHINE)
	rect(10,14,2,1,SHINE)
	rect(11,25,3,1,p[3])
	eyes(16,20)
	if i==3:
		gleam(25,8)
		gleam(5,20)
		rect(15,9,3,5,RED[2])
		rect(14,10,5,3,RED[2])

func stone(i: int):
	if i<=1:
		var p: Array = GREY if i==0 else EARTH
		var y := 13 if i==0 else 7
		poly([3,24,6,y+4,13,y,22,y+1,27,y+6,29,25,22,29,8,28],p[1])
		poly([4,24,7,y+4,16,y+2,22,y+4,20,22,12,26],p[2])
		poly([6,y+4,13,y,22,y+1,19,y+5,11,y+7],p[3])
		poly([5,24,7,y+5,10,y+8,9,23],p[3])
		poly([19,23,23,y+4,27,y+6,26,22,21,27],p[0])
		stroke([7,y+4,13,y+1,16,y+1],p[4])
		stroke([15,y+6,14,y+9,16,y+11,15,y+13],p[1])
		for pt in [[8,22],[12,24],[22,27],[24,17]]: rect(pt[0],pt[1],2,1,p[1])
	elif i==2:
		poly([3,10,10,4,28,4,28,23,22,29,3,29],STEEL[2])
		poly([3,10,10,4,28,4,22,10],WHITE[4])
		rect(3,10,20,20,STEEL[1])
		rect(4,11,18,17,WHITE[2])
		poly([4,11,21,11,21,15,9,27,4,27],WHITE[3])
		poly([4,14,7,11,12,11,4,19],SHINE)
		for x in [6,19]:
			for y in [13,25]:
				rect(x,y,2,2,STEEL[2])
				px(x,y,WHITE[4])
		gleam(24,7)
	else:
		poly([2,13,9,5,23,5,30,13,16,29],SKY[1])
		poly([2,13,9,5,11,13],SKY[3])
		poly([9,5,16,5,11,13],SHINE)
		poly([11,13,16,5,21,13],SKY[2])
		poly([16,5,23,5,21,13],SKY[4])
		poly([23,5,30,13,21,13],SKY[3])
		poly([2,13,11,13,16,29],SKY[2])
		poly([11,13,21,13,16,29],SKY[3])
		poly([11,13,15,13,16,26],SKY[4])
		rect(3,12,26,1,SHINE)
		line(22,13,16,28,SKY[4])
		gleam(8,10)
		gleam(25,4)
		gleam(5,23)

func mole(i: int):
	var p: Array = [EARTH,GREY,RED,SOOT][i]
	var metal: Array = [GOLD,STEEL,SKY,LEMON][i]
	ball(16,19,10,10,p)
	oval(16,19,7,6,p[3])
	for x in [12,20]:
		oval(x,16,3,3,SOOT[1])
		oval(x,16,2,2,SKY[1])
		line(x-1,17,x+1,15,SKY[3])
		px(x-1,15,SHINE)
	rect(15,16,3,1,SOOT[1])
	ball(16,20,3,2,PINK)
	rect(15,23,3,2,WHITE[3])
	px(16,24,WOOD[1])
	# ヘッドランプと掘削用の爪。
	oval(16,11,10,6,metal[1])
	ball(16,10,9,6,metal)
	rect(5,10,23,3,metal[1])
	rect(6,10,21,1,metal[3])
	oval(16,9,4,4,SOOT[1])
	ball(16,9,3,3,LEMON)
	gleam(16,8)
	for x in [6,26]:
		ball(x,23,4,4,p)
		for k in [-2,0,2]:
			var y: int = 22+absi(k)/2
			poly([x+k-1,y,x+k,y-1,x+k+1,y,x+k,y+4],metal[4])
	for x in [7,11,17,21,25]:
		ball(x,28+(x%3)/2,3,1,EARTH)

func stick(i: int):
	var p: Array = [WOOD,JADE,STEEL,WINE][i]
	var ribbon: Array = [RED,LEMON,BLUE,LILAC][i]
	var width := 2+i
	# 竿の精。ごく細い身体を鉢巻と足袋で読みやすく。
	for side in [-1,1]:
		stroke([16,23,16+side*5,25,16+side*6,28],INK)
		ball(16+side*7,28,3,1,p)
		stroke([16,18,16+side*6,20,16+side*9,15],WOOD[2])
		ball(16+side*9,15,2,2,p)
	poly([18,8,23,5,29,6,26,8,28,10,21,9,18,11],ribbon[2])
	line(21,7,26,6,ribbon[4])
	rect(16-width,4,2*width+1,21,p[1])
	rect(17-width,4,2*width-2,20,p[3])
	rect(17-width,5,1,18,p[4])
	oval(16,4,width,2,p[4])
	oval(16,4,width-1,1,p[1])
	rect(15-width,8,3+2*width,4,ribbon[1])
	rect(15-width,8,3+2*width,2,ribbon[3])
	oval(16,14,width+1,3,SOOT[1])
	eyes(16,14,2,1,LEMON[4])
	rect(16-width,20,2*width+1,2,ribbon[2])
	line(15,20,17,21,GOLD[4])
	if i==3:
		gleam(5,11,LILAC[4])
		gleam(22,22)

func aurora(i: int):
	var p: Array = [SKY,BLUE,PURPLE,NAVY][i]
	var band := [RED,ORANGE,LEMON,GREEN,SKY,BLUE,PURPLE]
	ball(16,17,11,11,p,WHITE if i<2 else p)
	if i==0:
		for x in range(-10,11):
			var y := 7+roundi(x*x*.06)
			for n in 7: px(16+x,y+n,band[n][3 if x<1 else 2])
	elif i==1:
		poly([16,4,22,4,17,10,21,10,12,18,15,12,11,12],LEMON[3])
		stroke([19,4,14,11,17,11,13,16],SHINE)
	else:
		for k in 18:
			px(9+(k*7)%15,11+(k*k)%13,SKY[4])
		gleam(11,12)
		gleam(21,9,PINK[3])
	eyes(16,18,4,2,BLACK if i<2 else SHINE)
	blush(16,21)
	var ring: Array = [PINK,LEMON,SKY,ORANGE][i]
	stroke([5,17,2,21,2,24,7,25,16,24,25,20,30,15,29,12,26,12],ring[2])
	stroke([2,23,9,24,16,23,25,19,29,15],ring[4])
	gleam(6,9,SHINE)
	gleam(23,24,ring[4])
	if i==3:
		ball(7,23,3,3,LILAC)
		ball(25,6,3,3,SKY)
		gleam(19,14)

func daruma(i: int):
	var p: Array = [GOLD,RED,LILAC,TEAL][i]
	oval(16,28,9,2,p[0])
	ball(16,17,12,12,p)
	oval(16,14,10,7,p[0])
	ball(16,14,9,6,WHITE)
	for side in [-1,1]:
		var x: int = 16+4*side
		oval(x,14,3,3,SHINE)
		oval(x,14,2,2,SOOT[1])
		px(x-1,13,SHINE)
		stroke([x-2*side,12,x+3*side,10,x+4*side,8],INK)
		stroke([x-2*side,13,x+3*side,11],INK)
		stroke([x-3*side,17,x,18,x+3*side,16],WOOD[0])
		stroke([x+side*3,21,x+side*2,25],GOLD[3])
	poly([13,19,16,17,19,19,17,21,15,21],SOOT[1])
	poly([16,21,19,21,16,24,19,24,14,29,15,26,13,26],LEMON[4])
	for x in [4,28]:
		poly([x,5,x+2,4,x,8,x+2,8,x-2,12,x-1,9,x-2,9],p[3])
		px(x-2,4,GOLD[4])

func woodlouse(i: int):
	var p: Array = [WOOD,STEEL,SKY,GREY][i]
	for x in [8,15,21,26]:
		ball(x,27,2,2,SOOT)
		px(x-1,28,p[3])
	oval(16,20,13,8,SOOT[1])
	for j in 4:
		var x := 25-j*5
		var y := 10+absi(2-j)*2
		oval(x,19,5,20-y,INK)
		ball(x,18,4,19-y,p)
		line(x-2,y+3,x,21,p[2])
		rect(x,22,3,2,p[1])
		rect(x,22,2,1,p[4])
		if i==0: stroke([x+1,y+1,x+2,y+3,x+1,y+5],p[1])
		if i==2: gleam(x-1,y+2)
		if i==3: stroke([x+1,y+2,x-1,y+5,x+1,y+6,x,y+10],p[0])
	stroke([8,20,4,13,2,13],p[0])
	stroke([12,19,10,11,7,9],p[0])
	for pt in [[2,13],[7,9]]: oval(pt[0],pt[1],1,1,GOLD[3])
	ball(9,22,6,5,p)
	oval(9,23,6,3,SOOT[0])
	eyes(9,23,3,1,LEMON[3] if i<3 else RED[3])
	rect(7,26,4,1,p[3])

func electric(i: int):
	var p: Array = [LEMON,SKY,PURPLE,RED][i]
	var radius := 5+i
	for side in [-1,1]:
		var x: int = 16+side*(9+i)
		poly([x,7,x+2*side,12,x,13,x+2*side,19,x-3*side,15,x-side,14],p[3])
		stroke([x-2*side,22,x+side,20,x,25,x+2*side,26],p[2])
		px(x,5,p[4])
	poly([14,15,16,10,12,10,18,2,21,2,17,7,21,7,17,15],p[2])
	stroke([19,2,15,8,18,8,16,13],p[4])
	ball(16,19,radius+1,radius,p)
	oval(16,19,radius,4,NAVY[0])
	eyes(16,19,3,2,p[4])
	for x in [9,21]:
		rect(x,23,3,1,PINK[2])
		gleam(x-1,8,p[4])
	if i>=2:
		gleam(6,19)
		gleam(25,25)
	if i==3: stroke([12,11,16,14,20,11],SHINE)
