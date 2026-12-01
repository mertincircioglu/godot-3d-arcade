class_name CafeRules
extends RefCounted

enum Phase { TITLE, PLAYING, PAUSED, WON, LOST }

const BASE_BREW_DURATION := 2.0
const BASE_ORDER_POINTS := 100
const COMBO_STEP_POINTS := 25
const MAX_COMBO_MULT := 4
const COMBO_WINDOW := 18.0
const FAST_TIP_RATIO := 0.60
const FAST_TIP_POINTS := 30
const RUSH_BONUS_POINTS := 25
const INTERACT_RADIUS := 2.5
const BASE_MOVE_SPEED := 6.6
const POWERUP_DURATION := 8.0
const POWERUP_PICKUP_RADIUS := 1.05
const POWERUP_RESPAWN_INTERVAL := 20.0

const FLOOR_MIN := Vector2(-3.4, -3.5)
const FLOOR_MAX := Vector2(2.8, 4.6)

const LEVEL_CONFIGS := {
	1: {
		"name": "Gün 1: Sakin Sabah",
		"subtitle": "Temel Tarifler • 5 Sipariş",
		"duration": 90.0,
		"total_orders": 5,
		"max_active": 2,
		"patience_max": 42.0,
		"rush_hour": false,
		"has_pastry": false,
		"star_2": 550,
		"star_3": 680,
		"orders": ["Espresso", "Latte", "Espresso", "Kurabiye", "Latte"],
	},
	2: {
		"name": "Gün 2: Tatlı Öğlen",
		"subtitle": "Kapuçino & Pasta • 7 Sipariş",
		"duration": 95.0,
		"total_orders": 7,
		"max_active": 2,
		"patience_max": 36.0,
		"rush_hour": false,
		"has_pastry": true,
		"star_2": 850,
		"star_3": 1050,
		"orders": ["Kapuçino", "Pasta", "Latte", "Kurabiye", "Kapuçino", "Espresso", "Pasta"],
	},
	3: {
		"name": "Gün 3: Yoğun Saat",
		"subtitle": "Yoğun Saat • 9 Sipariş",
		"duration": 100.0,
		"total_orders": 9,
		"max_active": 3,
		"patience_max": 32.0,
		"rush_hour": true,
		"has_pastry": true,
		"star_2": 1250,
		"star_3": 1550,
		"orders": ["Latte", "Pasta", "Kapuçino", "Kurabiye", "Espresso", "Pasta", "Kapuçino", "Latte", "Pasta"],
	},
}

const STATION_POSITIONS := {
	"bin_beans": Vector3(-5.0, 0.0, 3.1),
	"bin_milk": Vector3(-5.0, 0.0, 0.9),
	"bin_cookie": Vector3(-5.0, 0.0, -1.3),
	"bin_pastry": Vector3(-5.0, 0.0, -3.5),
	"brew_station": Vector3(-0.2, 0.0, -5.0),
	"service_counter": Vector3(4.6, 0.0, 0.2),
	"trash_bin": Vector3(2.8, 0.0, 4.4),
}

const POWERUP_SPOTS: Array[Vector3] = [
	Vector3(-1.1, 0.0, 1.8),
	Vector3(0.9, 0.0, -0.9),
	Vector3(-0.9, 0.0, -1.5),
]

var current_level: int = 1
var active_upgrade: String = ""
var phase: Phase = Phase.TITLE
var score: int = 0
var time_remaining: float = 90.0
var orders_served: int = 0
var total_orders: int = 5
var held_item: String = ""

var active_orders: Array[Dictionary] = []
var upcoming_orders: Array[String] = []

var station_ingredients: Array[String] = []
var station_brewing: bool = false
var station_brew_target: String = ""
var station_brew_timer: float = 0.0
var station_finished_drink: String = ""

var combo_streak: int = 0
var time_since_last_serve: float = 0.0
var rush_hour_active: bool = false

var powerup_active: bool = false
var powerup_pos: Vector3 = Vector3.ZERO
var powerup_spawn_timer: float = 12.0
var powerup_spot_idx: int = 0
var turbo_timer: float = 0.0

var barista_pos: Vector3 = Vector3(-0.2, 0.0, 0.6)
var barista_facing: float = 0.0


func _init() -> void:
	reset_to_title(1)


func get_level_config(level_idx: int = -1) -> Dictionary:
	var idx := current_level if level_idx < 1 else clampi(level_idx, 1, 3)
	return LEVEL_CONFIGS[idx]


func get_effective_brew_duration() -> float:
	var base := 1.5 if active_upgrade == "fast_brew" else BASE_BREW_DURATION
	return base * 0.5 if turbo_timer > 0.0 else base


func get_effective_move_speed() -> float:
	var spd := BASE_MOVE_SPEED * (1.2 if active_upgrade == "fast_move" else 1.0)
	return spd * (1.35 if turbo_timer > 0.0 else 1.0)


func get_effective_patience_max() -> float:
	var base := float(get_level_config()["patience_max"])
	return base * (1.25 if active_upgrade == "extra_patience" else 1.0)


func reset_to_title(level_idx: int = 1) -> void:
	current_level = clampi(level_idx, 1, 3)
	_reset_common()
	phase = Phase.TITLE


func start_level(level_idx: int, upgrade_id: String = "") -> void:
	current_level = clampi(level_idx, 1, 3)
	if upgrade_id != "":
		active_upgrade = upgrade_id
	_reset_common()
	phase = Phase.PLAYING


func start_game() -> void:
	start_level(current_level, active_upgrade)


func restart_game() -> void:
	_reset_common()
	phase = Phase.PLAYING


func toggle_pause() -> bool:
	if phase == Phase.PLAYING:
		phase = Phase.PAUSED
		return true
	elif phase == Phase.PAUSED:
		phase = Phase.PLAYING
		return false
	return false


func set_paused(paused: bool) -> void:
	if paused and phase == Phase.PLAYING:
		phase = Phase.PAUSED
	elif not paused and phase == Phase.PAUSED:
		phase = Phase.PLAYING


func _reset_common() -> void:
	var cfg := get_level_config()
	score = 0
	time_remaining = float(cfg["duration"])
	total_orders = int(cfg["total_orders"])
	orders_served = 0
	held_item = ""
	station_ingredients.clear()
	station_brewing = false
	station_brew_target = ""
	station_brew_timer = 0.0
	station_finished_drink = ""
	combo_streak = 0
	time_since_last_serve = 0.0
	rush_hour_active = false
	powerup_active = false
	powerup_spawn_timer = 12.0
	powerup_spot_idx = 0
	turbo_timer = 0.0
	barista_pos = Vector3(-0.2, 0.0, 0.6)
	barista_facing = 0.0

	active_orders.clear()
	upcoming_orders.clear()
	for r in cfg["orders"]:
		upcoming_orders.append(str(r))
	_refill_active_orders()


func _refill_active_orders() -> void:
	var cfg := get_level_config()
	var max_active := int(cfg["max_active"])
	var pmax := get_effective_patience_max()
	while active_orders.size() < max_active and upcoming_orders.size() > 0:
		var next_recipe: String = upcoming_orders.pop_front()
		active_orders.append({
			"recipe": next_recipe,
			"patience": pmax,
			"max_patience": pmax,
		})


func get_active_order_names() -> Array[String]:
	var out: Array[String] = []
	for entry in active_orders:
		out.append(str(entry["recipe"]))
	return out


func get_brew_progress() -> float:
	if not station_brewing:
		return 1.0 if station_finished_drink != "" else 0.0
	return clampf(station_brew_timer / maxf(0.1, get_effective_brew_duration()), 0.0, 1.0)


func compute_stars() -> int:
	if phase != Phase.WON:
		return 0
	var cfg := get_level_config()
	if score >= int(cfg["star_3"]):
		return 3
	if score >= int(cfg["star_2"]):
		return 2
	return 1


func spawn_powerup_now(pos: Vector3 = Vector3.INF) -> void:
	powerup_active = true
	if pos != Vector3.INF:
		powerup_pos = pos
	else:
		powerup_pos = POWERUP_SPOTS[powerup_spot_idx % POWERUP_SPOTS.size()]
		powerup_spot_idx += 1


func step_frame(delta: float, move_input: Vector2, space_just_pressed: bool, brew_just_pressed: bool) -> Dictionary:
	var result := {
		"moved": false,
		"brew_completed": false,
		"action": {},
		"game_ended": "",
		"powerup_collected": false,
		"patience_expired": false,
		"rush_started": false,
		"urgent_tick": false,
	}
	if phase != Phase.PLAYING:
		return result

	var prev_sec := int(ceil(time_remaining))
	time_remaining = maxf(0.0, time_remaining - delta)
	var cur_sec := int(ceil(time_remaining))
	if cur_sec < prev_sec and cur_sec <= 10 and cur_sec > 0:
		result["urgent_tick"] = true

	if orders_served > 0:
		time_since_last_serve += delta

	if time_remaining <= 0.0:
		phase = Phase.LOST
		station_brewing = false
		result["game_ended"] = "lost"
		return result

	# Rush Hour trigger on Level 3
	var cfg := get_level_config()
	if bool(cfg["rush_hour"]) and not rush_hour_active:
		if time_remaining <= 45.0 or orders_served >= 4:
			rush_hour_active = true
			result["rush_started"] = true

	# Turbo power-up timers
	if turbo_timer > 0.0:
		turbo_timer = maxf(0.0, turbo_timer - delta)
	if not powerup_active:
		powerup_spawn_timer -= delta
		if powerup_spawn_timer <= 0.0:
			spawn_powerup_now()
			powerup_spawn_timer = POWERUP_RESPAWN_INTERVAL

	# Movement (isometric screen-aligned WASD/Arrows)
	if move_input.length_squared() > 0.001:
		var raw := move_input.normalized()
		var iso_dir := Vector2(raw.x + raw.y, -raw.x + raw.y).normalized()
		var spd := get_effective_move_speed()
		barista_pos.x = clampf(barista_pos.x + iso_dir.x * spd * delta, FLOOR_MIN.x, FLOOR_MAX.x)
		barista_pos.z = clampf(barista_pos.z + iso_dir.y * spd * delta, FLOOR_MIN.y, FLOOR_MAX.y)
		barista_facing = atan2(iso_dir.x, iso_dir.y)
		result["moved"] = true

	# Power-up pickup check
	if powerup_active:
		var d_pu := Vector2(barista_pos.x - powerup_pos.x, barista_pos.z - powerup_pos.z).length()
		if d_pu <= POWERUP_PICKUP_RADIUS:
			powerup_active = false
			turbo_timer = POWERUP_DURATION
			result["powerup_collected"] = true

	# Order patience drain
	var drain_mult := 1.25 if rush_hour_active else 1.0
	for i in range(active_orders.size()):
		var entry: Dictionary = active_orders[i]
		entry["patience"] = maxf(0.0, float(entry["patience"]) - delta * drain_mult)
		if float(entry["patience"]) <= 0.0:
			# Customer leaves impatiently: reset combo, cycle order with fresh patience
			combo_streak = 0
			entry["patience"] = float(entry["max_patience"])
			result["patience_expired"] = true

	# Brew progress
	if station_brewing:
		station_brew_timer += delta
		var dur := get_effective_brew_duration()
		if station_brew_timer >= dur:
			station_brewing = false
			station_brew_timer = dur
			station_finished_drink = station_brew_target
			station_brew_target = ""
			station_ingredients.clear()
			result["brew_completed"] = true

	if space_just_pressed:
		result["action"] = try_primary_action()
	elif brew_just_pressed:
		result["action"] = try_brew_action()

	if phase == Phase.WON:
		result["game_ended"] = "won"
	elif phase == Phase.LOST:
		result["game_ended"] = "lost"

	return result


func get_nearest_station() -> String:
	var cfg := get_level_config()
	var has_pastry := bool(cfg["has_pastry"])
	var best_id := ""
	var best_dist := INTERACT_RADIUS
	for id in STATION_POSITIONS.keys():
		if id == "bin_pastry" and not has_pastry:
			continue
		var dist := _distance_to_station(id)
		if dist <= best_dist:
			best_dist = dist
			best_id = id
	return best_id


func _distance_to_station(station_id: String) -> float:
	if station_id == "service_counter":
		var clamped_z := clampf(barista_pos.z, -2.2, 2.2)
		var closest := Vector3(4.6, 0.0, clamped_z)
		return Vector2(barista_pos.x - closest.x, barista_pos.z - closest.z).length()
	var pos: Vector3 = STATION_POSITIONS[station_id]
	return Vector2(barista_pos.x - pos.x, barista_pos.z - pos.z).length()


func _count_station_item(item_name: String) -> int:
	var c := 0
	for x in station_ingredients:
		if x == item_name:
			c += 1
	return c


func try_primary_action() -> Dictionary:
	if phase != Phase.PLAYING or time_remaining <= 0.0:
		return {"ok": false, "event": "frozen", "message": ""}

	var station := get_nearest_station()
	if station == "":
		return {"ok": false, "event": "invalid", "message": "İstasyona yaklaş!"}

	if station == "trash_bin":
		if held_item != "":
			var discarded := held_item
			held_item = ""
			return {"ok": true, "event": "trash", "pitch": 0.70, "item": discarded}
		return {"ok": false, "event": "invalid", "message": "Çöpe atılacak ürün yok!"}

	if station in ["bin_beans", "bin_milk", "bin_cookie", "bin_pastry"]:
		var item_name := ""
		match station:
			"bin_beans": item_name = "Kahve Çekirdeği"
			"bin_milk": item_name = "Süt"
			"bin_cookie": item_name = "Kurabiye"
			"bin_pastry": item_name = "Pasta"
		if held_item == "":
			held_item = item_name
			return {"ok": true, "event": "pickup", "pitch": 1.0, "item": item_name}
		elif held_item == item_name:
			held_item = ""
			return {"ok": true, "event": "return_item", "pitch": 0.88, "item": item_name}
		else:
			return {"ok": false, "event": "invalid", "message": "Elin dolu!"}

	if station == "brew_station":
		if station_brewing:
			return {"ok": false, "event": "invalid", "message": "Demleme sürüyor!"}
		if station_finished_drink != "":
			if held_item == "":
				var drink := station_finished_drink
				station_finished_drink = ""
				held_item = drink
				return {"ok": true, "event": "pickup_drink", "pitch": 1.05, "item": drink}
			return {"ok": false, "event": "invalid", "message": "Elin dolu!"}
		if held_item == "Kahve Çekirdeği":
			if _count_station_item("Kahve Çekirdeği") >= 1:
				return {"ok": false, "event": "invalid", "message": "Çekirdek zaten var!"}
			station_ingredients.append("Kahve Çekirdeği")
			held_item = ""
			return {"ok": true, "event": "place_ingredient", "pitch": 0.92, "item": "Kahve Çekirdeği"}
		elif held_item == "Süt":
			var max_milk := 2 if current_level >= 2 else 1
			if _count_station_item("Süt") >= max_milk:
				return {"ok": false, "event": "invalid", "message": "Yeterli süt var!"}
			station_ingredients.append("Süt")
			held_item = ""
			return {"ok": true, "event": "place_ingredient", "pitch": 0.92, "item": "Süt"}
		elif held_item == "" and station_ingredients.size() > 0:
			var recovered: String = station_ingredients.pop_back()
			held_item = recovered
			return {"ok": true, "event": "pickup", "pitch": 1.0, "item": recovered}
		elif held_item == "":
			return {"ok": false, "event": "invalid", "message": "Önce malzeme al!"}
		else:
			return {"ok": false, "event": "invalid", "message": "Bu istasyona konmaz!"}

	if station == "service_counter":
		if held_item == "":
			combo_streak = 0
			return {"ok": false, "event": "invalid", "message": "Elin boş!"}
		if held_item == "Kahve Çekirdeği" or held_item == "Süt":
			combo_streak = 0
			return {"ok": false, "event": "invalid", "message": "Önce demle!"}

		var match_idx := -1
		var best_patience_ratio := -1.0
		for i in range(active_orders.size()):
			var entry: Dictionary = active_orders[i]
			if str(entry["recipe"]) == held_item:
				var ratio := float(entry["patience"]) / maxf(1.0, float(entry["max_patience"]))
				if ratio > best_patience_ratio:
					best_patience_ratio = ratio
					match_idx = i

		if match_idx == -1:
			combo_streak = 0
			return {"ok": false, "event": "invalid", "message": "Yanlış ürün!"}

		var served_item := held_item
		active_orders.remove_at(match_idx)
		_refill_active_orders()
		held_item = ""
		orders_served += 1

		var is_combo := (combo_streak >= 1 and time_since_last_serve <= COMBO_WINDOW)
		combo_streak = mini(combo_streak + 1, MAX_COMBO_MULT) if is_combo else 1
		var combo_bonus := (combo_streak - 1) * COMBO_STEP_POINTS
		var tip_bonus := FAST_TIP_POINTS if best_patience_ratio >= FAST_TIP_RATIO else 0
		var rush_bonus := RUSH_BONUS_POINTS if rush_hour_active else 0
		var gained := BASE_ORDER_POINTS + combo_bonus + tip_bonus + rush_bonus
		time_since_last_serve = 0.0
		score += gained

		if orders_served >= total_orders:
			phase = Phase.WON
			station_brewing = false

		return {
			"ok": true,
			"event": "serve",
			"item": served_item,
			"points": gained,
			"is_combo": is_combo,
			"combo_mult": combo_streak,
			"tip_bonus": tip_bonus,
			"rush_bonus": rush_bonus,
		}

	return {"ok": false, "event": "invalid", "message": "İstasyona yaklaş!"}


func try_brew_action() -> Dictionary:
	if phase != Phase.PLAYING or time_remaining <= 0.0:
		return {"ok": false, "event": "frozen", "message": ""}

	var station := get_nearest_station()
	if station != "brew_station":
		return {"ok": false, "event": "invalid", "message": "Demleme istasyonuna yaklaş!"}

	if station_brewing:
		return {"ok": false, "event": "invalid", "message": "Demleme zaten sürüyor!"}
	if station_finished_drink != "":
		return {"ok": false, "event": "invalid", "message": "Önce hazır içeceği al!"}

	var beans := _count_station_item("Kahve Çekirdeği")
	var milks := _count_station_item("Süt")
	if beans >= 1 and milks >= 2:
		station_brewing = true
		station_brew_target = "Kapuçino"
		station_brew_timer = 0.0
		return {"ok": true, "event": "brew_start", "target": "Kapuçino"}
	elif beans >= 1 and milks == 1:
		station_brewing = true
		station_brew_target = "Latte"
		station_brew_timer = 0.0
		return {"ok": true, "event": "brew_start", "target": "Latte"}
	elif beans >= 1:
		station_brewing = true
		station_brew_target = "Espresso"
		station_brew_timer = 0.0
		return {"ok": true, "event": "brew_start", "target": "Espresso"}
	else:
		return {"ok": false, "event": "invalid", "message": "Malzeme eksik!"}
