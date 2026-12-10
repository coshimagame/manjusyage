extends SceneTree
const Garden = preload("res://garden_opening.gd")
func _initialize(): run.call_deferred()

func key(game, code: Key):
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.pressed = true
	game._input(ev)

func held(code: Key, on: bool):
	var event := InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=on
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tick(game, seconds: float):
	for _i in range(ceili(seconds*60)): game.update_game(1.0/60.0)

func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	assert(Garden.LINE_ID=="D03_001" and Garden.LINE=="待って。花壇の中央を飛ばないで")
	assert(Garden.RECORDING_ID=="D03_007" and Garden.RECORDING=="急ぐときほど、帰る道を残せ")
	assert(game.visual.garden_panorama!=null)
	for asset in [Garden.ROOT_TRUNK,Garden.ROOT_CABLES,Garden.ROOT_GEAR]:
		var pixels: Image=asset.get_image()
		assert(pixels.get_pixel(0,0).a==0.0 and pixels.get_used_rect().has_area())
	assert(game.garden.root_progress(88,100,false)==0.0)
	assert(game.garden.root_progress(92,100,false)>0.0 and game.garden.root_progress(92,100,false)<1.0)
	assert(game.garden.root_progress(95,100,true)==0.0)
	assert(game.garden.root_progress(95,100,false)==1.0)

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
		assert(game.current_stage==3 and game.garden.fired==0 and not game.garden.stand_visible(game.elapsed))
		for p in game.players: p.pos=Vector2(355,247)
		tick(game,6.18)
		assert(game.garden.recording(game.elapsed) and not game.garden.speaking(game.elapsed))
		assert(game.garden.lit_seats(game.elapsed)==0)
		assert(game.enemies.is_empty())
		held(KEY_UP,true)
		held(KEY_Z,true)
		tick(game,.17)
		held(KEY_UP,false)
		held(KEY_Z,false)
		assert(game.players[0].pos.y<233 and not game.bullets.is_empty(),"Controls and weapons remain live through the stand")
		assert(game.players.all(func(p): return p.hp==4),"The stand does not injure pilots")
		tick(game,.20)
		assert(game.garden.lit_seats(game.elapsed)==1)
		tick(game,.32)
		assert(game.garden.lit_seats(game.elapsed)==2)
		tick(game,.33)
		assert(game.garden.lit_seats(game.elapsed)==3)
		assert(game.garden.stand_lift(game.elapsed)>=.99)
		tick(game,1.0)
		assert(not game.garden.recording(game.elapsed) and not game.enemies.is_empty(),"The recording ends and the existing wave begins")
		tick(game,2.3)
		assert(not game.garden.stand_visible(game.elapsed))
		# Roots are backdrop-only: continue normal late travel, spawn,
		# shoot and leave the boss/briefing threshold unchanged.
		game.gates_done=2
		game.vertical.done=true
		game.travel=game.stage_length()*.938
		game.enemies.clear()
		game.shots.clear()
		game.wave_timer=.3
		game.players[0].pos=Vector2(380,195)
		game.players[0].inv=0
		var hp: int=game.players[0].hp
		held(KEY_DOWN,true)
		held(KEY_Z,true)
		tick(game,.12)
		held(KEY_DOWN,false)
		held(KEY_Z,false)
		assert(game.players[0].pos.y>195 and game.players[0].hp==hp and not game.bullets.is_empty())
		tick(game,.32)
		assert(not game.enemies.is_empty() and game.boss.is_empty())
		game.travel=game.stage_length()
		tick(game,.04)
		assert(not game.boss.is_empty())
		game.replay_with_current_pilots()
		assert(game.garden.root_progress(game.travel,game.stage_length(),game.vertical.active)==0.0)

	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_garden_opening.cfg"))
	print("GARDEN PASS: ocean retry, pilot carryover at clear, exact line first, three real fans with side lanes, garden retry, verbatim recording, rising deck and three seat lights, movement/fire, first regular wave, late scenery with no damage or wave changes, 1–3 players")
	quit(0)
