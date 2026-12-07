extends SceneTree

const Bank = preload("res://pilot_bank.gd")

func _initialize(): run.call_deferred()

func press(code: Key, on: bool):
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = on
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func pose_of(p: Dictionary) -> int:
	return Bank.pose(float(p.get("bank",0.0)))

func tick(game, frames: int):
	for _i in range(frames): game.update_game(1.0/60.0)

func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	assert(Bank.steering(Vector2(.05,-.14),false)==0.0, "Stick drift is neutral")
	assert(Bank.steering(Vector2.UP,true)==0.0, "Forward movement is not a vertical-stage bank")
	for i in range(3):
		for view in [0.0,-PI*.5]:
			assert(game.visual.bank_frame_for(i,view,0.0)==null, "Neutral uses the adopted original")
			var up: Texture2D=game.visual.bank_frame_for(i,view,-1.0)
			var down: Texture2D=game.visual.bank_frame_for(i,view,1.0)
			assert(up!=null and down!=null and up.get_size()==down.get_size())
			assert(up.get_image().get_data()!=down.get_image().get_data(), "Both directions need a distinct pose")
			assert(up.get_image().get_used_rect().size.x>=43)
	for count in [1,2,3]:
		game.count=count
		game.start_game(1)
		var p: Dictionary=game.players[0]
		var neutral_y: float=p.pos.y
		press(KEY_UP,true)
		if count>1: press(KEY_S,true)
		tick(game,1)
		assert(pose_of(p)==-1, "One-tick taps start the roll without jumping to the deep pose")
		tick(game,7)
		assert(pose_of(p)==-4 and p.pos.y<neutral_y, "P1 Up movement selects the lift pose")
		if count>1: assert(pose_of(game.players[1])==4, "P2 can choose the opposite pose independently")
		if count>2: assert(pose_of(game.players[2])==0, "Idle P3 remains neutral")
		press(KEY_UP,false)
		press(KEY_S,false)
		tick(game,8)
		assert(pose_of(p)==0 and is_zero_approx(p.bank), "Release returns to adopted pose")
		press(KEY_DOWN,true)
		tick(game,8)
		assert(pose_of(p)==4 and is_equal_approx(p.pos.y,neutral_y), "Down moves and banks symmetrically")
		press(KEY_DOWN,false)
		game.start_game(2)
		p=game.players[0]
		assert(game.vertical.active and pose_of(p)==0)
		var neutral_x: float=p.pos.x
		press(KEY_LEFT,true)
		tick(game,8)
		assert(pose_of(p)==-4 and p.pos.x<neutral_x)
		press(KEY_LEFT,false)
		press(KEY_RIGHT,true)
		tick(game,16)
		assert(pose_of(p)==4 and p.pos.x>neutral_x)
		press(KEY_RIGHT,false)
		game.replay_with_current_pilots()
		assert(pose_of(game.players[0])==0, "Retry starts with no old bank")
	game.queue_free()
	await process_frame
	print("PILOT BANK PASS: distinct frames for all hulls; keyboard up/down and left/right, release, 1–3 pilot independence, preserved speed and retry reset")
	quit(0)
