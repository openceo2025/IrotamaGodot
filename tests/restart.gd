extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var app = preload("res://main.tscn").instantiate()
	app.game.save_path = "user://restart-test.sav"
	root.add_child(app)
	await process_frame
	var g = app.game
	if OS.get_cmdline_user_args().has("save"):
		g.start(94)
		g.descend()
		g.s.food = 512
		g.s.max_hp = 18
		g.s.level = 2
		g.s.hp = 17
		g.s.conditions["検証"] = 4
		g.s.bag = [{"kind":"盾","plus":0},{"kind":"剣","plus":0}]
		g.s.gear = {"盾":0,"剣":1}
		g.s.enemies[0].hp = 2
		g.s.enemies[0].atk = 6
		g.s.face = Vector2i.UP
		app.show_mode("menu",2)
		app.choose()
		if app.mode != "title" or not g.has_save():
			quit(1)
			return
		print("saved ",FileAccess.get_sha256(g.save_path))
	else:
		if not g.has_save():
			quit(1)
			return
		var digest := FileAccess.get_sha256(g.save_path)
		app.choose()
		if app.mode!="play" or g.s.hp!=17 or g.s.food!=512 or g.s.enemies[0].hp!=2 or g.s.enemies[0].atk!=6 or g.s.conditions.get("検証")!=4 or g.attack_power()!=7 or g.defense()!=3 or g.s.floor!=2 or g.s.face!=Vector2i.UP:
			quit(1)
			return
		if not g.suspend() or FileAccess.get_sha256(g.save_path)!=digest:
			quit(1)
			return
		print("restored ", digest)
		DirAccess.remove_absolute(g.save_path)
	await create_timer(.25).timeout
	quit()
