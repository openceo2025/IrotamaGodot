extends SceneTree
## Invoked by save_boundaries.py in a disposable XDG directory ONLY.
func _initialize(): run.call_deferred()

func run():
	var sandbox := OS.get_environment("IROTAMA_SAVE_TEST_ROOT")
	if sandbox.is_empty() or ProjectSettings.globalize_path("user://").replace("\\","/").trim_suffix("/") != sandbox.replace("\\","/").path_join("IrotamaGodot"):
		printerr("Run with tests/save_boundaries.py. No real save will be opened.")
		quit(2)
		return
	var app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var g = app.game
	var stage := OS.get_cmdline_user_args()
	if "create" in stage:
		if g.has_save(): quit(3); return
		app.choose()
		if g.s.area!="field" or g.s.walk.size()!=100: quit(4); return
		g.s.pos=g.s.stairs
		if not g.enter_cave(): quit(5); return
		g.s.gold=714
		g.s.scent=[{"pos":g.s.pos,"step":1}]
		g.s.scent_step=1
		app.show_mode("menu",2)
		app.choose()
		if app.mode!="title" or not g.has_save(): quit(6); return
	elif "resume_death" in stage:
		app.choose()
		if g.s.area!="dungeon" or g.s.gold!=714 or g.s.scent.size()!=1: quit(7); return
		g.s.enemies.clear()
		g.s.bag.clear()
		g.s.hp=1
		g.s.food=0
		g.wait_turn()
		app.after_turn()
		if g.has_save() or g.s.area!="field" or app.mode!="play": quit(8); return
	else: quit(9); return
	app.free()
	quit(0)
