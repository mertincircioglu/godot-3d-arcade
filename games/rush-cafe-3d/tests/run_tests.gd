extends SceneTree

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("ASSERT FAILED: " + msg)


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== Rush Cafe 3D Phase 3 Headless Tests ===")
	await _test_scene_and_audio_assets()
	_test_movement_and_bounds()
	_test_manual_pickup_brew_and_new_recipes()
	_test_invalid_actions_and_patience_reset()
	_test_three_levels_stars_combos_and_rush()
	_test_powerup_and_upgrades()
	_test_pause_freeze()
	_test_save_and_unlock_persistence()
	_test_loss_and_tie_at_zero()
	_test_trash_bin_and_softlock_recovery()
	_test_full_restart_and_audio_controls()

	if _failures.is_empty():
		print("ALL TESTS PASSED (11/11 suites)")
		quit(0)
	else:
		print("TESTS FAILED (%d failures):" % _failures.size())
		for f in _failures:
			print(" - " + f)
		quit(1)


func _test_scene_and_audio_assets() -> void:
	var packed := load("res://scenes/Main.tscn") as PackedScene
	_assert(packed != null, "Main.tscn failed to load")
	var inst := packed.instantiate()
	root.add_child(inst)
	await process_frame

	var world := inst.get_node_or_null("CafeWorld") as CafeWorld
	var hud := inst.get_node_or_null("CafeHUD") as CafeHUD
	_assert(world != null, "CafeWorld missing in Main.tscn")
	_assert(hud != null, "CafeHUD missing in Main.tscn")

	var cam := world.get_node_or_null("OrthoCamera") as Camera3D
	_assert(cam != null and cam.projection == Camera3D.PROJECTION_ORTHOGONAL, "Orthographic camera missing")
	var light := world.get_node_or_null("SunLight") as DirectionalLight3D
	_assert(light != null and light.shadow_enabled, "DirectionalLight3D with shadow missing")

	var audio_mgr := root.get_node_or_null("AudioManager")
	_assert(audio_mgr != null, "AudioManager autoload missing")
	audio_mgr.reload_streams()
	var missing: Array[String] = audio_mgr.get_missing_streams()
	_assert(missing.is_empty(), "Missing WAV streams: " + ", ".join(missing))
	_assert(audio_mgr.get_player_count() == 14, "Expected 14 audio players, got %d" % audio_mgr.get_player_count())
	_assert(AudioServer.get_bus_index("Ambience") >= 0, "Ambience bus missing")
	_assert(AudioServer.get_bus_index("SFX") >= 0, "SFX bus missing")
	_assert(AudioServer.get_bus_index("UI") >= 0, "UI bus missing")
	var master_idx := AudioServer.get_bus_index("Master")
	_assert(AudioServer.get_bus_effect_count(master_idx) >= 1, "Master AudioEffectLimiter missing")

	inst.queue_free()
	await process_frame
	await process_frame


func _test_movement_and_bounds() -> void:
	var rules := CafeRules.new()
	rules.start_level(1)
	for _i in range(120):
		rules.step_frame(0.05, Vector2(-1.0, -1.0), false, false)
	_assert(is_equal_approx(rules.barista_pos.y, 0.0), "Barista height must stay fixed at Y=0")
	_assert(rules.barista_pos.x >= CafeRules.FLOOR_MIN.x - 0.001, "Barista left X bound violated")
	_assert(rules.barista_pos.z >= CafeRules.FLOOR_MIN.y - 0.001, "Barista top Z bound violated")

	for _i in range(120):
		rules.step_frame(0.05, Vector2(1.0, 1.0), false, false)
	_assert(rules.barista_pos.x <= CafeRules.FLOOR_MAX.x + 0.001, "Barista right X bound violated")
	_assert(rules.barista_pos.z <= CafeRules.FLOOR_MAX.y + 0.001, "Barista bottom Z bound violated")


func _test_manual_pickup_brew_and_new_recipes() -> void:
	var rules := CafeRules.new()
	rules.start_level(1)
	_assert(rules.score == 0 and is_equal_approx(rules.time_remaining, 90.0), "Day 1 initial score/time mismatch")
	_assert(rules.orders_served == 0 and rules.held_item == "", "Day 1 initial orders/held mismatch")
	_assert(rules.get_active_order_names() == ["Espresso", "Latte"], "Day 1 active orders mismatch")

	# Pick up Coffee Beans
	rules.barista_pos = Vector3(-3.3, 0.0, 3.1)
	var r1 := rules.step_frame(0.016, Vector2.ZERO, true, false)
	_assert(r1["action"]["ok"] and rules.held_item == "Kahve Çekirdeği", "Failed to pick up coffee beans")

	# Max 1 held item check
	rules.barista_pos = Vector3(-3.3, 0.0, 0.9)
	var r2 := rules.step_frame(0.016, Vector2.ZERO, true, false)
	_assert(not r2["action"]["ok"] and r2["action"]["message"] == "Elin dolu!", "Max 1 held item failed")

	# Place beans & brew Espresso (2.0s)
	rules.barista_pos = Vector3(-0.2, 0.0, -3.2)
	var r3 := rules.step_frame(0.016, Vector2.ZERO, true, false)
	_assert(r3["action"]["ok"] and rules.held_item == "", "Place beans failed")
	var r4 := rules.step_frame(0.016, Vector2.ZERO, false, true)
	_assert(r4["action"]["ok"] and rules.station_brewing and rules.station_brew_target == "Espresso", "Espresso brew start failed")

	# Extra E press & early Space press during brew must fail
	rules.step_frame(1.0, Vector2.ZERO, false, true)
	_assert(rules.station_brewing and rules.station_brew_timer < 1.5, "Extra E press sped up brew")
	var early := rules.step_frame(0.1, Vector2.ZERO, true, false)
	_assert(not early["action"]["ok"], "Early Space pickup during brew should fail")

	var fin := rules.step_frame(1.0, Vector2.ZERO, false, false)
	_assert(bool(fin["brew_completed"]) and rules.station_finished_drink == "Espresso", "2s brew did not complete")

	# Day 2 new recipes: Pasta (direct pickup) & Kapuçino (1 Bean + 2 Milk)
	rules.start_level(2)
	rules.barista_pos = Vector3(-3.3, 0.0, -3.5)
	var p_pick := rules.try_primary_action()
	_assert(p_pick["ok"] and rules.held_item == "Pasta", "Day 2 Pasta pickup failed")
	rules.held_item = ""

	rules.barista_pos = Vector3(-0.2, 0.0, -3.2)
	rules.station_ingredients = ["Kahve Çekirdeği", "Süt", "Süt"]
	var cap_start := rules.try_brew_action()
	_assert(cap_start["ok"] and rules.station_brew_target == "Kapuçino", "Kapuçino brew start failed")
	rules.step_frame(2.05, Vector2.ZERO, false, false)
	_assert(rules.station_finished_drink == "Kapuçino", "Kapuçino brew did not produce Kapuçino")


func _test_invalid_actions_and_patience_reset() -> void:
	var rules := CafeRules.new()
	rules.start_level(1)
	var audio_mgr := root.get_node("AudioManager")
	audio_mgr.clear_history()

	rules.barista_pos = Vector3(2.8, 0.0, 0.2)
	var bad1 := rules.try_primary_action()
	_assert(not bad1["ok"] and rules.score == 0, "Empty hand serve must give 0 pts")
	audio_mgr.play_invalid_warning()

	rules.held_item = "Kahve Çekirdeği"
	var bad2 := rules.try_primary_action()
	_assert(not bad2["ok"] and rules.score == 0, "Raw bean serve must fail")

	for ev in audio_mgr.played_history:
		_assert(ev == "invalid_warning", "Positive sound played on invalid action: " + ev)

	# Serve 1st order to gain combo_streak = 1, then drain patience to 0 -> combo resets!
	rules.held_item = "Espresso"
	var ok1 := rules.try_primary_action()
	_assert(ok1["ok"] and rules.combo_streak == 1, "First serve failed")
	rules.active_orders[0]["patience"] = 0.05
	var exp_step := rules.step_frame(0.1, Vector2.ZERO, false, false)
	_assert(bool(exp_step["patience_expired"]) and rules.combo_streak == 0, "Patience expiry must reset combo")


func _test_three_levels_stars_combos_and_rush() -> void:
	# Day 1 full win with fast tips & combos -> 3 stars!
	var r1 := CafeRules.new()
	r1.start_level(1)
	r1.barista_pos = Vector3(2.8, 0.0, 0.2)
	for item in ["Espresso", "Latte", "Espresso", "Kurabiye", "Latte"]:
		r1.held_item = item
		var s := r1.step_frame(1.0, Vector2.ZERO, true, false)
		_assert(s["action"]["ok"], "Day 1 serve failed for " + item)
	_assert(r1.phase == CafeRules.Phase.WON, "Day 1 should win after 5/5")
	_assert(r1.compute_stars() == 3, "Day 1 fast combo win should earn 3 stars, score=%d" % r1.score)

	# Day 3: 3 active cards + Rush Hour trigger
	var r3 := CafeRules.new()
	r3.start_level(3)
	_assert(r3.active_orders.size() == 3, "Day 3 must have 3 active order cards")
	r3.time_remaining = 44.5
	var rush_step := r3.step_frame(0.1, Vector2.ZERO, false, false)
	_assert(bool(rush_step["rush_started"]) and r3.rush_hour_active, "Day 3 Rush Hour did not trigger")


func _test_powerup_and_upgrades() -> void:
	var rules := CafeRules.new()
	rules.start_level(2, "fast_brew")
	_assert(is_equal_approx(rules.get_effective_brew_duration(), 1.5), "fast_brew upgrade should set brew to 1.5s")

	# Spawn Golden Bean power-up right on barista and collect
	rules.spawn_powerup_now(rules.barista_pos)
	var pu_step := rules.step_frame(0.05, Vector2.ZERO, false, false)
	_assert(bool(pu_step["powerup_collected"]) and rules.turbo_timer > 7.5, "Power-up collection failed")
	_assert(is_equal_approx(rules.get_effective_brew_duration(), 0.75), "Turbo + fast_brew should halve brew time to 0.75s")

	rules.start_level(2, "fast_move")
	_assert(rules.get_effective_move_speed() > CafeRules.BASE_MOVE_SPEED * 1.15, "fast_move upgrade failed")
	rules.start_level(2, "extra_patience")
	_assert(rules.get_effective_patience_max() > 40.0, "extra_patience upgrade failed")


func _test_pause_freeze() -> void:
	var rules := CafeRules.new()
	rules.start_level(1)
	var before_t := rules.time_remaining
	var before_pos := rules.barista_pos
	_assert(rules.toggle_pause() == true and rules.phase == CafeRules.Phase.PAUSED, "Pause toggle failed")
	var frozen := rules.step_frame(2.0, Vector2(1, 0), true, true)
	_assert(is_equal_approx(rules.time_remaining, before_t) and rules.barista_pos == before_pos, "Game must freeze while paused")
	_assert(not bool(frozen["moved"]) and frozen["action"].is_empty(), "Inputs must not execute while paused")
	_assert(rules.toggle_pause() == false and rules.phase == CafeRules.Phase.PLAYING, "Resume toggle failed")


func _test_save_and_unlock_persistence() -> void:
	var tmp_path := "user://test_rush_cafe_save.cfg"
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))

	var s1 := SaveData.new(tmp_path)
	_assert(s1.is_level_unlocked(1) and not s1.is_level_unlocked(2) and not s1.is_level_unlocked(3), "Initial unlock state wrong")

	var rec := s1.record_level_win(1, 690, 3)
	_assert(rec == true and s1.is_level_unlocked(2) and not s1.is_level_unlocked(3), "Level 2 should unlock after Day 1 win")
	s1.set_upgrade("fast_move")

	# Reload from disk and verify persistence
	var s2 := SaveData.new(tmp_path)
	_assert(s2.get_best_score(1) == 690 and s2.get_stars(1) == 3, "SaveData failed to persist score/stars")
	_assert(s2.is_level_unlocked(2) and s2.selected_upgrade == "fast_move", "SaveData failed to persist unlock/upgrade")

	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))


func _test_loss_and_tie_at_zero() -> void:
	var rules := CafeRules.new()
	rules.start_level(1)
	rules.time_remaining = 0.05
	var step := rules.step_frame(0.1, Vector2.ZERO, false, false)
	_assert(rules.phase == CafeRules.Phase.LOST and step["game_ended"] == "lost", "Should lose when timer hits 0")

	var tie := CafeRules.new()
	tie.start_level(1)
	tie.orders_served = 4
	tie.active_orders = [{"recipe": "Latte", "patience": 20.0, "max_patience": 42.0}]
	tie.upcoming_orders.clear()
	tie.held_item = "Latte"
	tie.barista_pos = Vector3(2.8, 0.0, 0.2)
	tie.time_remaining = 0.05
	var tie_step := tie.step_frame(0.05, Vector2.ZERO, true, false)
	_assert(tie.phase == CafeRules.Phase.LOST and tie_step["game_ended"] == "lost", "Tie at t=0 must resolve as LOST")
	_assert(tie.orders_served == 4, "5th order must not complete at t=0")


func _test_trash_bin_and_softlock_recovery() -> void:
	var rules := CafeRules.new()
	rules.start_level(1)
	rules.score = 100

	# 1. Empty hand at trash bin -> invalid warning
	rules.barista_pos = Vector3(2.6, 0.0, 4.1)
	var empty_res := rules.try_primary_action()
	_assert(not empty_res["ok"] and empty_res["message"] == "Çöpe atılacak ürün yok!", "Empty trash action should warn")

	# 2. Discard wrong raw ingredient at trash bin without score penalty
	rules.held_item = "Kahve Çekirdeği"
	var raw_res := rules.try_primary_action()
	_assert(raw_res["ok"] and raw_res["event"] == "trash" and rules.held_item == "" and rules.score == 100, "Raw ingredient trash discard failed")

	# 3. Pick up unwanted brewed drink from brew station and discard in trash bin
	rules.barista_pos = Vector3(-0.2, 0.0, -3.2)
	rules.station_finished_drink = "Espresso"
	var pick_unwanted := rules.try_primary_action()
	_assert(pick_unwanted["ok"] and rules.held_item == "Espresso" and rules.station_finished_drink == "", "Could not pick up unwanted brewed drink")
	rules.barista_pos = Vector3(2.6, 0.0, 4.1)
	var drink_res := rules.try_primary_action()
	_assert(drink_res["ok"] and drink_res["event"] == "trash" and rules.held_item == "" and rules.score == 100, "Brewed drink trash discard failed")

	# 4. Recover unbrewed ingredient from brew station when hands are empty
	rules.barista_pos = Vector3(-0.2, 0.0, -3.2)
	rules.station_ingredients = ["Süt"]
	var rec_ing := rules.try_primary_action()
	_assert(rec_ing["ok"] and rules.held_item == "Süt" and rules.station_ingredients.is_empty(), "Unbrewed ingredient recovery failed")


func _test_full_restart_and_audio_controls() -> void:
	var rules := CafeRules.new()
	rules.start_level(2)
	rules.score = 350
	rules.time_remaining = 12.0
	rules.orders_served = 3
	rules.held_item = "Latte"
	rules.station_brewing = true
	rules.turbo_timer = 4.0

	rules.restart_game()
	_assert(rules.phase == CafeRules.Phase.PLAYING, "Restart phase should be PLAYING")
	_assert(rules.score == 0 and is_equal_approx(rules.time_remaining, 95.0), "Restart score/time failed")
	_assert(rules.orders_served == 0 and rules.held_item == "" and rules.turbo_timer == 0.0, "Restart state reset failed")

	var audio_mgr := root.get_node("AudioManager")
	var initial_player_count: int = audio_mgr.get_player_count()
	audio_mgr.set_barista_moving(true, 0.2)
	_assert(not audio_mgr.is_move_loop_playing(), "Continuous movement drone loop must stay disabled")
	audio_mgr.start_brew_loop()
	audio_mgr.stop_all_gameplay_audio()
	_assert(audio_mgr.get_active_player_count() == 0, "Restart/stop must silence all gameplay audio")
	_assert(audio_mgr.get_player_count() == initial_player_count, "Audio players must not duplicate on restart")

	audio_mgr.set_muted(true)
	_assert(audio_mgr.is_muted(), "Mute toggle failed")
	audio_mgr.set_muted(false)
	audio_mgr.set_master_volume_percent(50.0)
	_assert(is_equal_approx(audio_mgr.get_volume_percent(), 50.0), "Volume control failed")
