extends RefCounted
## Render-only roll poses. The top and side plates come from the two adopted
## illustrations. Both neutral textures are still drawn directly by VisualV09.

const RATE := 8.0
const PAD := Vector2i(4,8)
const STEPS := [-4,-3,-2,-1,1,2,3,4]
const SAMPLES := 2

static func steering(motion: Vector2, vertical: bool) -> float:
	var lateral := motion.x if vertical else motion.y
	return signf(lateral)*smoothstep(.19,.85,absf(lateral))

static func next_value(value: float, motion: Vector2, vertical: bool, dt: float) -> float:
	return move_toward(value,steering(motion,vertical),maxf(0.0,dt)*RATE)

static func pose(value: float) -> int:
	return roundi(clampf(value,-1.0,1.0)*4.0)

static func hull_size(hull: AtlasTexture) -> Vector2:
	var native := hull.get_size()
	return (native * minf(56.0/native.x,29.0/native.y)).round()

static func plate(hull: AtlasTexture, size: Vector2i) -> Image:
	var source := hull.atlas.get_image()
	if source==null: return null
	var image := source.get_region(Rect2i(hull.region))
	image.convert(Image.FORMAT_RGBA8)
	image.resize(size.x*SAMPLES,size.y*SAMPLES,Image.INTERPOLATE_LANCZOS)
	return image

# sx / sy are normalized to the crop; out-of-frame pixels are transparent.
static func sample(image: Image, sx: float, sy: float) -> Color:
	if sx<0 or sx>=1 or sy<0 or sy>=1: return Color.TRANSPARENT
	return image.get_pixel(int(sx*image.get_width()),int(sy*image.get_height()))

static func lit(pixel: Color, light: float, opacity: float = 1.0) -> Color:
	return Color(minf(1,pixel.r*light),minf(1,pixel.g*light),minf(1,pixel.b*light),pixel.a*opacity)

static func bake(side: AtlasTexture, upper: AtlasTexture, overhead: bool) -> Dictionary:
	var frames := {}
	var size := Vector2i(hull_size(upper if overhead else side))
	var top := plate(upper,Vector2i(hull_size(upper)))
	var flank := plate(side,Vector2i(hull_size(side)))
	if top==null or flank==null: return frames
	for step in STEPS:
		var img := Image.create((size.x+2*PAD.x)*SAMPLES,(size.y+2*PAD.y)*SAMPLES,false,Image.FORMAT_RGBA8)
		var amount := absf(float(step))/4.0
		var direction := signf(step)
		# Rotate an attached wing from its root. The near panel opens
		# while the far one goes nearly edge-on. Both share the same
		# centreline and retain the original nose as a fixed landmark.
		var base := top if overhead else flank
		var alternate := flank if overhead else top
		for px in range(img.get_width()):
			var sx := (float(px)/SAMPLES-PAD.x+.25)/size.x
			var pitch := direction*(sx-.48)*5.0*amount
			var body_span := (1.0-smoothstep(.64,.95,sx))*smoothstep(.02,.18,sx)
			for py in range(img.get_height()):
				var y := float(py)/SAMPLES-PAD.y+.25-size.y*.5-pitch
				var near := y*direction>0
				# Two projected widths with the hinge fixed at the spine.
				var span := 1.0+amount*(.48 if near else -.50)
				var uy := .5+y/(span*float(size.y))
				var wing_weight := smoothstep(.10,.45,absf(uy-.5))
				var sweep := .09*amount*wing_weight*(-1.0 if near else 1.0)
				var main := sample(base,sx+sweep,uy)
				# Show a narrow sidewall. Its thickness is measured in
				# game pixels and falls to zero at the shared nose and tail.
				var lip := direction*3.0*amount*body_span
				var edge_y := y-lip
				var edge_near := edge_y*direction>0
				var edge_span := 1.0+amount*(.48 if edge_near else -.50)
				var edge_u := .5+edge_y/(edge_span*float(size.y))
				var edge := sample(base,sx,edge_u)
				var surface := sample(alternate,sx,.5+(uy-.5)*.68)
				var wall := lit(edge.lerp(Color(surface.r,surface.g,surface.b,edge.a),
					.60*surface.a),.67,body_span)
				# The new panel highlights replace opaque pixels only.
				# One silhouette owns each frame, avoiding disconnected
				# wing islands or a second nose from the other drawing.
				var reveal := smoothstep(.16,.92,amount) * body_span
				reveal *= (.70 if overhead else .86) if near else .16
				var metal := main.lerp(Color(surface.r,surface.g,surface.b,main.a),
					surface.a*reveal)
				var skin := lit(metal,1.0+amount*wing_weight*(.33 if near else -.55))
				img.set_pixel(px,py,wall.blend(skin))
		img.resize(size.x+2*PAD.x,size.y+2*PAD.y,Image.INTERPOLATE_LANCZOS)
		frames[step] = ImageTexture.create_from_image(img)
	return frames
