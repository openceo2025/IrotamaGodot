extends SceneTree
## 図鑑の全モンスターを並べた確認用スクリーンショットを preview/monsters.png に出力する。
func _initialize():
	run.call_deferred()

func run():
	var app = preload("res://main.tscn").instantiate()
	app.game.save_path = "user://showcase.sav"
	root.add_child(app)
	await process_frame
	var g = app.game
	g.start(14)
	app.show_mode("play")
	var s = g.s
	s.walk = {}
	for y in range(s.pos.y-7, s.pos.y+8):
		for x in range(s.pos.x-11, s.pos.x+12):
			s.walk[Vector2i(x,y)] = true
	s.items = {s.pos+Vector2i(1,1): {"kind":"円","amount":50}, s.pos+Vector2i(-1,1): {"kind":"剣","plus":1}}
	s.enemies.clear()
	var i := 0
	for kind in preload("res://monsters.gd").MONSTERS:
		var p := Vector2i(s.pos.x - 9 + (i % 10) * 2, s.pos.y + [-6,-4,-2,1,3,5][floori(i/10.0)])
		if p == s.pos: p += Vector2i(0, 1)
		g.spawn(kind, p)
		i += 1
	g.effects.append({"kind":"powder","from":s.pos+Vector2i(4,4),"to":s.pos})
	app.after_turn()
	app.fx_t = .2
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://preview/monsters.png")
	quit()
