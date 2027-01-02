extends "res://pixel_brush.gd"
const H = preload("res://hazards.gd")
const ICONS := ["leaf","weapon","shield","food","shot","crystal","trap","bundle","coin"]
const CAVE_INK := "28273a"

func make(key: String) -> Image:
	match key:
		"hero","asleep","protected","npcs","allies": hero(key)
		"weapon": sword()
		"shield": shield()
		"food": sweet()
		"coin": coin()
		"leaf": leaf()
		"shot": seeds()
		"crystal": crystal()
		"bundle": pouch()
		"trap": folded()
		"plate",H.SPIN,H.GLUE,H.MEOW,H.WARP: plate(key)
		"stairs",H.STAIRS: stairs(key==H.STAIRS)
		"castle": castle()
		"cave": cave()
		_: push_error("未定義の道具・地物: "+key)
	return finish()

func hero(key: String):
	var p: Array = PEARL
	match key:
		"npcs": p = ORANGE
		"allies": p = LILAC
		"protected": p = ["387f91","7dc2c8","b0f3e8","effff6","ffffff"]
		"asleep": p = ["7a7199","9a8dbb","c6b4df","e3d0ee","fceefe"]
	ball(16,17,11,11,p)
	glint(11,10)
	if key=="asleep":
		for x in [11,21]: stroke([x-2,17,x,18,x+2,17],SOOT[1])
		stroke([24,6,28,6,24,9,28,9],WHITE[4])
	else:
		eyes(16,17,5)
		for x in [10,20]: px(x,15,STEEL[2])
	blush(16,20,7)
	stroke([14,20,15,21,17,21,18,20],SOOT[2])
	if key=="protected":
		gleam(24,8)
		gleam(6,21)

func sword():
	poly([10,18,22,6,27,4,25,10,13,22],STEEL[1])
	poly([10,18,22,6,27,4,12,20],SKY[4])
	line(13,20,24,9,SKY[2])
	line(10,18,22,6,SHINE)
	line(23,6,26,5,WHITE[4])
	poly([4,25,11,18,14,21,7,28],WINE[2])
	for x in [6,8,10]:
		line(x,30-x,x+2,32-x,GOLD[2])
	poly([6,16,9,15,17,23,16,26,14,24,8,18],GOLD[1])
	line(8,16,16,24,LEMON[4])
	ball(12,20,2,2,RED)
	ball(5,27,2,2,GOLD)
	gleam(18,7)

func shield():
	poly([5,9,16,4,27,9,26,20,21,26,16,29,11,26,6,20],GOLD[1])
	poly([5,9,16,4,26,9,24,19,16,27,7,19],GOLD[3])
	poly([8,10,16,7,24,10,23,19,16,25,9,19],NAVY[2])
	poly([8,10,16,7,16,25,9,19],BLUE[2])
	stroke([6,9,16,5,24,9],SHINE)
	for x in [10,22]: rect(x,11,2,2,SKY[4])
	poly([16,9,21,15,16,22,11,15],GOLD[2])
	ball(16,15,3,4,SKY)
	px(15,14,SHINE)

func sweet():
	poly([4,22,15,17,28,22,18,28,9,26],JADE[1])
	stroke([9,24,16,25,24,23],GREEN[3])
	oval(16,19,11,6,WOOD[1])
	ball(16,16,10,8,["a86444","d18c55","ecb278","ffdb98","fff4ca"])
	oval(16,12,4,2,WOOD[2])
	oval(16,12,2,1,LEMON[4])
	px(10,13,SHINE)
	px(11,12,SHINE)
	rect(19,17,2,1,WOOD[3])

func coin():
	for k in [2,1,0]:
		var x: int = 13+2*k
		var y: int = 11+5*k
		oval(x,y+2,10,5,GOLD[0])
		oval(x,y,10,5,GOLD[2])
		oval(x,y,8,4,LEMON[3])
		for j in [-5,1,4]: px(x+j,y+5,GOLD[4])
	oval(13,11,7,3,GOLD[1])
	oval(13,10,6,2,GOLD[3])
	rect(10,9,6,3,WOOD[0])
	rect(11,10,4,2,WOOD[2])
	gleam(24,7)
	gleam(8,15)

func leaf():
	poly([6,23,6,16,9,11,16,8,23,7,27,4,26,15,23,21,18,24,11,25],JADE[1])
	poly([7,22,7,16,12,11,23,8,27,4,22,13,17,19],GREEN[3])
	poly([9,23,16,17,24,10,22,18,17,22],GREEN[2])
	stroke([4,28,10,21,16,17,23,10],LEMON[4])
	stroke([11,14,11,20,16,20],LIME[4])
	stroke([16,11,16,16,21,16],LIME[4])
	px(23,19,JADE[3])

func seeds():
	for at in [[16,11],[22,20],[10,21]]:
		ball(at[0],at[1],6,6,GOLD)
		glint(at[0]-3,at[1]-3)
		stroke([at[0],at[1]+2,at[0]+2,at[1]+1,at[0]+3,at[1]-1],WOOD[2])

func crystal():
	poly([7,18,12,8,21,3,25,11,20,24,12,28],BLUE[1])
	poly([7,18,12,8,21,3,16,13,12,26],SKY[3])
	poly([12,27,16,13,24,11,20,22],SKY[2])
	poly([12,8,21,3,16,13],SKY[4])
	poly([16,13,21,3,24,11],BLUE[3])
	line(16,13,12,27,SHINE)
	line(20,22,24,11,TEAL[4])
	gleam(11,10)
	gleam(24,22)

func pouch():
	poly([10,12,7,4,14,6,18,4,24,5,20,12],PURPLE[2])
	poly([11,10,9,6,14,7,16,11],PURPLE[3])
	ball(16,20,11,8,LILAC)
	rect(10,10,13,3,WOOD[0])
	rect(10,10,12,2,GOLD[3])
	poly([16,12,21,17,16,22,11,17],RED[1])
	stroke([11,17,16,12,21,17,16,22,11,17],LEMON[3])
	gleam(16,17)
	stroke([17,11,23,13,25,18,24,21],GOLD[3])
	ball(24,21,2,2,GOLD)
	stroke([7,22,9,24,13,25],LILAC[4])

func folded():
	poly([5,15,13,8,26,12,27,19,18,26,6,23],WOOD[1])
	poly([5,15,13,8,26,12,18,20],STEEL[3])
	poly([6,16,18,20,26,13,26,17,18,23,6,20],STEEL[1])
	stroke([7,16,18,20,25,14],SKY[4])
	for x in [8,12,16]:
		poly([x,19,x+2,16,x+3,20],STEEL[4])
	poly([9,11,12,9,22,17,22,22,19,24,19,19],RED[2])
	line(10,11,20,18,ORANGE[4])

func plate(kind: String):
	var p: Array = {H.SPIN:LILAC,H.MEOW:ORANGE,H.GLUE:LIME,H.WARP:SKY,"plate":STEEL}[kind]
	oval(16,22,13,7,SOOT[1])
	oval(16,20,13,7,p[1])
	oval(16,18,13,8,p[3])
	oval(16,18,11,7,p[0])
	oval(16,18,10,6,p[1])
	for x in [4,28]: rect(x,17,1,3,SHINE)
	match kind:
		H.SPIN:
			stroke([8,17,10,15,14,14,20,14,23,16,23,20,20,22,13,22,10,20,10,18,13,16,18,16,20,17,20,19,15,19,15,18],SHINE)
		H.GLUE:
			poly([9,21,12,18,13,14,15,18,18,16,20,19,24,21],p[3])
			oval(16,21,7,1,p[2])
			px(13,17,SHINE)
			oval(20,14,1,1,p[4])
		H.MEOW:
			poly([10,21,10,13,14,16,18,16,22,13,22,21,18,23,14,23],p[4])
			eyes(16,19,3,1)
			px(16,21,RED[2])
		H.WARP:
			poly([7,21,13,14,17,18,20,15,25,21],SKY[4])
			poly([8,21,14,17,19,21],SKY[3])
			gleam(19,14)
		_:
			stroke([9,20,16,14,23,20],GOLD[3])
			rect(14,15,5,8,GOLD[2])
			rect(15,16,2,6,GOLD[4])

func stairs(fake: bool):
	var p: Array = ["100e17","262336","383545","504b5d","898390"] if fake else GOLD
	rect(3,7,27,22,p[0])
	rect(3,7,27,20,p[3])
	rect(5,9,23,17,"0b0913")
	for j in 4:
		var x := 6+j
		var y := 10+4*j
		rect(x,y,21-2*j,3,p[3-j/2])
		rect(x,y,21-2*j,1,p[4-j/2])
		rect(x,y+2,21-2*j,1,p[1])
	rect(3,7,27,1,p[4])
	rect(3,7,1,20,p[4])
	rect(29,7,1,20,p[1])
	for x in [3,27]:
		rect(x,24,3,3,p[2])
		px(x+1,25,p[4])

func cave():
	oval(16,21,15,8,JADE[0])
	oval(16,16,13,12,EARTH[0])
	for piece in [[6,20,4],[26,19,4],[8,13,5],[24,13,5],[16,9,6]]:
		ball(piece[0],piece[1],piece[2],piece[2],GREY)
		ball(piece[0]-1,piece[1]-3,piece[2]-1,2,GREEN)
	oval(16,20,8,8,CAVE_INK)
	rect(8,20,17,8,CAVE_INK)
	oval(16,21,6,7,BLACK)
	for i in 3:
		rect(11-i,24+i*2,11+i*2,1,WOOD[3])
		rect(11-i,25+i*2,11+i*2,1,WOOD[1])
	for x in [5,26]:
		ball(x,25,4,3,GREEN)
		gleam(x,23,LEMON[3])

func castle():
	rect(4,23,25,6,GREY[1])
	for i in 5:
		rect(4+i*5,24,4,2,GREY[3])
		rect(5+i*5,27,4,2,GREY[2])
	for j in 2:
		var y := 17-j*8
		var w := 11-j*4
		rect(16-w,y,2*w+1,8,WOOD[1])
		rect(17-w,y,2*w-1,7,WHITE[3])
		for side in [-1,1]:
			rect(15+side*(w-3),y+3,3,3,SOOT[1])
			px(16+side*(w-3),y+3,GOLD[3])
			rect(15+side*(w+2),y-3,2,4,"ffce73")
		for k in 5:
			var width := w+2-k*2
			rect(16-width,y-k,width*2+1,2,NAVY[0])
			rect(16-width,y-k,width*2+1,1,TEAL[(k%3)+1])
		rect(13,y-5,7,1,GOLD[3])
	rect(12,20,9,7,RED[1])
	rect(14,21,5,6,NAVY[0])
	rect(10,27,13,1,WHITE[1])
	rect(9,29,15,1,WOOD[4])
	gleam(16,3,LEMON[3])
