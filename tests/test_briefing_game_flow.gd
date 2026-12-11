extends SceneTree
# Run headless with an isolated Godot user:// profile.
func _initialize(): run.call_deferred()

func key(game, code: Key):
	var event := InputEventKey.new()
	event.physical_keycode=code
	event.pressed=true
	game._input(event)

func run():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.briefing_progress.save_path="user://test_briefing_game_flow.cfg"
	game.briefing_progress.highest_unlocked=1
	game.briefing_progress.cleared.clear()
	game.count=3
	game.pilot_offset=1
	game.slice_mode=false # Full-game flow (slice mode pins runs to the stage-1 demo).
	game.start_game()
	assert(game.mode=="play")
	assert(game.players.map(func(p):return p.character)==[1,2,0])
	assert(not game.briefing_progress.can_select(2))
	assert(not game.briefing_progress.feature_available("mafio"))
	game.finish(true)
	assert(game.mode=="clear" and game.briefing_progress.can_select(2))
	game.open_briefing(2)
	assert(game.mode=="briefing" and game.briefing_stage==2)
	# STAGE-001: stage 2 is playable once unlocked; launching enters play on stage 2.
	game.launch_from_briefing()
	assert(game.mode=="play" and game.current_stage==2)
	game.briefing_stage=1
	game.briefing_slot=0
	game.change_briefing_character()
	assert(game.briefing_chars.slice(0,3)==[2,1,0])
	game.launch_from_briefing()
	assert(game.mode=="play" and game.players[0].character==2)
	assert(game.players[1].character==1 and game.players[2].character==0)
	assert(game.briefing_progress.highest_unlocked==2)
	# A real enemy spawned by the stage, caught by the ordinary C input.
	var archive_path: String=game.MafioArchive.SAVE_PATH
	game.mafio_archive.captured.clear()
	assert(game.mafio_archive.texture_note("P-002").is_empty())
	game.launch_chars=[2,1,0]
	game.start_game(1)
	game.spawn_wave()
	var fan: Dictionary
	for enemy in game.enemies:
		if enemy.technique=="fan":
			fan=enemy
			break
	assert(not fan.is_empty())
	game.players[0].pos=fan.pos+Vector2(64,0)
	key(game,KEY_C)
	assert(fan.hp==0 and game.players[0].learned=="fan")
	assert(game.mafio_archive.unlocked("P-002"))
	game.mafio_archive.captured.clear()
	game.mafio_archive.load_data()
	assert(game.mafio_archive.texture_note("P-002")=="うすパリ。あとから、ちょっとしゅわっ。")
	assert(game.mafio_archive.texture_note("P-001").is_empty())
	# Archive still works in battle, before Stage 4 is reached.
	key(game,KEY_TAB)
	key(game,KEY_E)
	assert(game.mode=="status" and game.archive_page)
	key(game,KEY_ESCAPE)
	assert(game.mode=="play")
	for n in [1,2,3]:
		game.count=n
		var pilots := [2,0,1].slice(0,n)
		game.launch_chars=pilots
		game.start_game(3)
		game.finish(true)
		game.result_delay=.3
		key(game,KEY_ENTER)
		assert(game.mode=="clear")
		game.result_delay=0
		key(game,KEY_ENTER)
		assert(game.mode=="muu_handoff" and game.briefing_stage==4 and game.current_stage==3)
		assert(game.briefing_chars.slice(0,n)==pilots)
		key(game,KEY_E)
		assert(game.mode=="muu_handoff")
		if n==1:
			game.update_muu_handoff(game.MUU_HANDOFF_SECONDS-.25)
			assert(game.mode=="muu_handoff")
			game.update_muu_handoff(.26)
		elif n==2:
			key(game,KEY_ESCAPE)
		else:
			key(game,KEY_ENTER)
		assert(game.mode=="briefing" and game.current_stage==3)
		assert(game.briefing_chars.slice(0,n)==pilots)
		assert(game.briefing_chars.has(0) and game.briefing_chars.has(1) and game.briefing_chars.has(2))
		key(game,KEY_E)
		assert(game.mode=="briefing_archive" and game.archive_cursor==1)
		key(game,KEY_DOWN)
		assert(game.archive_cursor==2)
		key(game,KEY_ESCAPE)
		assert(game.mode=="briefing")
		key(game,KEY_ESCAPE)
		assert(game.mode=="clear")
		key(game,KEY_R)
		assert(game.current_stage==3 and game.mode=="play")
		game.finish(true)
		game.result_delay=0
		key(game,KEY_ENTER)
		assert(game.mode=="muu_handoff" and game.muu_handoff_time==0)
		key(game,KEY_ENTER)
		assert(game.mode=="briefing" and game.current_stage==3)
		key(game,KEY_ENTER)
		assert(game.mode=="play" and game.current_stage==4)
		assert(game.players.map(func(p):return p.character)==pilots)
	# Optional empty archive and a launch with マフィオ not in the crew.
	game.mafio_archive.captured.clear()
	game.mode="menu"
	game.count=1
	game.menu_stage=4
	game.open_select()
	game.briefing_chars=[0,2,1]
	key(game,KEY_ENTER)
	assert(game.mode=="briefing")
	key(game,KEY_E)
	assert(game.mode=="briefing_archive" and game.archive_cursor==0)
	key(game,KEY_E)
	key(game,KEY_ENTER)
	assert(game.mode=="play" and game.current_stage==4 and game.players[0].character==0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(archive_path))
	var progress_path=game.briefing_progress.save_path
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(progress_path))
	print("BRIEFING FLOW PASS: stage-1 launch, clear unlock, stage-2 launch, stage-1 replay, pilot swaps, genuine capture and reload, empty and populated archives, 1–3P Stage 4 briefing")
	quit(0)
