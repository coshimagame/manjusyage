extends SceneTree

const Ocean = preload("res://ocean_stage.gd")

func _initialize(): run.call_deferred()

func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	for count in [1,2,3]:
		game.count = count
		game.briefing_progress.highest_unlocked = 1
		game.briefing_progress.save_path = "user://test_ocean_stage.cfg"
		game.slice_mode = true
		game.launch_chars = [2,0,1].slice(0,count)
		game.start_game(1)
		assert(not game.has_ocean_route())
		game.finish(true)
		game.result_delay = 0
		game.open_control_room()
		assert(game.mode=="intermission")
		for _i in range(game.CONTROL_LINES.size()): game.advance_control_room()
		assert(game.has_ocean_route() and game.vertical.active)
		assert(game.players.map(func(p): return p.character) == [2,0,1].slice(0,count))
		var ocean: Ocean = game.vertical
		game.update_game(0.05)
		assert(ocean.milestone==0)
		game.update_game(Ocean.DIVE_AT+0.05)
		assert(ocean.milestone==1 and not game.enemies.is_empty())
		game.update_game(Ocean.RUINS_AT-Ocean.DIVE_AT+0.05)
		assert(ocean.milestone==2)
		ocean.age = Ocean.QUEEN_AT-.01
		game.update_game(.02)
		assert(ocean.milestone==3 and ocean.queen_spawned and game.enemies.size()==1)
		var queen: Dictionary = game.enemies[0]
		assert(queen.kind==3 and queen.hp == 120+72*count)
		queen.age = 2.4
		queen.hp = 1
		game.update_game(.01)
		game.bullets.append({"pos":queen.pos+Vector2(0,14),"owner":0,"vel":Vector2.UP*390,"damage":2.0})
		game.update_game(.025)
		assert(ocean.done and game.mode=="clear" and game.briefing_progress.can_launch(3))
		game.start_game(2)
		assert(not game.vertical.queen_spawned and game.vertical.age==0.0)
		game.start_game(3)
		assert(not game.has_ocean_route())
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_ocean_stage.cfg"))
	game.queue_free()
	await process_frame
	print("OCEAN PASS: Stage 1 comms, unchanged selected pilots, four environment beats, boss collision, Stage 3 unlock, 1–3-player replay")
	quit(0)
