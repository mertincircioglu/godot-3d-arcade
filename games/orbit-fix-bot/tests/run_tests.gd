extends SceneTree
## Comprehensive headless automated verification suite for Orbit Fix Bot (Phase 3: 3 waves, stars, save, combos, power-ups, hazards, pause, audio).

var _failures: Array[String] = []
var _pass_count: int = 0


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		printerr("[FAIL] ", msg)
	else:
		_pass_count += 1
		print("[PASS] ", msg)


func _assert_eq(actual: Variant, expected: Variant, msg: String) -> void:
	if actual != expected:
		var full := "%s (expected=%s, actual=%s)" % [msg, str(expected), str(actual)]
		_failures.append(full)
		printerr("[FAIL] ", full)
	else:
		_pass_count += 1
		print("[PASS] ", msg)


func _run_all() -> void:
	var packed: PackedScene = load("res://scenes/Main.tscn")
	_assert_true(packed != null, "Main.tscn loads cleanly")
	if packed == null:
		quit(1)
		return

	var main: Node = packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	# Isolate save file for deterministic tests
	var test_save := SaveManager.new("user://orbit_unit_test_save.cfg")
	test_save.clear_all()
	main.save_mgr = test_save

	var audio_mgr := root.get_node_or_null("AudioManager")
	_assert_true(audio_mgr != null, "AudioManager autoload present")
	_assert_true(audio_mgr.has_all_streams(), "All 16 .wav streams loaded (9 core + 7 Phase 3)")

	# Verify camera & 3D arena
	var cam: Camera3D = main.arena.camera
	_assert_true(cam != null and cam.projection == Camera3D.PROJECTION_ORTHOGONAL, "Fixed orthographic Camera3D active")
	_assert_true(main.arena.get_node_or_null("StationDeck") != null, "StationDeck built cleanly")
	_assert_true(main.arena.get_node_or_null("EarthHorizon3D") != null, "EarthHorizon3D backdrop present")

	# 1. SaveManager & Level unlock progression
	_assert_true(test_save.is_level_unlocked(1), "Wave 1 unlocked by default")
	_assert_true(not test_save.is_level_unlocked(2), "Wave 2 locked before Wave 1 >= 1 star")
	_assert_true(not test_save.is_level_unlocked(3), "Wave 3 locked before Wave 2 >= 1 star")

	var new_rec := test_save.record_result(1, 520, 2)
	_assert_true(new_rec, "First high score triggers new record")
	_assert_true(test_save.is_level_unlocked(2), "Earning >= 1 star in Wave 1 unlocks Wave 2")
	_assert_true(not test_save.is_level_unlocked(3), "Wave 3 remains locked until Wave 2 >= 1 star")

	# Reload persistence check
	var reloaded := SaveManager.new("user://orbit_unit_test_save.cfg")
	_assert_eq(reloaded.get_stars(1), 2, "SaveManager persists stars to disk")
	_assert_eq(reloaded.get_best_score(1), 520, "SaveManager persists best score to disk")
	_assert_true(reloaded.is_level_unlocked(2), "Reloaded SaveManager preserves Wave 2 unlock")
	test_save.clear_all()

	# 2. Wave 1 initial state & movement bounds + hover drone disabled
	main.start_game(1)
	_assert_eq(main.game_state, main.GameState.PLAYING, "start_game(1) enters PLAYING")
	_assert_true(not audio_mgr.is_hover_hum_playing(), "Continuous hover movement drone disabled during PLAYING")
	_assert_eq(main.arena.panels.size(), 3, "Wave 1 has 3 solar panels")
	_assert_eq(main.arena.get_cryo_pad_positions().size(), 1, "Wave 1 has 1 central cryo-pad")
	_assert_eq(int(round(main.oxygen_time)), 100, "Wave 1 oxygen timer starts at 100s")

	for _i in 45:
		main.step_simulation(0.05, Vector2(1.0, 1.0), false, false)
	_assert_true(not audio_mgr.is_hover_hum_playing(), "Hover movement drone stays silent while moving")
	_assert_true(absf(main.bot.position.x) <= 8.36 and absf(main.bot.position.z) <= 8.36, "Bot clamped inside ~20x20 deck bounds")
	_assert_true(is_equal_approx(main.bot.position.y, main.bot.HOVER_HEIGHT), "Bot maintains fixed hover height")

	# 3. Pause menu freezes simulation & resumes cleanly
	main.toggle_pause()
	_assert_eq(main.game_state, main.GameState.PAUSED, "toggle_pause enters PAUSED")
	var paused_ox: float = main.oxygen_time
	var paused_pos: Vector3 = main.bot.position
	main.step_simulation(1.0, Vector2(-1.0, 0.0), true, true)
	_assert_eq(main.oxygen_time, paused_ox, "Oxygen timer frozen while PAUSED")
	_assert_eq(main.bot.position, paused_pos, "Bot position frozen while PAUSED")
	main.toggle_pause()
	_assert_eq(main.game_state, main.GameState.PLAYING, "Second toggle_pause resumes PLAYING")

	# 4. Cryo-pad 2s motionless recharge + interruption + full guard
	main.bot.position = Vector3(0.0, main.bot.HOVER_HEIGHT, 0.0)
	main.bot.velocity_xz = Vector2.ZERO
	main.bot.is_moving = false
	for _i in 10:
		main.step_simulation(0.1, Vector2.ZERO, false, false)
	_assert_true(main.is_charging and main.coolant == 0, "Cryo charging active before 2.0s completes")
	main.step_simulation(0.1, Vector2(1.0, 0.0), false, false)
	_assert_true(not main.is_charging and is_zero_approx(main.cryo_timer), "Moving resets 2s cryo charge timer")
	main.bot.position = Vector3(0.0, main.bot.HOVER_HEIGHT, 0.0)
	for _i in 21:
		main.step_simulation(0.1, Vector2.ZERO, false, false)
	_assert_eq(main.coolant, 100, "2.0s motionless on cryo-pad fills coolant to 100")

	# 5. Manual extinguish, weld, combo multiplier, anti-repeat
	var p0: Node3D = main.arena.panels[0]
	var p1: Node3D = main.arena.panels[1]
	var p2: Node3D = main.arena.panels[2]
	main.bot.position = Vector3(p0.position.x, main.bot.HOVER_HEIGHT, p0.position.z)
	main.step_simulation(0.016, Vector2.ZERO, false, true)
	_assert_eq(p0.state, p0.State.BURNING, "E on burning panel rejected")
	_assert_eq(main.score, 0, "Invalid E gives 0 score")

	main.step_simulation(0.016, Vector2.ZERO, true, false)
	_assert_eq(p0.state, p0.State.EXTINGUISHED, "Space extinguishes Panel 0")
	_assert_eq(main.coolant, 50, "Normal extinguish costs 50 coolant")
	_assert_eq(main.score, 100, "First action awards 100 (x1)")
	_assert_eq(main.combo_count, 1, "Combo starts at x1")

	main.step_simulation(0.016, Vector2.ZERO, false, true)
	_assert_eq(p0.state, p0.State.REPAIRED, "E repairs Panel 0")
	_assert_eq(main.combo_count, 2, "Consecutive weld advances combo to x2")
	_assert_eq(main.score, 200, "Combo x2 weld awards +100 (total 200)")

	# Repeat E on repaired panel gives no extra score
	main.step_simulation(0.016, Vector2.ZERO, false, true)
	_assert_eq(main.score, 200, "Repeat E on repaired panel awards no extra score")

	# 6. Anti-softlock: 8s repair grace shield, EXTINGUISHED priority, spread reset on extinguish
	_assert_true(p0.is_protected_from_spread(), "Newly repaired Panel 0 has 8s fire-spread grace shield")
	main.bot.position = Vector3(0.0, main.bot.HOVER_HEIGHT, 0.0)
	main.fire_spread_timer = 0.0
	for _i in 60:
		main.step_simulation(0.1, Vector2.ZERO, false, false)
	_assert_eq(p0.state, p0.State.REPAIRED, "Protected repaired Panel 0 resists fire spread during 8s grace")

	# Extinguish Panel 1 and verify fire_spread_timer resets to 0.0, then spreads to EXTINGUISHED Panel 1 after 12s
	main.coolant = 100
	main.fire_spread_timer = 9.0
	main.bot.position = Vector3(p1.position.x, main.bot.HOVER_HEIGHT, p1.position.z)
	main.step_simulation(0.016, Vector2.ZERO, true, false)
	_assert_true(is_zero_approx(main.fire_spread_timer), "Extinguishing a burning panel resets fire_spread_timer to 0")

	main.bot.position = Vector3(0.0, main.bot.HOVER_HEIGHT, 0.0)
	for _i in 122:
		main.step_simulation(0.1, Vector2.ZERO, false, false)
	_assert_eq(p1.state, p1.State.BURNING, "Fire spread prioritizes EXTINGUISHED panel after 12s")
	_assert_eq(p0.state, p0.State.REPAIRED, "Repaired Panel 0 spared when EXTINGUISHED panel is targeted first")
	p0.set_panel_state(p0.State.BURNING)

	# 7. Power-ups: TURBO & DOUBLE_COOLANT
	main.arena.powerup.spawn_at(Vector3(2.0, 0.0, 2.0), PowerUpPickup.Kind.TURBO)
	main.bot.position = Vector3(2.0, main.bot.HOVER_HEIGHT, 2.0)
	main.step_simulation(0.016, Vector2.ZERO, false, false)
	_assert_true(main.turbo_timer > 7.5 and is_equal_approx(main.bot.speed_multiplier, 1.45), "TURBO pickup boosts bot speed to 1.45x")

	main.coolant = 0
	main.arena.powerup.spawn_at(Vector3(-2.0, 0.0, 2.0), PowerUpPickup.Kind.DOUBLE_COOLANT)
	main.bot.position = Vector3(-2.0, main.bot.HOVER_HEIGHT, 2.0)
	main.step_simulation(0.016, Vector2.ZERO, false, false)
	_assert_true(main.double_coolant_timer > 9.5 and main.coolant == 100, "DOUBLE_COOLANT refills coolant to 100")

	main.bot.position = Vector3(p0.position.x, main.bot.HOVER_HEIGHT, p0.position.z)
	main.step_simulation(0.016, Vector2.ZERO, true, false)
	_assert_eq(main.coolant, 75, "DOUBLE_COOLANT halves extinguish cost to 25")

	# 8. Star rating thresholds
	_assert_eq(main.calculate_stars(1, false, 999, 99.0), 0, "Loss always yields 0 stars")
	_assert_eq(main.calculate_stars(1, true, 400, 12.0), 1, "Win with low time yields 1 star")
	_assert_eq(main.calculate_stars(1, true, 450, 30.0), 2, "Win with >= 28s yields 2 stars")
	_assert_eq(main.calculate_stars(1, true, 600, 50.0), 3, "Win with >= 45s and >= 550 score yields 3 stars")

	# 9. Wave 2: 4 panels + Meteor hazard ignites repaired panel on impact + final-panel anti-softlock skip
	main.start_game(2)
	_assert_eq(main.arena.panels.size(), 4, "Wave 2 has 4 solar panels")
	var w2_p0: Node3D = main.arena.panels[0]
	w2_p0.set_panel_state(w2_p0.State.REPAIRED)
	main.arena.meteor.launch(0, w2_p0.position)
	for _i in 26:
		main.step_simulation(0.1, Vector2.ZERO, false, false)
	_assert_eq(w2_p0.state, w2_p0.State.BURNING, "Wave 2 meteor impact ignites target panel")

	# Final-panel meteor skip check when bot is within INTERACT_RADIUS of last panel
	main.arena.panels[0].set_panel_state(SolarPanelUnit.State.REPAIRED)
	main.arena.panels[1].set_panel_state(SolarPanelUnit.State.REPAIRED)
	main.arena.panels[2].set_panel_state(SolarPanelUnit.State.REPAIRED)
	main.arena.panels[3].set_panel_state(SolarPanelUnit.State.EXTINGUISHED)
	main.bot.position = Vector3(main.arena.panels[3].position.x, main.bot.HOVER_HEIGHT, main.arena.panels[3].position.z)
	main.meteor_cooldown_timer = 0.01
	main.step_simulation(0.05, Vector2.ZERO, false, false)
	_assert_true(not main.arena.meteor.active, "Meteor launch skipped when bot is at the final panel")

	# 10. Wave 3: 5 panels + 2 cryo-pads
	main.start_game(3)
	_assert_eq(main.arena.panels.size(), 5, "Wave 3 has 5 solar panels")
	_assert_eq(main.arena.get_cryo_pad_positions().size(), 2, "Wave 3 has 2 cryo-pads")
	var second_pad: Vector2 = main.arena.get_cryo_pad_positions()[1]
	main.bot.position = Vector3(second_pad.x, main.bot.HOVER_HEIGHT, second_pad.y)
	for _i in 21:
		main.step_simulation(0.1, Vector2.ZERO, false, false)
	_assert_eq(main.coolant, 100, "Second cryo-pad in Wave 3 charges coolant to 100")

	# 11. Exact t=0 simultaneous final repair tie-break -> LOST
	main.start_game(1)
	main.arena.panels[0].set_panel_state(SolarPanelUnit.State.REPAIRED)
	main.arena.panels[1].set_panel_state(SolarPanelUnit.State.REPAIRED)
	main.arena.panels[2].set_panel_state(SolarPanelUnit.State.EXTINGUISHED)
	var last_p: Node3D = main.arena.panels[2]
	main.bot.position = Vector3(last_p.position.x, main.bot.HOVER_HEIGHT, last_p.position.z)
	main.oxygen_time = 0.016
	main.step_simulation(0.016, Vector2.ZERO, false, true)
	_assert_eq(main.game_state, main.GameState.LOST, "Simultaneous timer=0 and final repair resolves to LOST")

	# 12. Restart resets state & does not stack audio players
	var players_before: int = audio_mgr.get_child_count()
	main.restart_game()
	_assert_eq(main.game_state, main.GameState.PLAYING, "Restart enters PLAYING")
	_assert_eq(main.coolant, 0, "Restart resets coolant to 0")
	_assert_eq(main.score, 0, "Restart resets score to 0")
	_assert_eq(audio_mgr.get_child_count(), players_before, "Restart does not stack audio players")

	# 13. Audio volume & mute bus checks
	audio_mgr.set_volume_percent(40.0)
	var master_idx := AudioServer.get_bus_index(&"Master")
	_assert_true(absf(AudioServer.get_bus_volume_db(master_idx) - linear_to_db(0.4)) < 0.05, "Volume slider updates Master bus dB")
	audio_mgr.set_muted(true)
	_assert_true(AudioServer.is_bus_mute(master_idx), "Mute mutes Master bus")
	audio_mgr.set_muted(false)
	_assert_true(not AudioServer.is_bus_mute(master_idx), "Unmute restores Master bus")

	test_save.clear_all()
	main.queue_free()
	await process_frame
	await process_frame

	if _failures.is_empty():
		print("ALL TESTS PASSED (%d checks)" % _pass_count)
		quit(0)
	else:
		printerr("TESTS FAILED: ", _failures.size())
		quit(1)
