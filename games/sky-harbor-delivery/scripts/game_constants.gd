class_name GameConstants
extends RefCounted

const ARENA_HALF_EXTENT := 11.5
const SKIFF_HOVER_Y := 0.6
const SKIFF_SPEED := 7.4
const SKIFF_RADIUS := 0.72

const START_FUEL := 100
const MAX_FUEL := 100
const DELIVERY_FUEL_COST := 50
const START_TIME := 105.0
const RECHARGE_DURATION := 2.0

const PICKUP_SCORE := 50
const DELIVERY_SCORE := 100
const COMBO_WINDOW := 16.0
const COMBO_STEP_BONUS := 50
const TIME_BONUS_PER_SEC := 2

const PICKUP_RANGE := 2.5
const DELIVERY_RANGE := 2.8
const RECHARGE_RANGE := 2.05
const POWERUP_RANGE := 1.65

# Power-up & hazard tuning
const POWERUP_SPAWN_INTERVAL := 13.0
const TAILWIND_DURATION := 6.0
const TAILWIND_SPEED_MULT := 1.45
const TAILWIND_FUEL_BONUS := 25
const TAILWIND_SCORE_BONUS := 75
const STAR_SCORE_BONUS := 100

const WIND_PUSH_SPEED := 3.1
const LIGHTNING_INTERVAL := 6.5
const LIGHTNING_WARN_TIME := 2.0
const LIGHTNING_RADIUS := 2.25
const LIGHTNING_FUEL_PENALTY := 25

# Color Palette matching OYUN-FIKRIM.md and concept.png
const COL_SKY_SEA := Color("#5DBCE0")
const COL_SKY_DEEP := Color("#3E9BBF")
const COL_CLOUD := Color("#F7F9FC")
const COL_WOOD_DARK := Color("#8F5732")
const COL_WOOD_LIGHT := Color("#C98950")
const COL_SKIFF_HULL := Color("#A86434")
const COL_SKIFF_TURQUOISE := Color("#26C6DA")
const COL_SKIFF_SAIL := Color("#FFF8E7")
const COL_GOLD := Color("#FFD166")
const COL_RECHARGE_CYAN := Color("#3CE0D0")

const PARCEL_IDS: Array[String] = ["red", "green", "purple", "yellow"]

const PARCEL_INFO := {
	"red": {
		"name_tr": "Mercan Kırmızısı",
		"color": Color("#E85D5A"),
		"ribbon": Color("#FFC4C2"),
		"pad_pos": Vector3(-2.05, 0.35, 0.0),
		"dock_pos": Vector3(-8.0, 0.0, 0.0),
	},
	"green": {
		"name_tr": "Zümrüt Yeşili",
		"color": Color("#4CAF6E"),
		"ribbon": Color("#C2F0D0"),
		"pad_pos": Vector3(0.0, 0.35, -2.05),
		"dock_pos": Vector3(0.0, 0.0, -8.0),
	},
	"purple": {
		"name_tr": "Lavanta Moru",
		"color": Color("#9B6BE2"),
		"ribbon": Color("#E0CCFF"),
		"pad_pos": Vector3(0.0, 0.35, 2.05),
		"dock_pos": Vector3(0.0, 0.0, 8.0),
	},
	"yellow": {
		"name_tr": "Güneş Sarısı",
		"color": Color("#F2B830"),
		"ribbon": Color("#FFF0B8"),
		"pad_pos": Vector3(2.05, 0.35, 0.0),
		"dock_pos": Vector3(8.0, 0.0, 0.0),
	},
}

# 3 progressively richer levels
const LEVELS: Array[Dictionary] = [
	{
		"index": 1,
		"name_tr": "Bölüm 1: Güneşli Liman",
		"short_tr": "Güneşli Liman",
		"mechanic_tr": "Sakin sular • 4 paket teslimatı",
		"target_deliveries": 4,
		"time_limit": 105.0,
		"has_wind": false,
		"has_lightning": false,
		"star_2_score": 720,
		"star_3_score": 920,
		"sky_color": Color("#5DBCE0"),
		"sun_energy": 0.88,
		"wind_lanes": [],
	},
	{
		"index": 2,
		"name_tr": "Bölüm 2: Rüzgâr Akımları",
		"short_tr": "Rüzgâr Akımları",
		"mechanic_tr": "Rüzgâr koridorları • 6 paket teslimatı",
		"target_deliveries": 6,
		"time_limit": 110.0,
		"has_wind": true,
		"has_lightning": false,
		"star_2_score": 1100,
		"star_3_score": 1380,
		"sky_color": Color("#4FB2D8"),
		"sun_energy": 0.84,
		"wind_lanes": [
			{"center": Vector3(-4.2, 0.08, -4.2), "half_size": Vector2(3.6, 1.35), "dir": Vector3(0.707107, 0.0, -0.707107)},
			{"center": Vector3(4.2, 0.08, 4.2), "half_size": Vector2(3.6, 1.35), "dir": Vector3(-0.707107, 0.0, 0.707107)},
		],
	},
	{
		"index": 3,
		"name_tr": "Bölüm 3: Fırtına Limanı",
		"short_tr": "Fırtına Limanı",
		"mechanic_tr": "Rüzgâr + Yıldırım bulutları • 8 paket",
		"target_deliveries": 8,
		"time_limit": 120.0,
		"has_wind": true,
		"has_lightning": true,
		"star_2_score": 1500,
		"star_3_score": 1850,
		"sky_color": Color("#439CC4"),
		"sun_energy": 0.76,
		"wind_lanes": [
			{"center": Vector3(-4.2, 0.08, -4.2), "half_size": Vector2(3.6, 1.35), "dir": Vector3(0.707107, 0.0, -0.707107)},
			{"center": Vector3(4.2, 0.08, 4.2), "half_size": Vector2(3.6, 1.35), "dir": Vector3(-0.707107, 0.0, 0.707107)},
		],
	},
]

const POWERUP_SPAWN_POINTS: Array[Vector3] = [
	Vector3(-4.8, 0.65, 4.8),
	Vector3(4.8, 0.65, -4.8),
	Vector3(-5.2, 0.65, -4.6),
	Vector3(5.2, 0.65, 4.6),
]

const LIGHTNING_CANDIDATE_POINTS: Array[Vector3] = [
	Vector3(-5.0, 0.0, 0.0),
	Vector3(5.0, 0.0, 0.0),
	Vector3(0.0, 0.0, -5.0),
	Vector3(0.0, 0.0, 5.0),
	Vector3(-4.6, 0.0, -4.6),
	Vector3(4.6, 0.0, 4.6),
	Vector3(-4.6, 0.0, 4.6),
	Vector3(4.6, 0.0, -4.6),
]


static func get_level_config(level_index: int) -> Dictionary:
	var idx := clampi(level_index - 1, 0, LEVELS.size() - 1)
	return LEVELS[idx]


static func calculate_stars(level_index: int, final_score: int, won: bool) -> int:
	if not won:
		return 0
	var cfg := get_level_config(level_index)
	if final_score >= int(cfg["star_3_score"]):
		return 3
	if final_score >= int(cfg["star_2_score"]):
		return 2
	return 1
