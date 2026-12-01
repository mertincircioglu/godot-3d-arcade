class_name SaveManager
extends RefCounted

const DEFAULT_SAVE_PATH := "user://save.cfg"

var save_path: String = DEFAULT_SAVE_PATH
var best_scores: Dictionary = {1: 0, 2: 0, 3: 0}
var best_stars: Dictionary = {1: 0, 2: 0, 3: 0}


func _init(custom_path: String = DEFAULT_SAVE_PATH) -> void:
	save_path = custom_path
	load_data()


func load_data() -> void:
	best_scores = {1: 0, 2: 0, 3: 0}
	best_stars = {1: 0, 2: 0, 3: 0}
	var cfg := ConfigFile.new()
	var err := cfg.load(save_path)
	if err != OK:
		return
	for lvl: int in [1, 2, 3]:
		var sec := "level_%d" % lvl
		best_scores[lvl] = int(cfg.get_value(sec, "best_score", 0))
		best_stars[lvl] = clampi(int(cfg.get_value(sec, "best_stars", 0)), 0, 3)


func save_data() -> Error:
	var cfg := ConfigFile.new()
	for lvl: int in [1, 2, 3]:
		var sec := "level_%d" % lvl
		cfg.set_value(sec, "best_score", int(best_scores.get(lvl, 0)))
		cfg.set_value(sec, "best_stars", int(best_stars.get(lvl, 0)))
	return cfg.save(save_path)


func is_level_unlocked(level_index: int) -> bool:
	if level_index <= 1:
		return true
	return get_best_stars(level_index - 1) >= 1


func get_best_score(level_index: int) -> int:
	return int(best_scores.get(level_index, 0))


func get_best_stars(level_index: int) -> int:
	return int(best_stars.get(level_index, 0))


func record_level_result(level_index: int, final_score: int, stars: int) -> bool:
	var prev_score := get_best_score(level_index)
	var prev_stars := get_best_stars(level_index)
	var is_new_record := final_score > prev_score
	if is_new_record:
		best_scores[level_index] = final_score
	if stars > prev_stars:
		best_stars[level_index] = clampi(stars, 0, 3)
	if is_new_record or stars > prev_stars:
		save_data()
	return is_new_record


func clear_all() -> void:
	best_scores = {1: 0, 2: 0, 3: 0}
	best_stars = {1: 0, 2: 0, 3: 0}
	save_data()
