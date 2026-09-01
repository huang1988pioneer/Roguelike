class_name RoguelikeCatalog
extends RefCounted

## Shared runtime data: characters, asset paths, and combat/item tables.
## Keeping this out of the scene root avoids duplicating paths across player,
## companion, HUD, and combat code.

const MAX_WAVE := 5
const COMPANION_ATTACK_INTERVAL := 1.2
const SKILL_COOLDOWN := 5.0
const CONTACT_DAMAGE_PER_SECOND := 14.0
const CONTACT_RADIUS := 38.0

const HERO_TEXTURE_PATHS := {
	"white": "res://assets/runtime/characters/white-hero.png",
	"calico": "res://assets/runtime/characters/calico-hero.png",
	"maid": "res://assets/runtime/characters/maid-hero.png"
}
const PORTRAIT_PATHS := {
	"white": "res://assets/runtime/portraits/white-v2-generated.png",
	"calico": "res://assets/runtime/portraits/calico-v2-generated.png",
	"maid": "res://assets/runtime/portraits/maid-v2-generated.png"
}
const PORTRAIT_FALLBACK_PATHS := {
	"white": "res://assets/runtime/portraits/white.png",
	"calico": "res://assets/runtime/portraits/calico.png",
	"maid": "res://assets/runtime/portraits/maid.png"
}
const ACTION_SHEET_PATHS := {
	"white": "res://assets/runtime/characters/white-action-sheet-v1.png",
	"calico": "res://assets/runtime/characters/calico-action-sheet-v1.png",
	"maid": "res://assets/runtime/characters/maid-action-sheet-v1.png"
}
const SPECIAL_SHEET_PATHS := {
	"white": "res://assets/runtime/characters/white-special-sheet-v1.png",
	"calico": "res://assets/runtime/characters/calico-special-sheet-v1.png",
	"maid": "res://assets/runtime/characters/maid-special-sheet-v1.png"
}
const ITEM_ICON_PATHS := [
	"res://assets/runtime/icons/items/coins.png",
	"res://assets/runtime/icons/items/cyan-crystal.png",
	"res://assets/runtime/icons/items/violet-crystal.png",
	"res://assets/runtime/icons/items/leaves.png",
	"res://assets/runtime/icons/items/potion.png",
	"res://assets/runtime/icons/items/paw-token.png",
	"res://assets/runtime/icons/items/sword.png",
	"res://assets/runtime/icons/items/shield.png"
]
const SKILL_ICON_PATHS := [
	"res://assets/runtime/icons/skills/gold-claw.png",
	"res://assets/runtime/icons/skills/violet-vortex.png",
	"res://assets/runtime/icons/skills/ice-crystal.png"
]
const UPGRADE_ICON_PATHS := [
	"res://assets/runtime/upgrades/rapid-paw-tight.png",
	"res://assets/runtime/upgrades/nine-lives-tight.png",
	"res://assets/runtime/upgrades/cat-food-tight.png"
]
const WORLD_LOOT := [
	["res://assets/runtime/world/gold-loot.png", Vector2(965.0, 500.0), 78.0],
	["res://assets/runtime/world/violet-orb.png", Vector2(1080.0, 540.0), 92.0],
	["res://assets/runtime/world/blue-soul.png", Vector2(710.0, 585.0), 88.0],
	["res://assets/runtime/world/treasure-chest-v1.png", Vector2(860.0, 575.0), 126.0]
]
const WORLD_LOOT_KINDS := ["gold", "crystal", "soul", "chest"]
const LOOT_TEXTURE_PATHS := {
	"gold": "res://assets/runtime/world/gold-loot.png",
	"crystal": "res://assets/runtime/world/violet-orb.png",
	"soul": "res://assets/runtime/world/blue-soul.png",
	"chest": "res://assets/runtime/world/treasure-chest-v1.png"
}
const LOOT_DISPLAY_HEIGHTS := {
	"gold": 78.0,
	"crystal": 92.0,
	"soul": 88.0,
	"chest": 126.0
}
const INVENTORY_DESCRIPTIONS := [
	"拾金袋：獲得 35 金幣",
	"青晶碎片：獲得 18 紫晶",
	"紫晶核心：重置技能冷卻",
	"月桂葉：移動速度 +26",
	"治療藥水：恢復 45 生命",
	"肉球徽章：攻擊力 +8",
	"銀刃：攻擊力 +12",
	"守護盾牌：獲得 60 護盾"
]
const DEFAULT_INVENTORY_CHARGES := [3, 2, 2, 1, 2, 1, 1, 1]
const STARTING_COINS := 356
const STARTING_CRYSTALS := 128

static var _texture_cache: Dictionary = {}


static func default_characters() -> Array[Dictionary]:
	return [
		{
			"id": "white",
			"display_name": "喵白白",
			"archetype": "坦克／金色爪擊",
			"speed": 190.0,
			"max_health": 142.0,
			"attack_damage": 31.0,
			"attack_reach": 92.0,
			"resource": 120.0,
			"accent": Color("#f0b64b")
		},
		{
			"id": "calico",
			"display_name": "喵布布",
			"archetype": "敏捷／紫晶魔爪",
			"speed": 255.0,
			"max_health": 92.0,
			"attack_damage": 24.0,
			"attack_reach": 118.0,
			"resource": 140.0,
			"accent": Color("#a24cff")
		},
		{
			"id": "maid",
			"display_name": "藍髮女僕",
			"archetype": "遠程／冰晶術式",
			"speed": 220.0,
			"max_health": 108.0,
			"attack_damage": 19.0,
			"attack_reach": 168.0,
			"resource": 160.0,
			"accent": Color("#55d9ff")
		}
	]


static func display_height(character_id: String) -> float:
	match character_id:
		"white":
			return 218.0
		"maid":
			return 242.0
		_:
			return 224.0


static func hero_base_y(character_id: String) -> float:
	match character_id:
		"white":
			return -22.0
		"maid":
			return -34.0
		_:
			return -25.0


static func authored_facing_right(character_id: String) -> bool:
	return character_id != "white"


static func effect_kind_for(character_id: String) -> String:
	match character_id:
		"calico":
			return "violet"
		"maid":
			return "ice"
		_:
			return "gold"


static func companion_index(selected_index: int) -> int:
	return 1 if selected_index == 0 or selected_index == 2 else 0


static func companion_offset(selected_index: int) -> Vector2:
	if selected_index == 0:
		return Vector2(132.0, 28.0)
	if selected_index == 1:
		return Vector2(-132.0, 28.0)
	return Vector2(-124.0, 30.0)


static func load_texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _texture_cache.has(path):
		return _texture_cache[path] as Texture2D
	var texture := load(path) as Texture2D
	if texture != null:
		_texture_cache[path] = texture
	return texture


static func portrait_texture(character_id: String) -> Texture2D:
	var path := String(PORTRAIT_PATHS.get(character_id, PORTRAIT_PATHS["calico"]))
	var texture := load_texture(path)
	if texture != null:
		return texture
	return load_texture(String(PORTRAIT_FALLBACK_PATHS.get(character_id, PORTRAIT_FALLBACK_PATHS["calico"])))


static func hero_texture(character_id: String) -> Texture2D:
	return load_texture(String(HERO_TEXTURE_PATHS.get(character_id, HERO_TEXTURE_PATHS["calico"])))


static func action_sheet(character_id: String) -> Texture2D:
	return load_texture(String(ACTION_SHEET_PATHS.get(character_id, "")))


static func special_sheet(character_id: String) -> Texture2D:
	return load_texture(String(SPECIAL_SHEET_PATHS.get(character_id, "")))


static func item_icon(index: int) -> Texture2D:
	return load_texture(String(ITEM_ICON_PATHS[clampi(index, 0, ITEM_ICON_PATHS.size() - 1)]))


static func skill_icon(index: int) -> Texture2D:
	return load_texture(String(SKILL_ICON_PATHS[clampi(index, 0, SKILL_ICON_PATHS.size() - 1)]))


static func upgrade_icon(index: int) -> Texture2D:
	return load_texture(String(UPGRADE_ICON_PATHS[clampi(index, 0, UPGRADE_ICON_PATHS.size() - 1)]))


static func inventory_description(index: int) -> String:
	return String(INVENTORY_DESCRIPTIONS[clampi(index, 0, INVENTORY_DESCRIPTIONS.size() - 1)])


static func starting_inventory_charges() -> Array[int]:
	var charges: Array[int] = [3, 2, 2, 1, 2, 1, 1, 1]
	return charges


static func skill_definition(character_id: String) -> Dictionary:
	var cardinal: Array[Vector2] = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]
	var storm: Array[Vector2] = [
		Vector2.RIGHT, Vector2(0.7, 0.7), Vector2.DOWN, Vector2(-0.7, 0.7),
		Vector2.LEFT, Vector2(-0.7, -0.7), Vector2.UP, Vector2(0.7, -0.7)
	]
	match character_id:
		"calico":
			return {
				"name": "紫晶風暴",
				"reach": 204.0,
				"damage_multiplier": 1.78,
				"directions": storm
			}
		"maid":
			return {
				"name": "冰晶結界",
				"reach": 220.0,
				"damage_multiplier": 1.48,
				"directions": cardinal
			}
		_:
			return {
				"name": "黃金裂爪",
				"reach": 178.0,
				"damage_multiplier": 1.55,
				"directions": cardinal
			}


static func loot_texture(kind: String) -> Texture2D:
	return load_texture(String(LOOT_TEXTURE_PATHS.get(kind, LOOT_TEXTURE_PATHS["gold"])))


static func loot_height(kind: String) -> float:
	return float(LOOT_DISPLAY_HEIGHTS.get(kind, 78.0))


static func loot_reward(kind: String) -> Dictionary:
	match kind:
		"gold":
			return {
				"coins": 25,
				"crystals": 0,
				"label": "+25",
				"color": Color("#ffd76b"),
				"toast": "拾取金幣 +25"
			}
		"crystal":
			return {
				"coins": 0,
				"crystals": 12,
				"label": "+12 ◆",
				"color": Color("#dca1ff"),
				"toast": "拾取紫晶 +12"
			}
		"chest":
			return {
				"coins": 60,
				"crystals": 20,
				"label": "+60  +20 ◆",
				"color": Color("#ffe49b"),
				"toast": "開啟寶箱：金幣 +60／紫晶 +20"
			}
		_:
			return {
				"coins": 0,
				"crystals": 8,
				"label": "+8 ◆",
				"color": Color("#8ae9ff"),
				"toast": "拾取靈魂晶核 +8"
			}
