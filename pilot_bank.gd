extends RefCounted
## Render-only bank poses baked from the adopted hull, in local nose-right
## coordinates. Neutral always uses the original AtlasTexture, not a copy.

const RATE := 13.0
const PAD := Vector2i(4,8)
const STEPS := [-2,-1,1,2]

static func steering(motion: Vector2, vertical: bool) -> float:
	# -PI/2 orients the hull upward on a vertical route; its local Y then
	# points to screen-right instead of screen-down.
	var lateral := motion.x if vertical else motion.y
	return signf(lateral)*smoothstep(.19,.85,absf(lateral))

static func next_value(value: float, motion: Vector2, vertical: bool, dt: float) -> float:
	return move_toward(value,steering(motion,vertical),maxf(0.0,dt)*RATE)

static func pose(value: float) -> int:
	if absf(value)<.20: return 0
	return roundi(signf(value))*(2 if absf(value)>=.67 else 1)

static func hull_size(hull: AtlasTexture) -> Vector2:
	var native := hull.get_size()
	return (native * minf(56.0/native.x,29.0/native.y)).round()

static func bake(hull: AtlasTexture) -> Dictionary:
	var frames := {}
	var source := hull.atlas.get_image()
	if source==null: return frames
	var base := source.get_region(Rect2i(hull.region))
	source = null
	base.convert(Image.FORMAT_RGBA8)
	var size := Vector2i(hull_size(hull))
	# Sample twice the logical resolution, down to the final pixel grid.
	base.resize(size.x*2,size.y*2,Image.INTERPOLATE_LANCZOS)
	for step in STEPS:
		var img := Image.create(size.x+2*PAD.x,size.y+2*PAD.y,false,Image.FORMAT_RGBA8)
		var tilt := float(step)*.5
		var amount := absf(tilt)
		for px in range(img.get_width()):
			var relative_x := (float(px-PAD.x)+.5)/float(size.x)
			# Pivot along the centreline. The nose tips into the turn while
			# the wings show different profiles rather than rotating as a card.
			var offset := tilt*(clampf(relative_x,0.0,1.0)-.47)*9.0
			for py in range(img.get_height()):
				var from_spine := py-PAD.y+.5-float(size.y)*.5-offset
				var near := from_spine*tilt>0.0
				var span := 1.0+amount*(.23 if near else -.47)
				var y := from_spine/span+float(size.y)*.5
				var wing := absf(y/float(size.y)-.5)*2.0
				var x := relative_x*float(size.x)+wing*amount*(1.4 if near else -2.0)
				if x<0.0 or x>=size.x or y<0.0 or y>=size.y: continue
				var c := base.get_pixel(floori(x*2.0),floori(y*2.0))
				if c.a<.03: continue
				var lamp := clampf(wing,0.0,1.0)*amount
				var light := 1.0+lamp*(.30 if near else -.36)
				if step>0: light *= 1.0-.10*amount
				img.set_pixel(px,py,Color(clampf(c.r*light,0,1),clampf(c.g*light,0,1),clampf(c.b*light,0,1),c.a))
		frames[step] = ImageTexture.create_from_image(img)
	return frames
