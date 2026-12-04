extends RefCounted
# Optional artwork. New per-character/enemy/stage paths take priority.
# Legacy art/active/*.png paths remain supported for old projects.
# No image = existing procedural drawing fallback.
const ROOT = "res://art/active/"
const SLOTS = [
	"title_logo", "title_backdrop",
	"ship_cormii", "ship_jiyoza", "ship_mafio",
	"enemy_lance", "enemy_bloom",
	"item_hp", "item_energy", "item_omikuji", "item_analysis",
	"bio_backdrop", "boss_body", "bullet_player", "bullet_enemy",
	"fx_petal", "fx_spark", "bullet_needle", "bullet_eye", "bullet_ring",
	"v09_cosmos", "v09_ship_atlas", "v09_enemy_0", "v09_enemy_1",
	"v09_enemy_2", "v09_enemy_3", "stage_concept_board",
	"title_logo_extended", "launch_button", "chat_ui_atlas",
	"character_hub_ui", "character_system_ui"
]
const ORGANIZED_PATHS = {
	"title_logo": "res://art/ui/logos/title_logo.png",
	"title_backdrop": "res://art/backgrounds/title/backdrop.png",
	"ship_cormii": "res://art/characters/cormii/ship.png",
	"ship_jiyoza": "res://art/characters/jiyoza/ship.png",
	"ship_mafio": "res://art/characters/mafio/ship.png",
	"enemy_lance": "res://art/enemies/lance/sprite.png",
	"enemy_bloom": "res://art/enemies/bloom/sprite.png",
	"bio_backdrop": "res://art/backgrounds/stage_01/backdrop.png",
	"item_hp": "res://art/items/common/hp/icon.png",
	"item_energy": "res://art/items/common/energy/icon.png",
	"item_omikuji": "res://art/items/characters/cormii/omikuji/icon.png",
	"item_analysis": "res://art/items/characters/jiyoza/analysis/icon.png",
	"boss_body": "res://art/enemies/boss/body.png",
	"bullet_player": "res://art/bullets/player.png",
	"bullet_enemy": "res://art/bullets/enemy_petal.png",
	"fx_petal": "res://art/effects/petal.png",
	"fx_spark": "res://art/effects/spark.png",
	"bullet_needle": "res://art/bullets/needle.png",
	"bullet_eye": "res://art/bullets/eye.png",
	"bullet_ring": "res://art/bullets/ring.png",
	"v09_cosmos": "res://art/v09/cosmos.png",
	"v09_ship_atlas": "res://art/v09/ship-atlas.png",
	"v09_enemy_0": "res://art/v09/enemy-0.png",
	"v09_enemy_1": "res://art/v09/enemy-1.png",
	"v09_enemy_2": "res://art/v09/enemy-2.png",
	"v09_enemy_3": "res://art/v09/enemy-3.png",
	"stage_concept_board": "res://art/concept/eight_stage_retro_pixel_concepts_20261106.png",
	"title_logo_extended": "res://art/ui/title_logo_extended_v01.png",
	"launch_button": "res://art/ui/launch_button_v01.png",
	"chat_ui_atlas": "res://art/ui/chat_ui_atlas_20261106.png",
	"character_hub_ui": "res://art/ui/character_hub_ui_20261106.png",
	"character_system_ui": "res://art/ui/character_system_ui_20261106.png"
}
const COPIED_ORIGINAL_PATHS = {
	"title_logo": "res://art/backgrounds/title/title_logo.png",
	"ship_cormii": "res://art/characters/cormii/ship_cormii.png",
	"ship_jiyoza": "res://art/characters/jiyoza/ship_jiyoza.png",
	"ship_mafio": "res://art/characters/mafio/ship_mafio.png"
}
const PREVIOUS_ITEM_PATHS = {
	"item_hp": "res://art/items/hp/icon.png",
	"item_energy": "res://art/items/energy/icon.png",
	"item_omikuji": "res://art/items/omikuji/icon.png",
	"item_analysis": "res://art/items/analysis/icon.png"
}
var images: Dictionary = {}

func reload():
	images.clear()
	for key in SLOTS:
		var candidates: Array[String] = []
		if ORGANIZED_PATHS.has(key):
			candidates.append(ORGANIZED_PATHS[key])
		if COPIED_ORIGINAL_PATHS.has(key):
			candidates.append(COPIED_ORIGINAL_PATHS[key])
		if PREVIOUS_ITEM_PATHS.has(key):
			candidates.append(PREVIOUS_ITEM_PATHS[key])
		candidates.append(ROOT + key + ".png")
		for file_path in candidates:
			if not ResourceLoader.exists(file_path, "Texture2D"):
				continue
			var resource = ResourceLoader.load(file_path)
			if resource is Texture2D:
				images[key] = resource
				break

## Report absent optional artwork without loading or changing gameplay assets.
## Useful for diagnosing why a Windows build shows fallback vector drawings.
func missing_slots() -> Array[String]:
	var missing: Array[String] = []
	for key in SLOTS:
		if not images.has(key):
			missing.append(key)
	return missing

func texture(key: String) -> Texture2D:
	return images.get(key, null) as Texture2D

# Adopted v0.9 playtest hulls, in pilot order. Required, not optional slots:
# a broken import must fail rather than quietly restoring a generic hull.
const HORIZONTAL_HULLS = [
	preload("res://art/active/ships/cormii_muu_v02_h.png"),
	preload("res://art/active/ships/jiyoza_muu_v02_h.png"),
	preload("res://art/active/ships/mafio_gold_black_v03_h.png"),
]
const VERTICAL_HULLS = [
	preload("res://art/active/ships/cormii_muu_v02_v.png"),
	preload("res://art/active/ships/jiyoza_muu_v02_v.png"),
	preload("res://art/active/ships/mafio_gold_black_v02.png"),
]
const HORIZONTAL_HULL_CROPS = [Rect2(263,124,1499,535), Rect2(138,201,1720,424), Rect2(262,107,1491,573)]
const VERTICAL_HULL_CROPS = [Rect2(184,108,1399,670), Rect2(256,72,1522,638), Rect2(151,135,1472,615)]

static func pilot_hull(character: int, vertical_view: bool) -> AtlasTexture:
	var hull := AtlasTexture.new()
	var index := clampi(character, 0, HORIZONTAL_HULLS.size()-1)
	hull.atlas = VERTICAL_HULLS[index] if vertical_view else HORIZONTAL_HULLS[index]
	hull.region = VERTICAL_HULL_CROPS[index] if vertical_view else HORIZONTAL_HULL_CROPS[index]
	hull.filter_clip = true
	return hull
