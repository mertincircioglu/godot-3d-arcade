extends SceneTree

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("ASSERT FAILED: " + msg)


func _initialize() -> void:
	call_deferred("_run_all_tests")


func _run_all_tests() -> void:
	var created_audio_mgr := false
	var audio_mgr := root.get_node_or_null("AudioManager")
	if audio_mgr == null:
		var am_script := load("res://scripts/audio_manager.gd") as GDScript
		audio_mgr = am_script.new()
		audio_mgr.name = "AudioManager"
		root.add_child(audio_mgr)
		created_audio_mgr = true
	_assert(audio_mgr != null, "AudioManager autoload must exist")
	if audio_mgr != null:
		audio_mgr.reload_streams()
		_assert(audio_mgr.has_all_streams(), "All 14 synthesized WAV streams must load cleanly; loaded: " + str(audio_mgr.get_loaded_sound_ids().size()))

	var main_scene := load("res://scenes/Main.tscn") as PackedScene
	_assert(main_scene != null, "Main.tscn must load")
	if main_scene == null:
		quit(1)
		return
	var game := main_scene.instantiate() as MainGame
	if game == null:
		quit(1)
		return
	root.add_child(game)

	await process_frame
	await process_frame
	game.set_physics_process(false)

	# Isolate save file for deterministic test run
	var test_save_path := "user://test_sky_save.cfg"
	game.save_manager = SaveManager.new(test_save_path)
	game.save_manager.clear_all()
	game.show_title_menu()

	# 1) Initial menu, 3 levels, unlock state & star calculation
	_assert(game.state == MainGame.GameState.TITLE, "Initial state must be TITLE")
	_assert(GameConstants.LEVELS.size() == 3, "Must define exactly 3 levels")
	_assert(game.save_manager.is_level_unlocked(1), "Level 1 must be unlocked by default")
	_assert(not game.save_manager.is_level_unlocked(2), "Level 2 must be locked before Level 1 earned >=1 star")
	_assert(not game.save_manager.is_level_unlocked(3), "Level 3 must be locked before Level 2 earned >=1 star")
	_assert(not game.start_level(2), "Cannot start locked Level 2")
	_assert(GameConstants.calculate_stars(1, 500, false) == 0, "Loss must give 0 stars")
	_assert(GameConstants.calculate_stars(1, 600, true) == 1, "Level 1 win below 2-star threshold gives 1 star")
	_assert(GameConstants.calculate_stars(1, 750, true) == 2, "Level 1 win >=720 gives 2 stars")
	_assert(GameConstants.calculate_stars(1, 950, true) == 3, "Level 1 win >=920 gives 3 stars")

	# 2) Start Level 1 & test movement, fixed Y, bounds, pause/resume, disabled wind drone
	_assert(game.start_level(1), "Starting Level 1 must succeed")
	_assert(game.state == MainGame.GameState.PLAYING, "State after start must be PLAYING")
	_assert(not audio_mgr.get_player("skiff_wind_loop").playing, "Continuous skiff_wind_loop drone must stay disabled in PLAYING")
	_assert(game.fuel == 100 and game.score == 0 and game.delivered_count == 0, "Level 1 initial stats must be 100 fuel, 0 score, 0 delivered")
	_assert(game.target_deliveries == 4, "Level 1 target_deliveries must be 4")

	var start_pos := game.world.skiff.position
	Input.action_press("move_right")
	for i: int in range(20):
		game.step_game(0.05)
	Input.action_release("move_right")
	_assert(game.world.skiff.position.distance_to(start_pos) > 1.0, "Skiff must move when move_right held")
	_assert(not audio_mgr.get_player("skiff_wind_loop").playing, "Continuous skiff_wind_loop drone must stay disabled while moving")
	_assert(is_equal_approx(game.world.skiff.position.y, GameConstants.SKIFF_HOVER_Y), "Skiff Y must stay fixed at 0.6")

	# Pause freezes movement & timer
	var pre_pause_time := game.time_remaining
	var pre_pause_pos := game.world.skiff.position
	game.pause_game()
	_assert(game.state == MainGame.GameState.PAUSED, "pause_game must enter PAUSED state")
	Input.action_press("move_left")
	game.step_game(0.5)
	Input.action_release("move_left")
	_assert(is_equal_approx(game.time_remaining, pre_pause_time), "Timer must not tick while PAUSED")
	_assert(game.world.skiff.position == pre_pause_pos, "Skiff must not move while PAUSED")
	game.resume_game()
	_assert(game.state == MainGame.GameState.PLAYING, "resume_game must return to PLAYING")

	# Arena bounds clamp
	Input.action_press("move_up")
	Input.action_press("move_right")
	for i: int in range(100):
		game.step_game(0.05)
	Input.action_release("move_up")
	Input.action_release("move_right")
	_assert(absf(game.world.skiff.position.x) <= GameConstants.ARENA_HALF_EXTENT + 0.001, "Skiff X must stay within bounds")
	_assert(absf(game.world.skiff.position.z) <= GameConstants.ARENA_HALF_EXTENT + 0.001, "Skiff Z must stay within bounds")
	game.step_game(0.02)

	# 3) Manual Space pickup, anti-hold, return/swap at central pier (no double score), manual E delivery & COMBO x2
	game.world.skiff.position = Vector3(-2.05, GameConstants.SKIFF_HOVER_Y, 0.1)
	Input.action_press("pickup")
	game.step_game(0.016)
	_assert(game.carried_parcel == "red" and game.score == 50, "Space just_pressed picks up Red (+50)")
	await process_frame
	game.step_game(0.016)
	Input.action_release("pickup")
	_assert(game.score == 50, "Holding Space must not repeat pickup")

	# Anti-softlock: return Red parcel at central pier with Space, re-pick Red -> NO double score!
	_assert(game.try_pickup(), "Pressing Space near central pier while carrying must return parcel to pad")
	_assert(game.carried_parcel == "" and ("red" in game.waiting_parcels), "Returned parcel must be back in waiting_parcels")
	_assert(game.try_pickup(), "Re-picking returned Red parcel must succeed")
	_assert(game.carried_parcel == "red" and game.score == 50, "Re-picking returned parcel must NOT award double pickup score")

	# Deliver Red (+100, combo=1, fuel=50)
	game.world.skiff.position = Vector3(-8.0, GameConstants.SKIFF_HOVER_Y, 0.0)
	Input.action_press("deliver")
	game.step_game(0.016)
	Input.action_release("deliver")
	_assert(game.delivered_count == 1 and game.score == 150 and game.fuel == 50 and game.combo_count == 1, "1st delivery: 1/4, 150 pts, 50 fuel, combo 1")

	# Pick up & Deliver Green quickly -> KOMBO x2 (+150 delivery = +50 pickup + 150 delivery -> total 350)
	game.world.skiff.position = Vector3(0.0, GameConstants.SKIFF_HOVER_Y, -2.05)
	_assert(game.try_pickup(), "Pick up Green parcel")
	game.world.skiff.position = Vector3(0.0, GameConstants.SKIFF_HOVER_Y, -8.0)
	_assert(game.try_deliver(), "Deliver Green parcel within combo window")
	_assert(game.combo_count == 2, "Quick 2nd delivery must raise combo to x2")
	_assert(game.score == 350 and game.fuel == 0 and game.delivered_count == 2, "Combo x2 delivery must award +150 (total 350, fuel 0)")

	# 4) Invalid delivery (low fuel) resets combo & plays ONLY invalid_warning
	audio_mgr.get_player("delivery_chime").stop()
	audio_mgr.get_player("combo_chime").stop()
	game.world.skiff.position = Vector3(0.0, GameConstants.SKIFF_HOVER_Y, 2.05)
	_assert(game.try_pickup(), "Pick up Purple parcel")
	game.world.skiff.position = Vector3(0.0, GameConstants.SKIFF_HOVER_Y, 8.0)
	_assert(not game.try_deliver(), "Delivery with 0 fuel must fail")
	_assert(game.combo_count == 0, "Invalid action must reset combo")
	_assert(not audio_mgr.get_player("delivery_chime").playing and not audio_mgr.get_player("combo_chime").playing, "Invalid action must NEVER play success chime")

	# 5) Collectible power-ups (Tailwind + Star)
	var pre_boost_score := game.score
	game.spawn_powerup("tailwind", Vector3(4.5, 0.65, 4.5))
	game.world.skiff.position = Vector3(4.5, GameConstants.SKIFF_HOVER_Y, 4.5)
	game.step_game(0.05)
	_assert(game.boost_timer > 5.0, "Tailwind power-up must activate boost_timer")
	_assert(game.fuel == GameConstants.TAILWIND_FUEL_BONUS, "Tailwind power-up must grant +25 fuel")
	_assert(game.score == pre_boost_score + GameConstants.TAILWIND_SCORE_BONUS, "Tailwind power-up must grant +75 score")

	var pre_star_score := game.score
	game.spawn_powerup("star", Vector3(-4.5, 0.65, 4.5))
	game.world.skiff.position = Vector3(-4.5, GameConstants.SKIFF_HOVER_Y, 4.5)
	game.step_game(0.05)
	_assert(game.score == pre_star_score + GameConstants.STAR_SCORE_BONUS, "Golden Star power-up must grant +100 score")

	# 6) 2.0s central recharge
	game.world.skiff.position = Vector3(0.0, GameConstants.SKIFF_HOVER_Y, 0.0)
	game.step_game(0.05)
	for i: int in range(42):
		game.step_game(0.05)
	_assert(game.fuel == 100, "2.0s stationary at center must refill fuel to 100")

	# 7) Complete Level 1 -> WIN, stars >= 1, save to disk & unlock Level 2!
	game.world.skiff.position = Vector3(0.0, GameConstants.SKIFF_HOVER_Y, 8.0)
	_assert(game.try_deliver(), "Deliver Purple")
	game.world.skiff.position = Vector3(2.05, GameConstants.SKIFF_HOVER_Y, 0.0)
	_assert(game.try_pickup(), "Pick up Yellow")
	game.world.skiff.position = Vector3(8.0, GameConstants.SKIFF_HOVER_Y, 0.0)
	_assert(game.try_deliver(), "Deliver Yellow -> Level 1 WIN")
	_assert(game.state == MainGame.GameState.WON, "4/4 delivered must WIN Level 1")
	_assert(game.earned_stars >= 1, "Winning Level 1 must award at least 1 star")

	# Verify persistent ConfigFile reload from disk
	var reloaded_save := SaveManager.new(test_save_path)
	_assert(reloaded_save.get_best_stars(1) >= 1, "SaveManager must persist Level 1 stars to user://save.cfg")
	_assert(reloaded_save.get_best_score(1) == game.score, "SaveManager must persist Level 1 best score")
	_assert(reloaded_save.is_level_unlocked(2), "Completing Level 1 must unlock Level 2")

	# 8) Level 2: Wind Currents push skiff outside recharge buffer, wind-free inside recharge zone
	_assert(game.start_level(2), "Level 2 must now be unlocked and startable")
	_assert(game.target_deliveries == 6, "Level 2 must require 6 deliveries")
	_assert(game.world.get_wind_force_at(Vector3(0.0, GameConstants.SKIFF_HOVER_Y, 0.0)) == Vector3.ZERO, "Center recharge zone must be strictly wind-free")
	_assert(game.world.get_wind_force_at(Vector3(2.5, GameConstants.SKIFF_HOVER_Y, 0.0)) == Vector3.ZERO, "Recharge buffer (RECHARGE_RANGE+1.2) must be wind-free")
	var wind_center := Vector3(-4.2, GameConstants.SKIFF_HOVER_Y, -4.2)
	game.world.skiff.position = wind_center
	game.step_game(0.25)
	_assert(game.world.skiff.position.distance_to(wind_center) > 0.3, "Level 2 wind current must push skiff when inside lane")

	# 9) Level 3: Unlock & test Storm Lightning safe distance + strike (-25 fuel) + t=0 tie loss
	for lp: Vector3 in GameConstants.LIGHTNING_CANDIDATE_POINTS:
		var lp_dist := Vector2(lp.x, lp.z).length()
		_assert(lp_dist > GameConstants.RECHARGE_RANGE + 1.5, "Lightning point must be outside RECHARGE_RANGE + 1.5: " + str(lp))
	game.save_manager.record_level_result(2, 1200, 2)
	_assert(game.save_manager.is_level_unlocked(3), "Earning stars on Level 2 must unlock Level 3")
	_assert(game.start_level(3), "Level 3 must start")
	_assert(game.target_deliveries == 8, "Level 3 must require 8 deliveries")

	var strike_pos := Vector3(5.0, 0.0, 0.0)
	game.world.skiff.position = Vector3(5.0, GameConstants.SKIFF_HOVER_Y, 0.0)
	game.fuel = 100
	game.start_lightning_warning_at(strike_pos)
	for i: int in range(42):
		game.step_game(0.05)
	_assert(game.fuel == 100 - GameConstants.LIGHTNING_FUEL_PENALTY, "Lightning strike inside radius must deduct 25 fuel")

	# Tie-loss rule (t=0 simultaneously with deliver)
	game.time_remaining = 0.05
	Input.action_press("deliver")
	game.step_game(0.05)
	Input.action_release("deliver")
	_assert(game.state == MainGame.GameState.LOST, "Timer hitting 0 simultaneously with action must LOSE")

	# 10) Audio bus mute/volume & no stacked players on restarts
	audio_mgr.set_master_volume_percent(45.0)
	audio_mgr.set_muted(true)
	_assert(AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")), "Master bus must mute")
	_assert(is_equal_approx(audio_mgr.get_master_volume_percent(), 45.0), "Mute must preserve volume percent")
	audio_mgr.set_muted(false)
	var child_count_before: int = audio_mgr.get_child_count()
	for r: int in range(4):
		game.restart_game()
	_assert(audio_mgr.get_child_count() == child_count_before, "Repeated restarts must not accumulate AudioStreamPlayer nodes")

	# Cleanup temporary test save file
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save_path))

	game.queue_free()
	if created_audio_mgr and audio_mgr != null:
		audio_mgr.queue_free()
	await process_frame

	if _failures.is_empty():
		print("ALL TESTS PASSED (10/10 suites — 3 levels, stars, save, combos, power-ups, wind, lightning, pause, 14 WAVs)")
		quit(0)
	else:
		print("TEST FAILURES: ", _failures.size())
		for f: String in _failures:
			print(" - ", f)
		quit(1)
