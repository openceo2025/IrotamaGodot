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
		g.s.bag.append({"kind":"バンドル","used":1,"contents":[{"kind":"氷の結晶","count":3}]})
		g.ready_ammo(2,0)
		var start: Vector2i = g.s.pos
		g.set_position(g.s.stairs)
		g.set_position(start)
		g.s.floor_turns = 39
		var tile: Vector2i = g.s.hazards.keys()[0]
		g.s.hazards[tile] = {"kind":"ねばねばの罠","visible":true,"uses":1}
		g.set_effect("stuck",3)
		g.s.gear = {"盾":0,"剣":1}
		g.s.enemies[0].hp = 2
		g.s.enemies[0].atk = 6
		g.s.face = Vector2i.UP
		app.show_mode("menu",3)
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
		if g.shot_source()!=Vector2i(2,0) or not g.s.explored.has(g.s.stairs) or g.s.floor_turns!=39:
			quit(1)
			return
		if g.effect_left("stuck")!=3 or not {"kind":"ねばねばの罠","visible":true,"uses":1} in g.s.hazards.values():
			quit(1)
			return
		if not g.suspend() or FileAccess.get_sha256(g.save_path)!=digest:
			quit(1)
			return
		print("restored ", digest)
		g.s.enemies.clear()
		g.wait_turn()
		if g.s.enemies.size()!=1 or g.s.floor_turns!=40:
			quit(1)
			return
		DirAccess.remove_absolute(g.save_path)
	await create_timer(.25).timeout
	quit()
