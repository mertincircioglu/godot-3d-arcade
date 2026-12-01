class_name SaveData
extends RefCounted

const DEFAULT_PATH := "user://save.cfg"

var save_path: String = DEFAULT_PATH
var best_scores: Dictionary = {1: 0, 2: 0, 3: 0}
var best_stars: Dictionary = {1: 0, 2: 0, 3: 0}
var selected_upgrade: String = ""


func _init(p_path: String = DEFAULT_PATH) -> void:
	save_path = p_path
	load_data()


func load_data() -> void:
	best_scores = {1: 0, 2: 0, 3: 0}
	best_stars = {1: 0, 2: 0, 3: 0}
	selected_upgrade = ""
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return
	for lvl in [1, 2, 3]:
		var sec := "level_%d" % lvl
		best_scores[lvl] = int(cfg.get_value(sec, "best_score", 0))
		best_stars[lvl] = clampi(int(cfg.get_value(sec, "stars", 0)), 0, 3)
	selected_upgrade = str(cfg.get_value("upgrades", "selected", ""))


func save_data() -> int:
	var cfg := ConfigFile.new()
	for lvl in [1, 2, 3]:
		var sec := "level_%d" % lvl
		cfg.set_value(sec, "best_score", int(best_scores.get(lvl, 0)))
		cfg.set_value(sec, "stars", int(best_stars.get(lvl, 0)))
	cfg.set_value("upgrades", "selected", selected_upgrade)
	return cfg.save(save_path)


func get_best_score(level_idx: int) -> int:
	return int(best_scores.get(level_idx, 0))


func get_stars(level_idx: int) -> int:
	return int(best_stars.get(level_idx, 0))


func is_level_unlocked(level_idx: int) -> bool:
	if level_idx <= 1:
		return true
	return get_stars(level_idx - 1) >= 1


func set_upgrade(upgrade_id: String) -> void:
	if upgrade_id in ["", "fast_brew", "fast_move", "extra_patience"]:
		selected_upgrade = upgrade_id
		save_data()


func record_level_win(level_idx: int, score: int, stars: int) -> bool:
	var prev_best := get_best_score(level_idx)
	var is_new_record := score > prev_best
	if is_new_record:
		best_scores[level_idx] = score
	if stars > get_stars(level_idx):
		best_stars[level_idx] = clampi(stars, 1, 3)
	save_data()
	return is_new_record
