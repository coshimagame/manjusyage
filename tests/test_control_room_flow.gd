extends SceneTree

func _initialize(): run.call_deferred()

func key(game, code: Key):
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	game._input(event)

func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	for count in [1, 2, 3]:
		game.briefing_progress.save_path = "user://test_control_room_flow.cfg"
		game.briefing_progress.highest_unlocked = 1
		game.briefing_progress.cleared.clear()
		game.slice_mode = true
		game.count = count
		game.launch_chars = [2,0,1].slice(0,count)
		game.start_game(1)
		game.finish(true)
		assert(game.mode == "clear")
		key(game, KEY_ENTER)
		assert(game.mode == "clear", "Result delay should block early input")
		game.result_delay = 0.0
		key(game, KEY_ENTER)
		assert(game.mode == "intermission" and game.control_pilot == 2)
		assert(is_zero_approx(game.control_scroll), "Scrolling should reset for each call")
		var old_travel: float = game.travel
		var old_elapsed: float = game.elapsed
		game._process(0.5)
		assert(game.control_scroll > 0.0 and game.control_line == 0)
		assert(game.travel == old_travel and game.elapsed == old_elapsed, "Scenery movement must not advance the game simulation")
		if count == 2:
			key(game, KEY_ESCAPE)
		else:
			for n in range(game.CONTROL_LINES.size()):
				assert(game.control_line == n)
				key(game, KEY_ENTER)
		assert(game.mode == "play" and game.current_stage == 2 and not game.slice_mode)
		assert(game.players.map(func(p): return p.character) == [2,0,1].slice(0,count))
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_control_room_flow.cfg"))
	print("CONTROL ROOM PASS: clear -> dialogue or skip -> stage 2; 1/2/3 pilot selections retained")
	quit(0)
