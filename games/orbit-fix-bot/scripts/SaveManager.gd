class_name SaveManager
extends RefCounted
## Persistent save/load manager using ConfigFile at user://save.cfg (desktop + web safe).

const DEFAULT_SAVE_PATH := "user://save.cfg"
const TOTAL_LEVELS := 3

var save_path: String = DEFAULT_SAVE_PATH
var _stars: Dictionary = {1: 0, 2: 0, 3: 0}
var _best_scores: Dictionary = {1: 0, 2: 0, 3: 0}


func _init(custom_path: String = DEFAULT_SAVE_PATH) -> void:
	save_path = custom_path
	load_data()


func load_data() -> void:
	_stars = {1: 0, 2: 0, 3: 0}
	_best_scores = {1: 0, 2: 0, 3: 0}
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return
	for lvl in range(1, TOTAL_LEVELS + 1):
		var section := "level_%d" % lvl
		_stars[lvl] = clampi(int(cfg.get_value(section, "stars", 0)), 0, 3)
		_best_scores[lvl] = maxi(0, int(cfg.get_value(section, "best_score", 0)))


func save_data() -> int:
	var cfg := ConfigFile.new()
	for lvl in range(1, TOTAL_LEVELS + 1):
		var section := "level_%d" % lvl
		cfg.set_value(section, "stars", _stars.get(lvl, 0))
		cfg.set_value(section, "best_score", _best_scores.get(lvl, 0))
	return cfg.save(save_path)


func get_stars(level_num: int) -> int:
	return int(_stars.get(level_num, 0))


func get_best_score(level_num: int) -> int:
	return int(_best_scores.get(level_num, 0))


func is_level_unlocked(level_num: int) -> bool:
	if level_num <= 1:
		return true
	if level_num > TOTAL_LEVELS:
		return false
	return get_stars(level_num - 1) >= 1


func record_result(level_num: int, score: int, stars_earned: int) -> bool:
	var prev_best := get_best_score(level_num)
	var is_new_record := score > prev_best
	if is_new_record:
		_best_scores[level_num] = score
	if stars_earned > get_stars(level_num):
		_stars[level_num] = clampi(stars_earned, 0, 3)
	save_data()
	return is_new_record


func clear_all() -> void:
	_stars = {1: 0, 2: 0, 3: 0}
	_best_scores = {1: 0, 2: 0, 3: 0}
	save_data()
