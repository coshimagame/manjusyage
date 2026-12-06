extends RefCounted

# D03_001, exact from N-003「帰らない庭の花」at 366653c16b58177d88d69a122d98b4d2cae90402.
const LINE_ID := "D03_001"
const SPEAKER := "クゥ"
const LINE := "待って。花壇の中央を飛ばないで"
const WARN_AT := 1.35
const END_AT := 8.0
const VOLLEYS := [3.30, 4.06, 4.82]
const FAN_ANGLES := [-.21,-.105,0.0,.105,.21]
const BED_Y := 187.0
const PETAL := "garden_petal"
const GUARDIAN_ART = preload("res://art/active/stage03/hanamori.png")
const TEAL := Color("a6e8ce")
const GOLD := Color("ffda9e")
var fired := 0

func reset():
	fired = 0

func speaking(time: float) -> bool:
	return time >= WARN_AT and time < END_AT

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
	if speaking(g.elapsed) and g.mode=="play":
		g.draw_rect(Rect2(13,341,3,15),TEAL)
		g.japanese(SPEAKER,Vector2(24,353),12,TEAL)
		g.japanese("「"+LINE+"」",Vector2(76,353),13,Color("fbede3"))
		g.text_at("COMMS / 03",Vector2(553,346),TEAL)
	else:
		g.japanese("03   孤独な庭",Vector2(16,352),11,TEAL)
		g.draw_rect(Rect2(265,346,165,4),Color("243c48"))
		g.draw_rect(Rect2(265,346,165*clampf(g.travel/g.stage_length(),0,1),4),Color("5da99e"))
		g.japanese("X 色 / B 固有技 / START 停止",Vector2(465,352),9,TEAL)
