extends SceneTree

func _initialize():
	var visual = preload("res://visual_v09.gd").new()
	visual.setup()
	var expected := [
		["cormii_muu_v02_h.png","cormii_muu_v02_v.png"],
		["jiyoza_muu_v02_h.png","jiyoza_muu_v02_v.png"],
		["mafio_gold_black_v03_h.png","mafio_gold_black_v02.png"],
	]
	for pilot in range(expected.size()):
		for view in range(2):
			var tex: AtlasTexture = visual.hull_for(pilot,0.0 if view == 0 else -PI/2)
			assert(tex != null and tex.atlas != null, "Adopted hull is missing")
			assert(tex.atlas.resource_path.get_file() == expected[pilot][view], "Adopted hull regressed or pilot order changed")
			assert(Rect2(Vector2.ZERO,tex.atlas.get_size()).encloses(tex.region), "Hull crop outside the sprite sheet")
	print("ADOPTED PILOT HULLS PASS: six pinned textures, pilot order and crop regions")
	quit(0)
