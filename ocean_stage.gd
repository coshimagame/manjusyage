extends "res://vertical_passage.gd"

# Standalone Stage 2 direction, on the shared local 1–3 pilot route.
# All scenery is non-colliding. An enemy's warm core is its target.
const SPRITES = [
	preload("res://art/active/stage02/shiohotaru.png"),
	preload("res://art/active/stage02/umitsubame.png"),
	preload("res://art/active/stage02/isogingan.png"),
	preload("res://art/active/stage02/kurage.png"),
]
const DIVE_AT = 4.0
const RUINS_AT = 20.0
const QUEEN_AT = 32.0
const HUD_INK = Color("091a29")
const TEAL = Color("8ce9df")
const AMBER = Color("ffc78d")

var queen_spawned := false
var aim_x := 320.0
var milestone := -1
const QUEEN_SCALE = 1.42

func reset():
	super.reset()
	queen_spawned = false
	aim_x = 320.0
	milestone = -1

func begin(g):
	super.begin(g)
	for i in range(g.count):
		g.players[i].pos = Vector2(320 + (i - (g.count-1)*0.5)*78, 276 + i*10)
	spawn = 2.4

func autopilot_motion(p) -> Vector2:
	return (Vector2(aim_x,276)-p.pos).limit_length()

func add_wave(g):
	wave += 1
	var kind := 1 if age<DIVE_AT+5.0 else (0 if age<RUINS_AT or wave%2==0 else 2)
	var middle := 164 + int((wave*137)%312)
	var slots := 2 + int(g.count)
	for i in range(slots):
		var x := clampf(middle+(i-(slots-1)*.5)*58,72,568)
		g.enemies.append({"pos":Vector2(x,54-i*13),"base":x,"age":0.0,
			"hp":2.0+int(kind==2)+int(g.count>1),"max":4.0,"cool":1.75+i*.19,
			"flash":0.0,"kind":kind,"technique":["fan","weave","orbit"][kind],
			"target":(wave+i)%g.count,"phase":i*.7+wave*.8})

func add_queen(g):
	queen_spawned = true
	g.enemies.clear()
	g.shots.clear()
	g.track("sentinel")
	var health := 120.0 + 72.0*int(g.count)
	g.enemies.append({"pos":Vector2(320,31),"age":0.0,"hp":health,"max":health,
		"cool":3.4,"volley":0,"flash":0.0,"kind":3,"technique":"queen","target":0})

func fan(g, from: Vector2, direction: Vector2, amount: int, spacing: float, speed: float, kind: String):
	for i in range(amount):
		var angle := (i-(amount-1)*.5)*spacing
		g.shots.append({"pos":from,"vel":direction.rotated(angle)*speed,"r":4,"kind":kind})

func update(g,dt):
	age += dt
	g.travel = minf(1.0, age/(QUEEN_AT+23.0))*g.stage_length()
	var band := 3 if age>=QUEEN_AT else (2 if age>=RUINS_AT else (1 if age>=DIVE_AT else 0))
	if band != milestone:
		milestone = band
		g.tell(["追憶の海 / 上方向に射撃","潜航 / 影を追跡","海底遺跡 / 発光反応","深海施設 / 巨大反応"][band],3.0)
	g.notice_time = maxf(0,g.notice_time-dt)
	if age>=QUEEN_AT and not queen_spawned:
		add_queen(g)
	else:
		spawn -= dt
		if spawn<=0 and age<QUEEN_AT-3:
			add_wave(g)
			spawn = 2.95 if age<RUINS_AT else 2.55
	if not g.enemies.is_empty(): aim_x = g.enemies[0].pos.x
	update_pilots(g,dt)

	for e in g.enemies:
		e.age += dt
		e.flash = maxf(0,e.flash-dt)
		e.cool -= dt
		if e.kind==3:
			e.pos = Vector2(320+sin(e.age*.62)*103*smoothstep(.0,3.0,e.age),lerpf(31,132,smoothstep(.0,2.4,e.age)))
			if e.cool<=0:
				e.volley += 1
				var phase: bool = e.hp<e.max*.5
				e.cool = 1.8 if phase else 2.35
				if e.volley%3==0:
					fan(g,e.pos+Vector2(0,25),Vector2.DOWN,9,.235,91,"petal")
					fan(g,e.pos+Vector2(0,25),Vector2.DOWN.rotated(.17),8,.235,57,"ring")
				else:
					e.target = e.volley%g.count
					var origin: Vector2 = e.pos+Vector2(0,28)
					var target: Vector2 = g.players[e.target].pos
					fan(g,origin,(target-origin).normalized(),7 if phase else 5,.22,92,"eye")
		else:
			e.pos.x = e.base+sin(e.age*(1.7 if e.kind==1 else 2.2)+e.phase)*(36 if e.kind==1 else 18)
			e.pos.y += dt*[47,65,41][e.kind]
			if e.cool<=0 and e.pos.y>=50 and e.pos.y<250:
				e.cool=2.6
				var target: Vector2 = g.players[e.target].pos
				fan(g,e.pos,(target-e.pos).normalized(),3 if e.kind!=1 else 1,.27,76,"petal")
	for b in g.bullets:
		b.pos += b.vel*dt
		for e in g.enemies:
			if e.hp<=0: continue
			var radius := 31.0 if e.kind==3 else 13.0
			if b.pos.distance_to(e.pos)<radius and e.pos.y>=48:
				e.hp -= b.damage
				e.flash = .075
				g.visual.hit(b.pos)
				g.sfx("hit")
				if g.players[b.owner].character==1:
					var p: Dictionary = g.players[b.owner]
					p.analysis_charge = mini(100,int(p.get("analysis_charge",0))+3)
				b.pos.y = -100
				break
	for e in g.enemies:
		if e.hp>0:
			for p in g.players:
				if p.down==0 and p.pos.distance_to(e.pos)<(33 if e.kind==3 else 15): g.hurt(p)
			continue
		g.explode(e.pos,TEAL,90 if e.kind==3 else 20)
		if e.kind==3:
			done = true
			g.score += 6500
		else:
			g.score += 120
			for p in g.players:
				if p.down==0: p.experience += 1
			if (wave+e.kind+e.target)%5==0:
				g.pickups.append({"pos":e.pos,"kind":0 if g.pickups.size()%2==0 else 1})
	for shot in g.shots:
		shot.pos += shot.vel*dt
		for p in g.players:
			if p.down==0 and p.pos.distance_to(shot.pos)<8+shot.r:
				g.hurt(p)
				shot.pos.y = 900
				break
	for item in g.pickups:
		item.pos.y += dt*51
		for p in g.players:
			if p.down!=0 or p.pos.distance_to(item.pos)>=19: continue
			if item.kind==0: p.hp = mini(4,p.hp+1)
			else: p.charge = minf(100,p.charge+24)
			g.visual.pillar(item.pos,item.kind)
			g.sfx("pickup")
			g.score += 50
			item.pos.y = 900
			break
	g.bullets = g.bullets.filter(func(b): return b.pos.y>46 and b.pos.x>0 and b.pos.x<640)
	g.enemies = g.enemies.filter(func(e): return e.hp>0 and e.pos.y<352)
	g.shots = g.shots.filter(func(b): return b.pos.y>41 and b.pos.y<341 and b.pos.x>0 and b.pos.x<640)
	g.pickups = g.pickups.filter(func(item): return item.pos.y<341)
	if done:
		g.travel = g.stage_length()
		g.shots.clear()
		g.bullets.clear()
		g.finish(true)
	elif not g.players.any(func(p): return p.down==0) and g.reserves==0:
		g.finish(false)

func prepare_capture(g,name):
	age = {"ocean-surface":2.7,"ocean-descent":11.5,"ocean-deep":25.5,"ocean-kurage":38.0}[name]
	if name=="ocean-kurage":
		add_queen(g)
		g.enemies[0].age=4.3
		g.enemies[0].cool=.22
		fan(g,Vector2(371,160),Vector2.DOWN,7,.23,90,"petal")
	else:
		add_wave(g)
		for i in range(g.enemies.size()):
			g.enemies[i].pos.y = 93+i*29
			g.enemies[i].age = .4+i*.1
			g.enemies[i].cool = .77+i*.36
	spawn = 2.0

func draw(g):
	var depth := smoothstep(DIVE_AT,QUEEN_AT,age)
	var line := lerpf(221,-42,smoothstep(1.0,8.5,age))
	var surface := Color("226a84").lerp(Color("071530"),depth)
	var abyss := Color("13374f").lerp(Color("050d22"),depth)
	for y in range(44,360,3):
		var sky := Color("183759").lerp(Color("e78e87"),smoothstep(50,228,y))
		var water := surface.lerp(abyss,smoothstep(line,360,y))
		g.draw_rect(Rect2(0,y,640,3),sky if y<line else water)
	if line>45:
		g.draw_circle(Vector2(450,roundf(line)-34),22,Color("f9ba9a"))
		for k in range(11):
			var x := fposmod(k*151-11*age,814)-86
			var y := line-58-k%4*23.0
			g.draw_rect(Rect2(x,y,88+k%3*14,3),Color("876b89",.7))
			g.draw_rect(Rect2(x+15,y+3,42+k%4*10,2),Color("be8493",.6))
		# Hills below the clouds break up the long flat horizon behind the sea.
		var shoreline := PackedVector2Array([Vector2(0,line+2)])
		for x in range(0,641,8):
			var hill := maxf(0.0, sin(x*.017+1.1))*(10+8*sin(x*.029))
			shoreline.append(Vector2(x,roundf(line-3-hill)))
		shoreline.append(Vector2(640,line+2))
		g.draw_colored_polygon(shoreline,Color("795c77",.8))
		var waterline := PackedVector2Array()
		for x in range(0,641,5):
			waterline.append(Vector2(x,roundf(line+sin(x*.064+age*2.2)*3+sin(x*.029-age)*2)))
		g.draw_polyline(waterline,Color("b9d4c9"),3)
		g.draw_polyline(waterline,Color("f2d3bc"),1)
		for i in range(42):
			var x := fposmod(i*107-age*25,680)-20
			var y := line+7+(i*19)%74
			g.draw_rect(Rect2(roundf(x),roundf(y),12+(i*11)%29,1 if i%3 else 2),Color("acded4",.43 if i%4==0 else .23))
	else:
		for k in range(8):
			var x := float(k*97)-46.0+sin(age*.44+k)*20
			var r := 17.0+k%4*8.0
			var beam := PackedVector2Array([Vector2(x,44),Vector2(x+r,44),Vector2(x+100+r*2,310),Vector2(x+74,280)])
			g.draw_colored_polygon(beam, Color("86fff1", (1-depth)*(.085 if k%3==0 else .035)))
		# Broken caustic filaments dissolve before the foreground: never aim markers.
		for i in range(14):
			var y := floorf(fposmod(i*41-age*22,294))+47
			var x := fposmod(i*111+sin(age+i)*12,690)-35
			var strand := PackedVector2Array()
			for j in range(9):
				strand.append(Vector2(roundf(x+j*6),roundf(y+sin(j*.53+i)*4.0)))
			g.draw_polyline(strand,Color("75d4c6",(1-depth)*.12),1)
	# Distant shoals and the silhouette crossing ahead of the descent.
	for i in range(21):
		var x := fposmod(i*47-age*15+sin(i*3.2)*19,716)-38
		var y := fposmod(i*29-age*7.5,306)+45
		if y<line+30: continue
		g.draw_line(Vector2(roundf(x),roundf(y)),Vector2(roundf(x)+3+i%5,roundf(y)-1),Color("65bfcb",.20-depth*.11),2 if i%5==0 else 1)
	if age>5.5 and age<18.0:
		var shade := Vector2(-190+(age-5.5)*90,216-(age-5.5)*10)
		var fade := smoothstep(5.5,8.0,age)*(1.0-smoothstep(15,18,age))
		g.draw_texture_rect(SPRITES[3],Rect2(shade,Vector2(296,172)),false,Color(.07,.12,.23,fade*.63))
	# Far archways, closer masonry, small lights and kelp form separate depth planes.
	var relic := smoothstep(14.0,23.0,age)
	if relic>0:
		for side in [0,1]:
			for j in range(5):
				var y := floorf(fposmod(j*103-age*13,493))-71
				var xx := 55.0 if side==0 else 509.0
				g.draw_rect(Rect2(xx,y,76,66),Color("273751",relic*.82))
				var arch := PackedVector2Array([Vector2(xx+8,y+66),Vector2(xx+8,y+31),
					Vector2(xx+16,y+19),Vector2(xx+29,y+12),Vector2(xx+47,y+12),
					Vector2(xx+60,y+19),Vector2(xx+68,y+31),Vector2(xx+68,y+66)])
				g.draw_colored_polygon(arch,Color("0b1d34",relic*.94))
				g.draw_polyline(arch,Color("69728f",relic*.26),1)
				g.draw_rect(Rect2(xx-4,y+7,84,4),Color("455776",relic*.59))
				g.draw_rect(Rect2(xx+12,y+5,52,2),Color("8093ab",relic*.43))
			for i in range(6):
				var y := floorf(fposmod(i*61-age*34,389))-28
				var w := 47+int(sin(i*2.8+side)*16)
				var x := 0 if side==0 else 640-w
				var rim := x+w-4 if side==0 else x
				var rock := Color("152c43",relic)
				g.draw_rect(Rect2(x,y,w,54),rock)
				g.draw_rect(Rect2(x,y+52,w+4,8),Color("0a1b31",relic))
				g.draw_rect(Rect2(x,y+2,w,2),Color("516477",relic*.61))
				g.draw_rect(Rect2(rim,y+6,3,43),Color("506679",relic*.51))
				var kelp := PackedVector2Array()
				for j in range(6):
					var pull := 1.0 if side==0 else -1.0
					kelp.append(Vector2(rim+pull*(4+j*3+sin(j*.9+age*2+i)*4),y+38-j*5))
				g.draw_polyline(kelp,Color("44778a",relic*.69),2)
				for k in range(4):
					var xx := x+5+(k*19+i*7)%maxi(10,w-14)
					g.draw_rect(Rect2(xx,y+12+k*9,3+k%2*4,2),Color("49bfc1",relic*(.32+k*.07)))
	if age>RUINS_AT+4:
		var station := smoothstep(RUINS_AT+4,QUEEN_AT+2,age)
		var y := 51.0+(1-station)*103.0
		g.draw_rect(Rect2(155,y,330,88),Color("121c39",station*.77))
		for row in range(8):
			var wid := 315.0-row*27
			g.draw_rect(Rect2(320-wid*.5,y+row*10,wid,6),Color("4a4d75",station*.27))
		for i in range(11):
			var x := 204+i*23.0
			g.draw_rect(Rect2(x,y+25,3,28+i%4*6),Color("767ab3",station*.2))
			g.draw_rect(Rect2(x,y+27,2,3),Color("a0abec",station*.6))
	# Sharp, sparse plankton moves up faster than the architecture.
	for i in range(59):
		var y := fposmod(i*53.0-age*(28+i%3*15),300)+48
		if y<line+17: continue
		var x := fposmod(i*131.0+sin(age*.9+i)*11,640)
		var alpha := (.24 if i%7==0 else .09)+.04*sin(age*2+i)
		g.draw_rect(Rect2(floorf(x),floorf(y),2 if i%7==0 else 1,3 if i%7==0 else 1),Color("a1dfdf",alpha))

func draw_enemy(g,e):
	var crown: bool = e.kind==3
	var scale_factor := (QUEEN_SCALE+.09*sin(e.age*5.0)) if crown else (1.43+.10*sin(e.age*7.0+e.kind))
	var tex: Texture2D = SPRITES[e.kind]
	var size := (tex.get_size()*scale_factor).round()
	var offset := Vector2(0,14) if crown else Vector2.ZERO
	var anchor: Vector2 = e.pos.round()
	var preparing := clampf((.50-e.cool)/.5,0,1)
	if crown:
		g.draw_circle(anchor+offset,70,Color("7581fa",.09))
		g.draw_circle(anchor+offset,54,Color("5be0ff",.10))
		g.draw_arc(anchor,31,0,TAU,36,Color(AMBER,.35+preparing*.4),1)
	elif preparing>0 and e.pos.y<250:
		var direction: Vector2 = (g.players[e.target].pos-e.pos).normalized()
		g.draw_line(anchor+direction*12,anchor+direction*(18+20*preparing),Color(AMBER,preparing*.55),1)
	var modulate := Color("fff2ce") if e.flash>0 else Color.WHITE
	g.draw_texture_rect(tex,Rect2((anchor+offset-size*.5).round(),size),false,modulate)
	if crown:
		g.draw_circle(anchor,4+2*preparing,Color(AMBER,.49+preparing*.45))
		g.draw_circle(anchor,2,Color("fff6cb"))
		if preparing>0:
			var muzzle := anchor+Vector2(0,28)
			g.draw_arc(muzzle,6+9*preparing,0,TAU,20,Color(AMBER,preparing*.8),1)
		for x in [-1,1]:
			g.draw_line(anchor+Vector2(x*4,0),anchor+Vector2(x*13,0),Color(AMBER,.66),1)

func draw_overlay(g):
	var label := "海面" if age<DIVE_AT else ("潜航中" if age<RUINS_AT else ("海底遺跡" if age<QUEEN_AT else "深海施設"))
	g.draw_rect(Rect2(0,337,640,23),HUD_INK)
	g.draw_line(Vector2(0,337),Vector2(640,337),Color("53758b"))
	g.japanese("02   追憶の海",Vector2(14,353),12,TEAL)
	g.japanese(label,Vector2(556,353),11,TEAL)
	g.draw_rect(Rect2(178,346,282,4),Color("253c57"))
	g.draw_rect(Rect2(178,346,282*minf(age/QUEEN_AT,1.0),4),Color("3a96a8"))
	for point in [DIVE_AT,RUINS_AT,QUEEN_AT]:
		g.draw_rect(Rect2(177+282*point/QUEEN_AT,344,2,8),TEAL)
	if queen_spawned and not g.enemies.is_empty():
		var boss_hp: float = clampf(g.enemies[0].hp/g.enemies[0].max,0,1)
		g.draw_rect(Rect2(159,50,322,25),Color(HUD_INK,.88))
		g.japanese("海月王",Vector2(171,67),12,AMBER)
		g.draw_rect(Rect2(225,59,243,5),Color("3b294b"))
		g.draw_rect(Rect2(225,59,243*boss_hp,5),Color("cb7fc1"))
	elif g.notice_time>0 and g.mode=="play":
		g.draw_rect(Rect2(14,55,168,24),Color(HUD_INK,.88))
		g.draw_rect(Rect2(14,55,2,24),TEAL)
		g.japanese(g.notice,Vector2(23,71),11,TEAL)
