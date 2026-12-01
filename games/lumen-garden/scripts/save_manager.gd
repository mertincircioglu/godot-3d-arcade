class_name SaveManager
extends RefCounted

const DEFAULT_PATH := "user://save.cfg"

var save_path: String = DEFAULT_PATH
var unlocked_level: int = 1
var best_stars: Array[int] = [0, 0, 0]
var best_scores: Array[int] = [0, 0, 0]


func _init(p_path: String = DEFAULT_PATH) -> void:
	save_path = p_path
	load_data()


func load_data() -> void:
	unlocked_level = 1
	best_stars = [0, 0, 0]
	best_scores = [0, 0, 0]

	var cfg := ConfigFile.new()
	var err := cfg.load(save_path)
	if err != OK:
		return

	unlocked_level = clampi(int(cfg.get_value("progress", "unlocked_level", 1)), 1, 3)
	for i in range(3):
		best_stars[i] = clampi(int(cfg.get_value("level_%d" % i, "best_stars", 0)), 0, 3)
		best_scores[i] = maxi(0, int(cfg.get_value("level_%d" % i, "best_score", 0)))


func save_data() -> int:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "unlocked_level", unlocked_level)
	for i in range(3):
		cfg.set_value("level_%d" % i, "best_stars", best_stars[i])
		cfg.set_value("level_%d" % i, "best_score", best_scores[i])
	return cfg.save(save_path)


func record_level_win(level_index: int, stars: int, score: int) -> bool:
	var idx := clampi(level_index, 0, 2)
	var is_new_record := score > best_scores[idx]
	if stars > best_stars[idx]:
		best_stars[idx] = clampi(stars, 0, 3)
	if is_new_record:
		best_scores[idx] = score
	if stars >= 1 and idx + 2 > unlocked_level:
		unlocked_level = mini(3, idx + 2)
	save_data()
	return is_new_record


func is_level_unlocked(level_index: int) -> bool:
	return (level_index + 1) <= unlocked_level


func reset_progress() -> void:
	unlocked_level = 1
	best_stars = [0, 0, 0]
	best_scores = [0, 0, 0]
	save_data()
