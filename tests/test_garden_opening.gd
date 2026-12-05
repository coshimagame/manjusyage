extends SceneTree
const Garden = preload("res://garden_opening.gd")
func _initialize(): run.call_deferred()

func key(game, code: Key):
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.pressed = true
	game._input(ev)

func tick(game, seconds: float):
	for _i in range(ceili(seconds*60)): game.update_game(1.0/60.0)

func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	assert(Garden.LINE_ID=="D03_001" and Garden.LINE=="待って。花壇の中央を飛ばないで")
	assert(game.visual.garden_panorama!=null)
	game.briefing_progress.save_path="user://test_garden_opening.cfg"
	for count in [1,2,3]:
		game.count=count
		game.briefing_progress.highest_unlocked=2
		game.launch_chars=[2,0,1].slice(0,count)
		game.start_game(2)
		game.finish(true)
		game.result_delay=0
		key(game,KEY_R)
		assert(game.current_stage==2 and game.mode=="play" and game.vertical.age==0)
		assert(game.players.map(func(p): return p.character)==[2,0,1].slice(0,count))
		game.finish(true)
		key(game,KEY_ENTER)
		assert(game.current_stage==2 and game.mode=="clear")
		game.result_delay=0
		key(game,KEY_ENTER)
		assert(game.current_stage==3 and game.mode=="play" and not game.vertical.active)
		assert(game.players.map(func(p): return p.character)==[2,0,1].slice(0,count))
		assert(not game.garden.speaking(game.elapsed) and game.garden.fired==0)
		tick(game,2.0)
		assert(game.garden.speaking(game.elapsed) and game.shots.is_empty())
		tick(game,1.8)
		assert(game.garden.fired==1 and game.shots.size()==5)
		assert(game.shots.all(func(shot): return shot.kind=="garden_petal" and shot.vel.x<0))
		var central: Dictionary=game.players[0]
		central.pos=Vector2(100,187)
		for j in range(1,count): game.players[j].pos=Vector2(100,60 if j==1 else 311)
		tick(game,4.4)
		assert(game.garden.fired==3 and not game.garden.speaking(game.elapsed) and central.hp<4)
		assert(game.players.slice(1).all(func(p): return p.hp==4))
		assert(not game.enemies.is_empty(),"Existing Stage 3 play must resume after the opening")
		game.replay_with_current_pilots()
		assert(game.current_stage==3 and game.garden.fired==0)
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_garden_opening.cfg"))
	print("GARDEN PASS: ocean retry, pilot carryover at clear, exact line first, three real fans with side lanes, garden retry, 1–3 players")
	quit(0)
