extends RefCounted

# Candidate art, not canon. Native-size detail is redrawn over registered sprites.
var cosmos: Texture2D
const ArtCatalog = preload("res://art_catalog.gd")
const PilotBank = preload("res://pilot_bank.gd")
var bank_frames: Array[Dictionary] = []
var horizontal_hulls: Array[AtlasTexture] = []
var vertical_hulls: Array[AtlasTexture] = []
var stage_concepts: Texture2D
var garden_panorama: Texture2D
var red_echo_panorama: Texture2D
const SKY_FAR = preload("res://art/active/stage04/sky/far.png")
const SKY_NEAR = preload("res://art/active/stage04/sky/near.png")
const SKY_BRIDGE = preload("res://art/active/stage04/sky/bridge.png")
var creatures=[]
var blasts=[]
var hits=[]
var confirms=[]
var pillars=[]
var intensity=1.0
var flash_level=.35

func slot_or(key:String, fallback:String) -> Texture2D:
	# Swappable-art convention: an art/active/<key>.png drop-in wins over the
	# built-in file, so any of these textures can be replaced without code.
	# PNGs are read as images (not import-cache resources), matching game.gd.
	var flat="res://art/active/"+key+".png"
	if FileAccess.file_exists(flat):
		var image=Image.load_from_file(flat)
		if image and not image.is_empty(): return ImageTexture.create_from_image(image)
	if ResourceLoader.exists(fallback):
		var texture := load(fallback) as Texture2D
		if texture:
			return texture
	var fallback_image=Image.load_from_file(fallback)
	if fallback_image and not fallback_image.is_empty(): return ImageTexture.create_from_image(fallback_image)
	return null

func setup():
	cosmos=slot_or("v09_cosmos","res://art/v09/cosmos.png")
	horizontal_hulls.clear()
	vertical_hulls.clear()
	bank_frames.clear()
	for pilot in range(3):
		horizontal_hulls.append(ArtCatalog.pilot_hull(pilot,false))
		vertical_hulls.append(ArtCatalog.pilot_hull(pilot,true))
	for overhead in [false,true]:
		for pilot in range(3):
			bank_frames.append(PilotBank.bake(horizontal_hulls[pilot],vertical_hulls[pilot],overhead))
	# STG-CONCEPT-001 is a user-supplied eight-stage concept board. Only its
	# Stage 1 environment strip is used here as a dim, non-colliding backdrop;
	# the other seven rows remain concept material, not playable stage claims.
	stage_concepts=slot_or("stage_concept_board","res://art/concept/eight_stage_retro_pixel_concepts_20261106.png")
	red_echo_panorama = bake_red_echo_panorama()
	garden_panorama = preload("res://garden_opening.gd").new().bake(stage_concepts)
	for i in range(4):creatures.append(slot_or("v09_enemy_"+str(i),"res://art/v09/enemy-"+str(i)+".png"))

# Fade the panorama into the star field instead of placing a rectangular
# slice of the concept board across the playfield. This runs only at setup.
func bake_red_echo_panorama() -> Texture2D:
	if stage_concepts == null:
		return null
	var source := stage_concepts.get_image()
	var crop := Rect2i(180, 0, 635, 116)
	if source == null or not Rect2i(Vector2i.ZERO, source.get_size()).encloses(crop):
		return null
	var image := source.get_region(crop)
	image.convert(Image.FORMAT_RGBA8)
	for y in range(image.get_height()):
		var fade := smoothstep(0.0, 22.0, float(y)) * (1.0 - smoothstep(39.0, 111.0, float(y)))
		for x in range(image.get_width()):
			var c := image.get_pixel(x, y)
			c.a *= fade * smoothstep(0.0, 36.0, float(mini(x, 634 - x)))
			image.set_pixel(x, y, c)
	return ImageTexture.create_from_image(image)

# Decorative silhouettes only: these sit behind player and hostile projectiles.
func red_echo_roots(g,travel: float):
	for i in range(5):
		var x := floorf(fposmod(i * 173.0 - travel * .16, 865.0)) - 90.0
		var lower := i % 2 == 0
		var sign_y := -1.0 if lower else 1.0
		var y := 331.0 if lower else 46.0
		var crest := 42.0 + (i * 17) % 38
		var root_points := PackedVector2Array()
		var rim := PackedVector2Array()
		for j in range(12):
			var t := float(j) / 11.0
			var root_x := floorf(x + t * (88 + i * 4))
			var root_y := floorf(y + sign_y * sin(t * PI * .81) * crest)
			root_points.append(Vector2(root_x, root_y))
			rim.append(Vector2(root_x, root_y + sign_y * 3))
		g.draw_polyline(root_points, Color("180e23", .88), 10.0)
		g.draw_polyline(rim, Color("623444", .68), 2.0)
		g.draw_polyline(root_points, Color("39243c", .78), 3.0)
		for j in [4, 7, 10]:
			var p := rim[j]
			var glow := .31 + .13 * sin(g.clock * 1.35 + i + j)
			g.draw_rect(Rect2(p, Vector2(3, 1)), Color("be735e", glow))

func update(dt):
	for e in blasts:e.age+=dt
	blasts=blasts.filter(func(e):return e.age<e.life)
	for h in hits:h.age+=dt
	hits=hits.filter(func(h):return h.age<.16)
	for c in confirms:c.age+=dt
	confirms=confirms.filter(func(c):return c.age<.62)
	for pl in pillars:pl.age+=dt
	pillars=pillars.filter(func(pl):return pl.age<.45)

func pillar(pos,kind):
	# V15: a short light pillar marks a pickup so collection reads at a glance.
	if pillars.size()<12:pillars.append({"pos":pos,"kind":kind,"age":0.0})

func hit(pos):
	if hits.size()<45:hits.append({"pos":pos,"age":0.0})

func confirm(pos,combo):
	# A compact reward echo distinguishes a destroyed organism from a hit spark.
	if confirms.size()<18:confirms.append({"pos":pos,"combo":combo,"age":0.0})

func explode(pos,amount):
	var size=2 if amount>=80 else (1 if amount>=28 else 0)
	if blasts.size()<24:blasts.append({"pos":pos,"size":size,"age":0.0,"life":[.7,1.1,2.7][size]})

func sky_corridor(g, travel: float):
	var separation := smoothstep(0.0, 400.0, travel)
	for i in range(45):
		var shade := Color("222c5c").lerp(Color("766685"), smoothstep(0.0, 1.0, i / 44.0))
		g.draw_rect(Rect2(0,i*8,640,8),shade)
	# Low contrast, tiered arc for a dawn sun; no overlay on the action.
	var sun := Vector2(480-floorf(travel*.017),109)
	for i in range(21):
		var half_width := floorf(sqrt(maxf(0.0,42.0*42.0-pow(i*4-40,2))))
		g.draw_rect(Rect2(sun.x-half_width,sun.y+i*4-40,half_width*2,4),Color("c89b8a",.35-i*.011))
	sky_bank(g,SKY_FAR, travel*.12-90.0, floorf(52.0-28.0*separation))
	sky_bank(g,SKY_NEAR, travel*.32+43.0, floorf(52.0+45.0*separation))
	for i in range(2):
		var x := floorf(fposmod(595.0+i*552.0-travel*.78,1104.0))-456.0
		g.draw_texture_rect(SKY_BRIDGE,Rect2(x,105+i*74,456,186),false,Color(1,1,1,.64))

func sky_bank(g, texture: Texture2D, phase: float, y: float):
	var x := -floorf(fposmod(phase,800.0))
	g.draw_texture_rect(texture,Rect2(x,y,800,352),false)
	g.draw_texture_rect(texture,Rect2(x+800,y,800,352),false)

func background(g, scroll_offset: float = 0.0, scenery_only: bool = false):
	var travel := float(g.travel) + scroll_offset
	# Stage 4 swaps only the scenery; hazardous terrain is drawn below for both.
	if g.bio_route and g.current_stage == 4 and g.mode in ["play","pause","clear","over"]:
		sky_corridor(g, travel)
	else:
		g.draw_rect(Rect2(0,0,640,360),Color("080d21"))
		g.draw_texture(cosmos,Vector2(-36-floor(sin(travel*.0006)*24),-36),Color(.63,.65,.78,1))
		if g.bio_route and g.current_stage == 1 and g.mode != "menu" and (scenery_only or not g.vertical.active):
			if red_echo_panorama:
				var drift := floorf(sin(travel * .0009) * 19.0)
				g.draw_texture_rect(red_echo_panorama, Rect2(drift - 38, 40, 716, 172), false, Color(1, .77, .83, .81), false)
			red_echo_roots(g,travel)
		else:
			for i in range(5):
				var x=fposmod(i*193-travel*.11,960)-160
				var points=PackedVector2Array()
				for j in range(13):points.append(Vector2(x+j*8,110+(i*67)%150+sin(j*.19+i)*36+sin(g.clock*.6+i)*3))
				g.draw_polyline(points,Color(.3,.18,.32,.34),5)
				g.draw_polyline(points,Color(.54,.3,.37,.25),1)
		for i in range(24):
			var x=fposmod(i*139-travel*.25,700)-30
			var y=fposmod(i*47+(g.clock*11 if g.vertical.active else sin(g.clock*.6+i)*5),290)+40
			g.draw_line(Vector2(x,y),Vector2(x+2,y-1),Color(.6,.43,.49,.35))
	if scenery_only or g.mode=="menu":return
	if g.vertical.active:
		for side in [0,1]:
			for j in range(7):
				var y=fposmod(j*67+g.vertical.age*46,470)-65
				g.draw_texture_rect(creatures[3],Rect2(-18 if side==0 else 612,y,48,60),false,Color(.28,.32,.45,1))
	elif travel>=500:
		# Keep a smooth four-pixel contour, then lay the expensive texture in broader
		# bands behind it. This retains the breathing cave silhouette at 640x360.
		var ceiling_edge=PackedVector2Array()
		var floor_edge=PackedVector2Array()
		for x in range(0,641,4):
			var top=g.bio.ceiling(x,travel,g.clock)
			var bottom=g.bio.floor_y(x,travel,g.clock)
			ceiling_edge.append(Vector2(x,top-2))
			floor_edge.append(Vector2(x,bottom+1))
		for x in range(0,640,8):
			var top=g.bio.ceiling(x,travel,g.clock)
			var bottom=g.bio.floor_y(x,travel,g.clock)
			g.draw_texture_rect_region(cosmos,Rect2(x,36,8,maxf(0,top-36)),Rect2(fposmod(x+travel*.4,760),0,8,70),Color(.65,.55,.65,1))
			g.draw_texture_rect_region(cosmos,Rect2(x,bottom,8,337-bottom),Rect2(fposmod(x+travel*.4,760),345,8,80),Color(.65,.55,.65,1))
		g.draw_polyline(ceiling_edge,Color("a46b76"),3)
		g.draw_polyline(floor_edge,Color("b17c83"),2)

func hull_for(character: int, rotation: float) -> AtlasTexture:
	var hulls := vertical_hulls if not is_zero_approx(rotation) else horizontal_hulls
	return hulls[clampi(character,0,2)]

func bank_frame_for(character: int, rotation: float, value: float) -> Texture2D:
	var bank := PilotBank.pose(value)
	if bank==0 or bank_frames.size()!=6: return null
	var view := 0 if is_zero_approx(rotation) else 3
	return bank_frames[view+clampi(character,0,2)].get(bank,null) as Texture2D

func ship(g,p,index,rotation=0.0,scale_factor=1.0):
	var character := int(p.get("character",index))
	var hull := hull_for(character,rotation)
	var size := PilotBank.hull_size(hull)
	var tint: Color = g.COLORS[p.color]
	var in_flight: bool = g.mode in ["play","pause","clear","over"]
	var flashing: bool = p.get("inv",0)>0 and int(g.clock*12)%2==0
	var modulation := Color(1,1,1,.66) if flashing else Color.WHITE
	g.draw_set_transform(p.pos.round(),rotation,Vector2.ONE*scale_factor)
	if in_flight:
		var motion: Vector2 = p.get("motion",Vector2.ZERO)
		var length := 6.0 + floorf(fposmod(g.clock*28.0,3.0))*2.0 + maxf(0.0,motion.rotated(-rotation).x)*6.0
		var nozzle := Vector2(-size.x*.46,0)
		g.draw_colored_polygon(PackedVector2Array([nozzle+Vector2(0,-3),nozzle-Vector2(length,0),nozzle+Vector2(0,3)]),Color(tint,.68*modulation.a))
		g.draw_line(nozzle,nozzle-Vector2(length*.62,0),Color("fff3d5",modulation.a),1)
	var frame := bank_frame_for(character,rotation,float(p.get("bank",0.0))) if in_flight else null
	var origin := (-size*.5).floor()
	if frame:
		g.draw_texture(frame,origin-Vector2(PilotBank.PAD),modulation)
	else:
		g.draw_texture_rect(hull,Rect2(origin,size),false,modulation,false)
	if in_flight:
		if p.get("cool",0)>.085:
			g.draw_line(Vector2(26,0),Vector2(33,0),Color("fffbe7"),1)
		if character==0 and fposmod(g.elapsed,8)<1.5:
			g.draw_arc(Vector2(-7,0),17+sin(g.clock*18)*2,PI*.65,PI*1.35,12,Color(tint,.6),1)
		elif character==1:
			for j in range(1+g.Abilities.level(p)):
				g.draw_line(Vector2(10+j*4,-10),Vector2(12+j*4,-10),tint,1)
		elif character==2 and p.get("digest",0)>0:
			for j in range(6):
				var a=g.clock*5+j*TAU/6
				g.draw_line(Vector2.from_angle(a)*20,Vector2.from_angle(a+.2)*13,Color("ffe0a2"),2)
		# The original collision indicator stays on the simulation's position.
		g.draw_arc(Vector2.ZERO,8,0,TAU,20,Color(.8,.95,1,.4),1)
		g.draw_rect(Rect2(-1,-1,2,2),Color.WHITE)
	g.draw_set_transform(Vector2.ZERO)
	if in_flight and scale_factor==1:
		g.text_at(str(index+1),p.pos+Vector2(-3,-24),g.COLORS[index])

func enemy_texture(technique: String) -> Texture2D:
	return creatures[1 if technique in ["fan","orbit"] else 0] if creatures.size()>=2 else null

func enemy(g,e):
	var technique=e.get("technique","")
	var tex=enemy_texture(technique)
	var opening=clampf((.65-e.cool)/.65,0,1)
	# A short, exact firing lane tells the player where this organism's next
	# pattern will travel. It uses the same target and angle rules as game.gd,
	# including the deliberately narrow fan gap; this is a readability aid, not
	# an extra attack or a damage change.
	if opening>.08 and not g.players.is_empty():
		var target=g.players[g.wave_id%g.players.size()].pos
		var offsets=[-.2,0,.2] if technique=="fan" else ([0] if technique=="dive" else [-.11,.11])
		var telegraph_color={"fan":Color("ffbd78"),"weave":Color("cfa2ff"),"dive":Color("ff8f88"),"orbit":Color("9ee7ef")}.get(technique,Color("ffe2a3"))
		var lane_length=18+opening*48
		for offset in offsets:
			var lane=(target-e.pos).normalized().rotated(offset)
			g.draw_line(e.pos+lane*8,e.pos+lane*lane_length,Color(telegraph_color,.13+opening*.48),1)
		if technique=="dive" and opening>.46:
			# P02: for the final 0.35s the needle line is shown as one long
			# white aim line - the burst that follows is locked to it.
			var aim=(target-e.pos).normalized()
			g.draw_line(e.pos+aim*10,e.pos+aim*210,Color(1,1,1,.45+.3*sin(g.clock*22.0)),1)
		if opening>.54:g.draw_arc(e.pos,10+opening*7,0,TAU,18,Color(telegraph_color,.35+opening*.4),1)
	# Bank into the vertical movement like a flying creature leaning into its
	# curve. The old position-coupled wobble (tilt + 5Hz squash pulse) made
	# every enemy tremble constantly; banking is smooth and purposeful.
	var bank=clampf((e.pos.y-e.get("prev_y",e.pos.y))*.22,-.35,.35)
	var tilt=(PI/2 if g.vertical.active else 0.0)+bank
	g.draw_set_transform(e.pos.round(),tilt,Vector2(1,1+sin(e.get("age",0.0)*1.3+e.get("phase",0.0))*.01))
	g.draw_texture(tex,-tex.get_size()*.5,Color(1,.7,.65) if e.get("flash",0)>0 else Color.WHITE)
	if opening>0:g.draw_arc(Vector2(-tex.get_width()*.31,0),4+opening*7,PI*.55,PI*1.45,12,Color("fff0b7"),1)
	if technique=="weave":g.draw_arc(Vector2(3,0),12,-PI*.6,PI*.6,10,Color("e6b6a0"),1)
	elif technique=="orbit":g.draw_arc(Vector2.ZERO,15,0,TAU,12,Color("b8d7dd"),1)
	g.draw_set_transform(Vector2.ZERO)
	if e.hp<=3 and g.players.any(func(p):return p.character==2 and p.down==0 and p.pos.distance_to(e.pos)<85):
		g.draw_arc(e.pos,27,PI*.65,PI*1.35,10,Color("d4b576"),1)

func projectile(g,b,hostile=false):
	g.draw_set_transform(b.pos.round(),b.get("vel",Vector2.RIGHT).angle())
	if hostile:
		var kind=str(b.get("kind","petal"))
		if kind=="garden_petal":
			var petal := PackedVector2Array([Vector2(-6,0),Vector2(0,-3),Vector2(6,0),Vector2(0,3)])
			g.draw_colored_polygon(petal,Color("ffd0e6"))
			g.draw_polyline(PackedVector2Array([Vector2(-5,0),Vector2(0,-3),Vector2(6,0)]),Color("fff2e6"),1)
			g.draw_line(Vector2(-3,0),Vector2(3,0),Color("ac5687"),1)
			g.draw_set_transform(Vector2.ZERO)
			return
		var tex: Texture2D = g.bullet_enemy_tex
		if kind=="needle": tex=g.bullet_needle_tex
		elif kind=="eye": tex=g.bullet_eye_tex
		elif kind=="ring": tex=g.bullet_ring_tex
		if tex != null:
			if kind=="ring":
				# Ring bullets carry the P05 pattern; draw them larger so the
				# expanding wheel reads at a glance.
				g.draw_texture_rect(tex, Rect2(-10, -10, 20, 20), false, Color.WHITE, false)
			else:
				g.draw_texture(tex, -tex.get_size() / 2)
		elif kind=="needle":
			g.draw_line(Vector2(-9,0),Vector2(7,0),Color("dfe9f2"),2)
			g.draw_line(Vector2(-9,0),Vector2(7,0),Color("fff8d8"),1)
		elif kind=="eye":
			g.draw_circle(Vector2.ZERO,b.r+1,Color("111026"))
			g.draw_circle(Vector2.ZERO,b.r,Color("c61e34"))
			g.draw_circle(Vector2(1,0),2,Color("fff4ee"))
		elif kind=="ring":
			g.draw_arc(Vector2.ZERO,b.r+2,0,TAU,12,Color("e22a52"),2)
			g.draw_circle(Vector2.ZERO,1.5,Color("ffd678"))
		else:
			g.draw_line(Vector2(-b.r-5,0),Vector2(-b.r,0),Color("ae4c55"),2)
			g.draw_circle(Vector2.ZERO,b.r+1,Color("111026"))
			g.draw_circle(Vector2.ZERO,b.r,Color("ffbd78"))
			g.draw_circle(Vector2(1,0),maxf(1,b.r-2),Color("fff8d8"))
	else:
		var col=g.COLORS[b.color]
		var p=g.players[b.owner]
		if p.character==1:
			g.draw_line(Vector2(-13,0),Vector2(6,0),Color(col,.35),5)
			g.draw_line(Vector2(-10,0),Vector2(6,0),col,2)
			g.draw_line(Vector2(-4,0),Vector2(5,0),Color("fff8d7"),1)
		elif g.bullet_player_tex != null:
			g.draw_texture(g.bullet_player_tex, -g.bullet_player_tex.get_size() / 2, col)
		elif p.character==2 and p.learned!="none":
			g.draw_arc(Vector2(-3,0),4,-PI*.7,PI*.7,8,col,2)
			g.draw_line(Vector2(-4,0),Vector2(5,0),Color("fff8d7"),1)
		else:
			g.draw_colored_polygon(PackedVector2Array([Vector2(-12,0),Vector2(-2,-3),Vector2(7,0),Vector2(-2,3)]),Color(col,.7))
			g.draw_line(Vector2(-4,0),Vector2(5,0),Color("fff8d7"),1)
	g.draw_set_transform(Vector2.ZERO)

func boss(g):
	var p=g.boss.pos
	var anticipation=clampf((.65-g.boss.cool)/.65,0,1)
	# Show the actual fan lanes shortly before release.  This is intentionally
	# drawn from the same formula as update_boss(), so the warning teaches the
	# safe gaps instead of adding another, misleading visual pattern.
	if anticipation>.08:
		var phase=1 if not g.bio_route or not g.bio.exposed() else (3 if g.boss.hp<g.boss.max*.5 else 2)
		var muzzle=p+Vector2(-35,0)
		var alpha=.10+anticipation*.42
		if phase>=2 and (g.boss.volleys+1)%4==0:
			# P05: the next volley is a ring expansion, not a fan - warn with a
			# growing crimson circle instead of fan lanes.
			g.draw_arc(p,20+anticipation*26,0,TAU,36,Color(1,.36,.44,alpha+.15),2)
			g.draw_arc(p,12+anticipation*14,0,TAU,28,Color(1,.72,.6,alpha),1)
		else:
			# P01: fan lanes use the exact update_boss formula, fan_bonus incl.
			var fan=(7 if phase==3 else 5)+(int(g.stage_def()["fan_bonus"]) if phase>=2 else 0)
			for j in range(fan):
				var angle=PI+(j-(fan-1)*.5)*.24+sin(g.boss.age)*.15
				var lane=Vector2.from_angle(angle)
				g.draw_line(muzzle+lane*8,muzzle+lane*(34+anticipation*58),Color(1,.58,.46,alpha),1)
			if anticipation>.55:
				g.draw_arc(muzzle,8+anticipation*8,0,TAU,20,Color(1,.82,.57,alpha),1)
	if int(g.boss.get("rings",0))>0:
		# A ring sequence is live: keep a pulsing halo on the boss.
		g.draw_arc(p,30+sin(g.clock*9.0)*3,0,TAU,36,Color(1,.4,.48,.5),2)
	for side in [-1,1]:
		var pts=PackedVector2Array()
		for j in range(12):pts.append(p+Vector2(55-j*9,side*(38+sin(j*.24+g.clock*1.8)*13+anticipation*j*1.3)))
		g.draw_polyline(pts,Color("301d34"),9)
		g.draw_polyline(pts,Color("a65a70"),3)
		g.draw_polyline(pts,Color("ecc2a2"),1)
	g.draw_texture_rect(creatures[2],Rect2(p+Vector2(-40,-77),Vector2(164,154+sin(g.clock*2.8)*3)),false,Color(1,.7,.7) if g.boss.flash>0 else Color.WHITE)
	var core=g.COLORS[g.boss.color] if g.bio.exposed() else Color("542d48")
	g.draw_circle(p,18,Color("0b1023"))
	g.draw_arc(p,18,0,TAU,28,Color("c28d78"),2)
	g.draw_circle(p,12+sin(g.clock*2.8),core)
	if g.bio.exposed():g.draw_arc(p,15+anticipation*4,0,TAU,24,Color("fff5c7"),1)
	for i in range(g.bio.armor.size()):
		var a=g.bio.part_pos(g,i)
		if g.bio.armor[i]>0:
			g.draw_texture(creatures[3],a-Vector2(27,27))
			if anticipation>0:g.draw_arc(a,24,0,TAU,24,Color("ffca83"),1)
		else:g.draw_line(a+Vector2(-14,-9),a+Vector2(13,8),Color("a44257"),4)
	# The encounter objective is a readable foreground card, not a floating label
	# lost against the organic hull. The coloured key repeats the attack language.
	g.draw_rect(Rect2(404,50,224,25),Color("100f25",.92))
	g.draw_rect(Rect2(404,50,224,25),Color(core,.85),false,1)
	g.draw_rect(Rect2(409,55,3,15),core)
	g.japanese("外殻を破壊" if not g.bio.exposed() else "コア露出 / 同じ色で撃つ",Vector2(417,61),10,Color("f5dfc8"))
	g.draw_rect(Rect2(417,67,201,3),Color("392438"))
	g.draw_rect(Rect2(417,67,201*maxf(0,g.boss.hp)/g.boss.max,3),core)
	if anticipation>.42:
		g.japanese("扇弾 接近",Vector2(557,84),9,Color("ffd29a"))

func effects(g):
	for pl in pillars:
		# V15 pickup pillar: a coloured beam shoots up from the collection point.
		var k = pl.age / .45
		var col = Color(1, .45, .55) if pl.kind == 0 else Color(.45, .8, 1)
		var hgt = 42.0 * (1 - k * .25)
		for w in range(3):
			var width = [11, 6, 3][w]
			g.draw_rect(Rect2(pl.pos + Vector2(-width / 2.0, -hgt), Vector2(width, hgt)), Color(col, [.10, .22, .45][w] * (1 - k)))
		g.draw_arc(pl.pos, 5 + k * 9, 0, TAU, 20, Color(col, .7 * (1 - k)), 1)
	for h in hits:
		if g.fx_spark_tex != null:
			# V02 hit spark: a four-point star that pops and fades in 0.16s.
			var k = h.age / .16
			g.draw_set_transform(h.pos, h.age * 2.2, Vector2.ONE * (0.7 + k * 0.9))
			g.draw_texture(g.fx_spark_tex, -g.fx_spark_tex.get_size() / 2, Color(1, 1, 1, 1 - k))
			g.draw_set_transform(Vector2.ZERO)
		else:
			for i in range(5):
				var d=Vector2.from_angle(i*TAU/5)
				g.draw_line(h.pos+d*(3+h.age*20),h.pos+d*(6+h.age*60),Color(1,.84,.64,1-h.age/.16),1)
	for e in blasts:
		var t=e.age
		var radius=[13,25,55][e.size]
		if t<.075:g.draw_circle(e.pos,radius*(1+t*9),Color(1,.96,.8,flash_level))
		for i in range(8+e.size*5):
			var d=Vector2.from_angle(i*2.399)
			var pos=e.pos+d*(12+t*(35+i%4*11))
			if t<.7+e.size*.25:g.draw_line(pos,pos+d*(3+i%4),Color("d4b398"),2)
			var age=t-.035-i%5*.027
			if age>0 and age<.45+e.size*.2:
				var r=maxf(0,(1-age/(.45+e.size*.2))*(radius*.35)+sin(age*9)*3)
				var center=e.pos+d*(radius*.55+age*13)
				if g.fx_petal_tex != null:
					# V01 sange: crimson petals scatter and spin instead of blobs.
					# Petal size/alpha follow the petal's own age, not the old blob
					# radius: tied to r they shrank to ~3px and vanished mid-burst.
					var fade = clampf(1.3 - age / (.45 + e.size * .2), 0.0, 1.0)
					g.draw_set_transform(center, i * 2.399 + age * 5.0, Vector2.ONE * clampf(1.9 - age * 1.1, 1.0, 1.9))
					g.draw_texture(g.fx_petal_tex, -g.fx_petal_tex.get_size() / 2, Color(1, 1, 1, fade))
					g.draw_set_transform(Vector2.ZERO)
				else:
					g.draw_circle(center,r,Color("77344a"))
					g.draw_circle(center-Vector2(1,1),r*.65,Color("ec9566"))
					if age<.15:g.draw_circle(center-Vector2(1,1),r*.35,Color("fff0b1"))
		if t>.15:g.draw_arc(e.pos,radius+t*45,0,TAU,40,Color(.85,.45,.38,maxf(0,.5-t*.45)),1)
	for c in confirms:
		var t=c.age
		var alpha=maxf(0,1-t/.62)
		var pos=c.pos+Vector2(0,-10-t*26)
		for i in range(4):
			var d=Vector2.from_angle(i*TAU/4+PI*.25)
			g.draw_line(pos+d*(3+t*10),pos+d*(7+t*20),Color(1,.82,.52,alpha),1)
		g.text_at("+"+str(100*c.combo),pos+Vector2(-8,-8),Color(1,.94,.72,alpha))

func draw(g):
	var ocean: bool = g.has_ocean_route() and g.mode in ["play","pause","clear","over"]
	var garden: bool = g.has_garden_route() and g.mode in ["play","pause","clear","over"]
	if ocean: g.vertical.draw(g)
	elif garden: g.garden.draw(g,garden_panorama)
	else: background(g)
	if garden: g.garden.draw_guardian(g)
	if g.mode=="controls":g.draw_controls();return
	if g.mode=="menu":g.draw_menu();return
	if g.mode=="select":g.draw_select_screen();return
	if g.gate>0:g.draw_gate()
	for o in g.bio.organs:
		g.draw_texture(creatures[3],o.pos-Vector2(27,27))
		if o.cool<.6:g.draw_arc(o.pos,25,0,TAU,24,Color("ffd0a0"),1)
	for e in g.enemies:
		if ocean: g.vertical.draw_enemy(g,e)
		else: enemy(g,e)
	for b in g.bullets:projectile(g,b)
	for b in g.shots:projectile(g,b,true)
	for item in g.pickups:
		var item_tex = g.item_hp_tex if item.kind==0 else g.item_energy_tex
		if item_tex != null:
			g.draw_texture(item_tex, item.pos - item_tex.get_size() / 2)
		else:
			g.draw_arc(item.pos,7,0,TAU,12,g.COLORS[item.kind*2],1)
			g.text_at("+" if item.kind==0 else "E",item.pos-Vector2(2,3))
	if not g.boss.is_empty():boss(g)
	for i in range(g.players.size()):
		var p=g.players[i]
		if p.down>0:
			# The art-v09 path owns the production HUD: mirror the base renderer's
			# rescue signal here so a busy biological scene still reads at a glance.
			g.draw_arc(p.pos,20+sin(g.clock*6.0)*2,0,TAU,16,Color(g.COLORS[i].r,g.COLORS[i].g,g.COLORS[i].b,.42),1)
			g.draw_arc(p.pos,9,0,TAU,16,g.COLORS[i],2)
			# Keep the pod label below the craft: the opening title occupies the upper
			# left lane and must never hide a co-op rescue callout.
			g.draw_rect(Rect2(p.pos+Vector2(-19,16),Vector2(38,10)),Color("10152a",.9))
			g.draw_rect(Rect2(p.pos+Vector2(-19,16),Vector2(38,10)),Color(g.COLORS[i],.75),false,1)
			g.text_at("SOS",p.pos+Vector2(-8,18),g.COLORS[i])
			var rescue_ratio=clampf(p.rescue/1.5,0.0,1.0)
			g.draw_rect(Rect2(p.pos+Vector2(-12,12),Vector2(24,3)),Color("18233c"))
			g.draw_rect(Rect2(p.pos+Vector2(-12,12),Vector2(24*rescue_ratio,3)),Color.WHITE)
			if rescue_ratio>0:
				g.draw_rect(Rect2(p.pos+Vector2(-18,28),Vector2(36,8)),Color("10152a",.88))
				g.text_at("LINK %02d"%int(rescue_ratio*100),p.pos+Vector2(-16,30),Color("fff1c9"))
				for rescuer in g.players:
					if rescuer.down==0 and rescuer.pos.distance_to(p.pos)<55:
						g.draw_line(rescuer.pos,p.pos,Color(g.COLORS[rescuer.color].r,g.COLORS[rescuer.color].g,g.COLORS[rescuer.color].b,.72),1.5,true)
				g.draw_arc(p.pos,15+rescue_ratio*12,0,TAU,16,Color(1,1,1,.7),1)
		else:ship(g,p,i,-PI/2 if g.vertical.active else 0)
		if p.burst>0:g.draw_arc(p.pos,(.55-p.burst)*650,0,TAU,48,g.COLORS[p.color],2)
	effects(g)
	hud(g)
	if ocean: g.vertical.draw_overlay(g)
	if garden: g.garden.draw_overlay(g)
	if not ocean and g.vertical.active and (g.vertical.age<2 or g.vertical.age>g.vertical.duration-2):
		g.japanese("進路転換：上へ射撃" if g.vertical.age<2 else "進路転換：右へ射撃",Vector2(217,177),17,Color("f1dfbe"))
	if g.slice_mode and g.elapsed<4 and g.boss.is_empty() and not g.vertical.active:
		g.draw_rect(Rect2(18,54,132,24),Color("0a101f",.92))
		g.draw_rect(Rect2(18,54,2,24),Color("d3757c"))
		g.japanese("01   赤い残響",Vector2(27,71),15,Color("f0ddd0"))
	if g.mode=="pause":
		g.draw_rect(Rect2(0,100,640,150),Color(0,.02,.06,.9))
		g.centered("PAUSED / START TO RESUME",160,g.WHITE,2)
		g.japanese("F10 振動調整 / F12 閃光調整 / Q タイトル",Vector2(160,210),12)
	elif g.mode in ["clear","over"]:g.draw_result()

func hud(g):
	# The play HUD uses the same framed, warm-metal language as the sortie card:
	# pilots read left-to-right, while score and reserves are deliberately isolated.
	g.draw_rect(Rect2(0,0,640,47),Color("070d1d"))
	g.draw_rect(Rect2(7,4,626,39),Color("0e1930"))
	g.draw_rect(Rect2(7,4,626,39),Color("6d576b"),false,1)
	g.draw_line(Vector2(12,45),Vector2(628,45),Color("b08075"),1)
	for i in range(g.count):
		var p=g.players[i]
		var x=12+i*155
		g.draw_rect(Rect2(x,7,148,33),Color("111d35"))
		g.draw_rect(Rect2(x,7,148,33),Color(g.COLORS[i],.72),false,1)
		g.draw_rect(Rect2(x,7,3,33),g.COLORS[i])
		g.text_at("P"+str(i+1),Vector2(x+9,12),g.COLORS[i])
		g.japanese(g.PILOT_NAMES[p.character],Vector2(x+31,19),12,Color("f1e3d2"))
		g.japanese("HULL",Vector2(x+9,34),8,Color("9f9bb0"))
		for j in range(4):g.draw_rect(Rect2(x+38+j*8,29,5,4),g.COLORS[i] if j<p.hp else Color("34364c"))
		g.draw_rect(Rect2(x+75,29,42,4),Color("34364c"))
		g.draw_rect(Rect2(x+75,29,p.charge*.42,4),g.COLORS[i])
		g.draw_circle(Vector2(x+126,31),3,g.COLORS[p.color])
		if p.charge>=100:
			g.text_at("B",Vector2(x+136,27),Color("fff2cb"))
		else:
			g.japanese(g.Abilities.label(p,g.elapsed),Vector2(x+75,40),8,Color("b6a9b6"))
	# Score card stays static even when player cards change between 1–3P.
	g.draw_rect(Rect2(480,7,148,33),Color("17162a"))
	g.draw_rect(Rect2(480,7,148,33),Color("8b6971"),false,1)
	g.japanese("SCORE",Vector2(490,18),9,Color("aa9eaa"))
	g.text_at("%07d"%g.score,Vector2(544,13),Color("fff0d3"))
	g.japanese("予備機",Vector2(490,35),10,Color("b8aab1"))
	g.text_at("x"+str(g.reserves),Vector2(548,30),Color("f5c777"))
	g.draw_rect(Rect2(0,337,640,23),Color("070d1d"))
	g.draw_rect(Rect2(8,340,624,16),Color("0e1930"))
	g.draw_rect(Rect2(8,340,624,16),Color("594d62"),false,1)
	var stage_label: String = "RED ECHO // 第1境界・生体宙域" if g.current_stage==1 else "%02d   %s" % [g.current_stage,g.briefing_progress.stage_name(g.current_stage)]
	g.japanese(stage_label,Vector2(16,352),10,Color("e1c6bd"))
	g.draw_rect(Rect2(286,346,150,3),Color("34364c"))
	g.draw_rect(Rect2(286,346,minf(150,g.travel/4800.0*150),3),Color("d57b73"))
	g.japanese("X 色  /  B 固有技  /  START 停止",Vector2(454,352),9,Color("aaa2b5"))
