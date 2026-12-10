extends RefCounted

# D03_001, exact from N-003「帰らない庭の花」at 366653c16b58177d88d69a122d98b4d2cae90402.
const LINE_ID := "D03_001"
const SPEAKER := "クゥ"
const LINE := "待って。花壇の中央を飛ばないで"
const WARN_AT := 1.35
const END_AT := 8.0
# D03_007: the unidentified recording from the N-003 draft.
const RECORDING_ID := "D03_007"
const RECORDING := "急ぐときほど、帰る道を残せ"
const HATCH_AT := 5.38
const RECORDING_AT := 5.90
const STAND_END := 10.20
const SEAT_AT := [6.38, 6.70, 7.02]
const VOLLEYS := [3.30, 4.06, 4.82]
const FAN_ANGLES := [-.21,-.105,0.0,.105,.21]
const BED_Y := 187.0
const PETAL := "garden_petal"
const GUARDIAN_ART = preload("res://art/active/stage03/hanamori.png")
const ROOT_TRUNK = preload("res://art/active/stage03/roots/trunk.png")
const ROOT_CABLES = preload("res://art/active/stage03/roots/cable_roots.png")
const ROOT_GEAR = preload("res://art/active/stage03/roots/gear.png")
const TEAL := Color("a6e8ce")
const GOLD := Color("ffda9e")
var fired := 0

func reset():
	fired = 0

func speaking(time: float) -> bool:
	return time >= WARN_AT and time < RECORDING_AT

func recording(time: float) -> bool:
	return time >= RECORDING_AT and time < END_AT

func stand_lift(time: float) -> float:
	return smoothstep(HATCH_AT+.32,7.18,time)

func lit_seats(time: float) -> int:
	var lit := 0
	for ignition in SEAT_AT:
		if time >= ignition: lit+=1
	return lit

func stand_visible(time: float) -> bool:
	return time >= HATCH_AT and time < STAND_END

func guardian(time: float) -> Vector2:
	return Vector2(lerpf(662,524,smoothstep(.6,2.6,time))-maxf(0,time-5.5)*52,BED_Y)

func update(g):
	while fired<VOLLEYS.size() and g.elapsed>=VOLLEYS[fired]:
		var origin := guardian(VOLLEYS[fired])-Vector2(17,0)
		for angle in FAN_ANGLES:
			var velocity := Vector2.LEFT.rotated(angle)*(111+fired*9)
			g.shots.append({"pos":origin,"vel":velocity,"r":4,"kind":PETAL})
		fired+=1
		g.sfx("shot")

func bake(source: Texture2D) -> Texture2D:
	if source==null: return null
	var full := source.get_image()
	var rect := Rect2i(184,240,634,112)
	if full==null or not Rect2i(Vector2i.ZERO,full.get_size()).encloses(rect): return null
	var crop := full.get_region(rect)
	crop.convert(Image.FORMAT_RGBA8)
	for y in range(crop.get_height()):
		var fade := smoothstep(0,14,y)*(1-smoothstep(96,111,y))
		for x in range(crop.get_width()):
			var c := crop.get_pixel(x,y)
			c.a *= fade
			crop.set_pixel(x,y,c)
	return ImageTexture.create_from_image(crop)

func draw_gear(g, p: Vector2, radius: float, angle: float, tint: Color):
	g.draw_arc(p,radius,angle+.20,angle+TAU-.12,28,tint,2)
	g.draw_arc(p,radius*.60,angle,angle+TAU,16,tint,1)
	for i in range(10):
		var dir := Vector2.from_angle(angle+i*TAU/10)
		g.draw_line(p+dir*radius,p+dir*(radius+4),tint,3)

func draw_bed(g, p: Vector2, idx: int, t: float):
	# Iron channel, flower silhouettes and their metal nameplates. The palette
	# is cooler and darker than the live petal bullets.
	var edge := PackedVector2Array([p+Vector2(-12,9),p+Vector2(3,0),p+Vector2(80,0),p+Vector2(68,9)])
	g.draw_colored_polygon(edge,Color("142e35",.88))
	g.draw_rect(Rect2(p+Vector2(-11,9),Vector2(80,6)),Color("101f2b",.95))
	g.draw_polyline(edge,Color("4d6b6b",.78),1)
	g.draw_line(p+Vector2(-7,12),p+Vector2(64,12),Color("345655",.8),1)
	for j in range(4):
		var base := p+Vector2(5+j*17,3)
		var h := 7+(j*7+idx*5)%7
		var bloom := base-Vector2(roundf(2+sin(t*1.5+idx+j)*2),h)
		g.draw_line(base,bloom,Color("619180",.92),1)
		g.draw_rect(Rect2(base+Vector2(-4,-4),Vector2(5,2)),Color("4d776b"))
		g.draw_rect(Rect2(base+Vector2(1,-7),Vector2(4,2)),Color("6d927c"))
		var petal := Color("ad71a2") if (idx+j)%3==0 else Color("875c89")
		g.draw_rect(Rect2(bloom+Vector2(-3,-1),Vector2(7,2)),petal)
		g.draw_rect(Rect2(bloom+Vector2(-1,-3),Vector2(3,6)),petal)
		g.draw_rect(Rect2(bloom,Vector2(1,1)),Color("cea393"))
		if j%2==0:
			g.draw_rect(Rect2(base+Vector2(5,-3),Vector2(4,4)),Color("83928c",.7))
			g.draw_rect(Rect2(base+Vector2(6,-2),Vector2(2,1)),Color("344b51",.9))

# Draw in the background, before the foreground flowerbeds, players, and
# shots. The machinery changes no physics and cannot stop or hit a ship.
func stand_shape(g, origin: Vector2, scale_px: float, pts: Array, tint: Color):
	var poly := PackedVector2Array()
	for point in pts:
		poly.append((origin+point*scale_px).round())
	g.draw_colored_polygon(poly,tint)

func panel(g, origin: Vector2, size_factor: float, r: Rect2, tint: Color):
	g.draw_rect(Rect2((origin+r.position*size_factor).round(),(r.size*size_factor).round()),tint)

func draw_stand(g, t: float):
	if not stand_visible(t): return
	var hatch := smoothstep(HATCH_AT,HATCH_AT+.48,t)
	var lift := stand_lift(t)
	var exit := smoothstep(8.20,STAND_END,t)
	var p := Vector2(487-111*lift-555*exit,233+4*lift).round()
	var k := lerpf(.67,1.12,lift)
	stand_shape(g,p,k,[Vector2(-81,9),Vector2(-53,-15),Vector2(81,-15),Vector2(56,9)],Color("141b29"))
	stand_shape(g,p,k,[Vector2(-74,5),Vector2(-53,-11),Vector2(72,-11),Vector2(54,5)],Color("080e19"))
	for dir in [-1.0,1.0]:
		var cover := p+Vector2(dir*hatch*29,0)*k
		panel(g,cover,k,Rect2(-26 if dir<0 else 0,-5,26,6),Color("3e515a"))
		panel(g,cover,k,Rect2(-23 if dir<0 else 1,-5,22,1),Color("789185"))
	if lift<=0.0: return
	var deck := p-Vector2(0,roundf(52*lift))
	for x in [-41,-26,24,39]:
		var h := p.y-deck.y
		panel(g,deck,k,Rect2(x,3,5,maxf(0,h/k-2)),Color("30434e"))
		panel(g,deck,k,Rect2(x+1,4,1,maxf(0,h/k-3)),Color("67716e"))
	stand_shape(g,deck,k,[Vector2(-74,3),Vector2(-54,-18),Vector2(72,-18),Vector2(57,3)],Color("3d525c"))
	stand_shape(g,deck,k,[Vector2(-74,3),Vector2(57,3),Vector2(57,13),Vector2(-71,13)],Color("202d3b"))
	stand_shape(g,deck,k,[Vector2(57,3),Vector2(72,-18),Vector2(72,-9),Vector2(57,13)],Color("30404c"))
	panel(g,deck,k,Rect2(-70,3,126,1),Color("87a193"))
	panel(g,deck,k,Rect2(-69,11,123,1),Color("141d2d"))
	for j in range(12):
		panel(g,deck,k,Rect2(-64+j*10,7,4,2),Color("52676a") if j%3==0 else Color("33464e"))
	for i in range(3):
		var q := deck+Vector2((-45+i*41)*k,-7*k)
		var light := smoothstep(SEAT_AT[i],SEAT_AT[i]+.18,t)
		# Backrest, cushion, and a single warm indicator per seat.
		panel(g,q,k,Rect2(-7,-12,12,11),Color("252f41"))
		panel(g,q,k,Rect2(-5,-10,8,8),Color("4c696f").lerp(Color("ac916b"),light))
		panel(g,q,k,Rect2(-9,-2,18,6),Color("687577").lerp(Color("caa875"),light))
		panel(g,q,k,Rect2(-7,-1,12,1),Color("ece0a8",light*.8))
		panel(g,q,k,Rect2(-6,4,12,2),Color("263845"))
		if light>0 and exit<.35:
			for j in range(5):
				var scan_y := -17-fposmod((t-SEAT_AT[i])*18+j*5,24)
				panel(g,q,k,Rect2(-6+j%2,scan_y,11,1),Color("c1ecce",light*(1-exit)*(.07+j*.025)))
			panel(g,q,k,Rect2(8,-7,2,2),Color("f5dda1",light))
	for i in range(14):
		var tick := fposmod((t-HATCH_AT)*37+i*17,60)
		var dust := p+Vector2(-72+i*11+sin(i+tick*.06)*4,-tick*.58)
		panel(g,dust,1,Rect2(0,0,2,1),Color("9ac0aa",.18*hatch*(1-exit)*(1-tick/60)))

# Stage 3 scenery only. No entities or signals are written; replay
# naturally starts hidden because progress is derived from actual travel.
func root_progress(travel: float, stage_length: float, vertical_active: bool) -> float:
	if vertical_active or stage_length<=0: return 0.0
	return smoothstep(.887,.947,travel/stage_length)

func draw_late_roots(g, travel: float, t: float):
	var progress := root_progress(travel,g.stage_length(),g.vertical.active)
	if progress<=0.0: return
	var opacity := .85*smoothstep(0.0,.26,progress)
	if not g.boss.is_empty():
		opacity *= lerpf(1.0,.55,smoothstep(0.0,3.0,float(g.boss.get("age",0))))
	var anchor := Vector2(roundf(665-142*progress),277)
	var reach := lerpf(.28,1.28,progress)
	var coil := roundf(2.5*sin(t*1.4))*progress
	var cable_size := Vector2(roundf(186*reach),roundf(50*lerpf(.6,1,progress)))
	var cable_dest := Rect2((anchor-Vector2(cable_size.x-16,9-coil)).round(),cable_size)
	g.draw_texture_rect(ROOT_CABLES,cable_dest,false,Color(1,1,1,opacity*.89))
	g.draw_texture(ROOT_TRUNK,anchor-Vector2(78,170),Color(1,1,1,opacity))
	var sockets := [Vector2(-42,-104),Vector2(22,-121),Vector2(-6,-149)]
	for i in range(sockets.size()):
		var outward := float(i-1)
		var open_pos: Vector2 = (anchor+sockets[i]+Vector2(10,24)*(1-progress)*outward).round()
		var gear_scale := .6+progress*.32 if i==1 else .43+progress*.25
		g.draw_set_transform(open_pos,t*(.56 if i==1 else -.36)+i,Vector2.ONE*gear_scale)
		g.draw_texture(ROOT_GEAR,Vector2(-18,-18),Color(1,1,1,opacity*.91))
	g.draw_set_transform(Vector2.ZERO)

func draw(g, panorama: Texture2D):
	var t: float = g.elapsed
	var x_scroll: float = g.travel
	var emer := smoothstep(.4,2.8,t)
	for y in range(45,337,4):
		var dusk := Color("0c1430").lerp(Color("19333b"),smoothstep(45,330,y))
		g.draw_rect(Rect2(0,y,640,4),dusk.darkened(.28*(1-emer)))
	if panorama:
		var drift := roundf(sin(x_scroll*.0025)*37)
		g.draw_texture_rect(panorama,Rect2(-75+drift,80,795,238),false,Color(.66,.72,.77,.25+.31*emer))
	# Broken mechanical rafters against the dim greenhouse.
	for i in range(6):
		var x := roundf(fposmod(i*154-x_scroll*.20,920))-148
		var y := 96.0+float((i*37)%29)
		var col := Color("79a8b2",.28*emer)
		g.draw_polyline(PackedVector2Array([Vector2(x,305),Vector2(x+20,y+29),Vector2(x+74,y),Vector2(x+121,y+9)]),col,3)
		g.draw_polyline(PackedVector2Array([Vector2(x+9,304),Vector2(x+28,y+33),Vector2(x+75,y+8)]),Color("141f36",.75),4)
		draw_gear(g,Vector2(x+87,69+(i*29)%68),10+(i%3)*4,t*.18+i,Color("91aeb5",.30*emer))
	draw_late_roots(g,x_scroll,t)
	draw_stand(g,t)
	# Repeating thin flowerbeds travel faster than the skyline.
	for i in range(9):
		var x := roundf(fposmod(i*99-x_scroll*.67,891))-110
		var y := float([147,236,279][i%3])
		draw_bed(g,Vector2(x,y),i,t)
	# Existing collision contours are retained later and visibly marked.
	if g.travel>=500 and not g.vertical.active:
		for x in range(0,640,5):
			var top: float = g.bio.ceiling(x,g.travel,g.clock)
			var bottom: float = g.bio.floor_y(x,g.travel,g.clock)
			g.draw_rect(Rect2(x,45,5,maxf(0,top-45)),Color("253642"))
			g.draw_rect(Rect2(x,bottom,5,337-bottom),Color("253642"))
			g.draw_rect(Rect2(x,top-2,5,2),Color("729482"))
			g.draw_rect(Rect2(x,bottom,5,2),Color("729482"))
	if t<2.9:
		var gx := lerpf(432,-144,smoothstep(0,2.9,t))
		var glow := 1.0-smoothstep(1.7,2.9,t)
		g.draw_arc(Vector2(gx,180),120,PI,TAU,44,Color("285968",.94),13)
		g.draw_arc(Vector2(gx,180),115,PI,TAU,44,Color("77b5b6",.9),2)
		for dir in [-1,1]:
			var x: float = gx+dir*117
			g.draw_rect(Rect2(x-9,177,18,155),Color("285968",.95))
			g.draw_rect(Rect2(x-2,180,4,152),Color("76c5c0",.80))
		for i in range(15):
			var x := gx+float((i*53)%207)-104
			var y := fposmod(i*36+t*51,253)+70
			g.draw_rect(Rect2(x,y,8+i%5,2),Color("98d2db",glow*.47))

func draw_guardian(g):
	var t: float = g.elapsed
	if t<.82 or t>END_AT: return
	var p := guardian(t).round()
	var alpha := 1.0-smoothstep(6.4,END_AT,t)
	var frame := 0
	if fired<VOLLEYS.size() and VOLLEYS[fired]-t<.72 and VOLLEYS[fired]>t: frame = 1
	g.draw_texture_rect_region(GUARDIAN_ART,Rect2(p+Vector2(-39,-20),Vector2(56,40)),
		Rect2(frame*56,0,56,40),Color(1,1,1,alpha),false)
	if t>=WARN_AT and fired<VOLLEYS.size():
		var charge := smoothstep(VOLLEYS[fired]-.72,VOLLEYS[fired],t)
		if charge>0:
			var muzzle := p-Vector2(17,0)
			for a in FAN_ANGLES:
				g.draw_line(muzzle,muzzle+Vector2.LEFT.rotated(a)*97,Color("ffd29b",.15+charge*.29),1)
			g.draw_circle(muzzle,2+charge*4,GOLD)

func draw_overlay(g):
	g.draw_rect(Rect2(0,337,640,23),Color("091920"))
	g.draw_line(Vector2(0,337),Vector2(640,337),Color("4f8180"))
	if g.mode=="play" and (speaking(g.elapsed) or recording(g.elapsed)):
		var is_recording := recording(g.elapsed)
		g.draw_rect(Rect2(13,341,3,15),TEAL)
		g.japanese("記録" if is_recording else SPEAKER,Vector2(24,353),12,GOLD if is_recording else TEAL)
		g.japanese("「"+(RECORDING if is_recording else LINE)+"」",Vector2(76,353),13,Color("fbede3"))
		g.text_at("REC / 03" if is_recording else "COMMS / 03",Vector2(553,346),TEAL)
	else:
		g.japanese("03   孤独な庭",Vector2(16,352),11,TEAL)
		g.draw_rect(Rect2(265,346,165,4),Color("243c48"))
		g.draw_rect(Rect2(265,346,165*clampf(g.travel/g.stage_length(),0,1),4),Color("5da99e"))
		g.japanese("X 色 / B 固有技 / START 停止",Vector2(465,352),9,TEAL)
