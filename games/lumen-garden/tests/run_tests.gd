extends SceneTree

var _failures: Array[String] = []
var _pass_count: int = 0


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		printerr("[FAIL] " + msg)
	else:
		_pass_count += 1
		print("[PASS] " + msg)


func _initialize() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	_assert(packed != null, "scenes/main.tscn loads cleanly")
	if packed == null:
		quit(1)
		return

	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	# Isolate save file for deterministic tests
	var test_save_path := "user://test_lumen_save.cfg"
	if FileAccess.file_exists(test_save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save_path))
	main.save_manager = SaveManager.new(test_save_path)
	_assert(main.save_manager.unlocked_level == 1, "Fresh save starts with Level 1 unlocked")
	_assert(not main.save_manager.is_level_unlocked(1), "Level 2 starts locked")

	# 0. Audio verification (all 15 .wav streams)
	var audio := root.get_node_or_null("AudioManager")
	_assert(audio != null, "AudioManager autoload exists")
	if audio != null:
		_assert(audio.has_all_streams_loaded(), "All 15 synthesized .wav streams loaded")
		var initial_audio_children: int = audio.get_child_count()
		_assert(initial_audio_children == 15, "AudioManager has exact 15 singleton player nodes (got %d)" % initial_audio_children)

		var master_idx := AudioServer.get_bus_index("Master")
		_assert(master_idx >= 0 and AudioServer.get_bus_effect_count(master_idx) >= 1, "Master bus has AudioEffectLimiter")

		audio.set_muted(true)
		_assert(AudioServer.is_bus_mute(master_idx), "Mute toggles Master bus mute ON")
		audio.set_muted(false)
		_assert(not AudioServer.is_bus_mute(master_idx), "Unmute toggles Master bus mute OFF")

		audio.set_volume_percent(50.0)
		_assert(absf(AudioServer.get_bus_volume_db(master_idx) - linear_to_db(0.5)) < 0.05, "Volume slider 50% sets Master bus dB accurately")
		audio.set_volume_percent(80.0)

	# 1. Initial & Start state (Level 1)
	_assert(main.get_state() == 0, "Starts on TITLE screen")
	main.start_level(0)
	_assert(main.get_state() == 1, "start_level(0) enters PLAYING state")
	_assert(main.get_score() == 0, "Initial score is 0")
	_assert(absf(main.get_time_remaining() - 90.0) < 0.01, "Level 1 initial timer is 90s")
	_assert(main.get_bloomed_count() == 0, "Initial bloomed flowers is 0/3")
	_assert(main.get_mirror_rotations() == [3, 0, 2, 2], "Level 1 mirrors start misaligned")
	_assert(main.get_sluice_states() == [false, false, false], "All 3 sluice gates start closed")

	# 2. Movement bounds, fixed height, and collider sliding
	main.set_spirit_xz(Vector2(-30.0, 25.0))
	var sp: Vector3 = main.get_spirit_position()
	_assert(sp.x >= -9.51 and sp.x <= 9.51 and sp.z >= -9.51 and sp.z <= 9.51, "Spirit clamped inside 20x20 terrace bounds")
	_assert(absf(sp.y - 0.8) < 0.01, "Spirit stays at fixed hover height y=0.8")

	main.set_spirit_xz(Vector2(2.0, 1.0))
	var sp_fountain: Vector3 = main.get_spirit_position()
	var dist_fountain := Vector2(sp_fountain.x - 2.0, sp_fountain.z - 1.0).length()
	_assert(dist_fountain >= 1.45 + 0.48 - 0.02, "Spirit slides cleanly outside fountain collider (dist=%.2f)" % dist_fountain)

	# 3. Power-up pickup (Altın Çiy Küresi at (-5, -2))
	var time_before_pickup: float = main.get_time_remaining()
	main.set_spirit_xz(Vector2(-5.0, -2.0))
	main.step_gameplay(0.016, Vector2.ZERO)
	_assert(main.get_time_remaining() > time_before_pickup + 14.0, "Dewdrop power-up grants +15s bonus time")
	_assert(main.get_speed_boost_timer() > 7.0, "Dewdrop power-up activates 8s speed boost")
	_assert(main.get_score() == 50, "Dewdrop power-up grants +50 bonus score")

	# 4. Pause & Resume freeze
	main.pause_game()
	_assert(main.get_state() == 2, "pause_game enters PAUSED state")
	var t_paused: float = main.get_time_remaining()
	main.step_gameplay(5.0, Vector2(1.0, 0.0), true, true)
	_assert(absf(main.get_time_remaining() - t_paused) < 0.01, "Timer freezes while PAUSED")
	main.resume_game()
	_assert(main.get_state() == 1, "resume_game returns to PLAYING state")

	# 5. Out-of-range invalid E / Space warnings
	main.set_spirit_xz(Vector2(-8.0, 8.0))
	_assert(not main.try_rotate_nearest_mirror(true), "Out-of-range E does not rotate any mirror")
	_assert(main.get_last_warning_text() == "Yakında ayna yok!", "Out-of-range E shows Turkish warning")
	_assert(not main.try_toggle_nearest_sluice(true), "Out-of-range Space does not toggle any sluice")
	_assert(main.get_last_warning_text() == "Yakında su savağı yok!", "Out-of-range Space shows Turkish warning")

	# 6. Hold-key spam prevention
	main.set_spirit_xz(Vector2(0.0, -4.5))
	Input.action_press("rotate_mirror")
	await process_frame
	await process_frame
	await process_frame
	Input.action_release("rotate_mirror")
	await process_frame
	_assert(main.get_mirror_rotations()[0] == 0, "Holding E rotates Ayna 1 only ONCE (3 -> 0)")

	for _i in range(15):
		await process_frame
	main.set_spirit_xz(Vector2(1.0, -2.2))
	Input.action_press("toggle_sluice")
	await process_frame
	await process_frame
	await process_frame
	Input.action_release("toggle_sluice")
	await process_frame
	_assert(main.get_sluice_states()[0] == true, "Holding Space toggles Savak 1 only ONCE")

	# 7. Anti-exploit + Combo scoring
	_assert(main.get_flower_states()[0]["is_bloomed"] == true, "Flower 1 blooms when light + water connect")
	_assert(main.get_score() == 150, "Score = 50 (pickup) + 100 (Flower 1) = 150")
	main.try_toggle_nearest_sluice(true)
	main.try_toggle_nearest_sluice(true)
	_assert(main.get_score() == 150, "Anti-exploit: toggling Savak 1 does NOT re-award +100")

	# Bloom Flower 2 within combo window -> KOMBO x2 (+200)
	main.set_spirit_xz(Vector2(0.0, 3.6))
	main.try_rotate_nearest_mirror(true)
	main.try_rotate_nearest_mirror(true)
	main.set_spirit_xz(Vector2(3.0, 1.8))
	main.try_toggle_nearest_sluice(true)
	_assert(main.get_combo_count() == 2, "Quick consecutive bloom increments combo to x2")
	_assert(main.get_score() == 350, "Combo x2 awards +200 (150 -> 350)")

	# 8. Solve Level 1 -> WIN (3 stars) + Save/Load persistence + Unlock Level 2
	main.set_spirit_xz(Vector2(7.0, 3.6))
	main.try_rotate_nearest_mirror(true)
	main.try_rotate_nearest_mirror(true)
	main.try_rotate_nearest_mirror(true)
	main.set_spirit_xz(Vector2(7.0, -2.6))
	main.try_rotate_nearest_mirror(true)
	main.try_rotate_nearest_mirror(true)
	main.set_spirit_xz(Vector2(4.0, -0.8))
	main.try_toggle_nearest_sluice(true)
	main.step_gameplay(0.016, Vector2.ZERO)

	_assert(main.get_state() == 3, "Level 1 win sets state to WON (3)")
	_assert(main.get_earned_stars() == 3, "Fast no-hint Level 1 solve earns 3 stars (got %d)" % main.get_earned_stars())
	_assert(main.save_manager.is_level_unlocked(1), "Winning Level 1 unlocks Level 2")

	var reloaded_save := SaveManager.new(test_save_path)
	_assert(reloaded_save.unlocked_level == 2 and reloaded_save.best_stars[0] == 3 and reloaded_save.best_scores[0] == main.get_score(), "user://save.cfg persists unlocked level, best stars, and best score")

	# 9. Hint star penalty check (caps at 2 stars)
	main.restart_game()
	var hint_msg: String = main.use_hint()
	_assert(hint_msg.begins_with("İpucu:"), "Hint (H) returns Turkish guidance message")
	main.set_spirit_xz(Vector2(0.0, -4.5))
	main.try_rotate_nearest_mirror(true)
	main.set_spirit_xz(Vector2(1.0, -2.2))
	main.try_toggle_nearest_sluice(true)
	main.set_spirit_xz(Vector2(0.0, 3.6))
	main.try_rotate_nearest_mirror(true)
	main.try_rotate_nearest_mirror(true)
	main.set_spirit_xz(Vector2(3.0, 1.8))
	main.try_toggle_nearest_sluice(true)
	main.set_spirit_xz(Vector2(7.0, 3.6))
	main.try_rotate_nearest_mirror(true)
	main.try_rotate_nearest_mirror(true)
	main.try_rotate_nearest_mirror(true)
	main.set_spirit_xz(Vector2(7.0, -2.6))
	main.try_rotate_nearest_mirror(true)
	main.try_rotate_nearest_mirror(true)
	main.set_spirit_xz(Vector2(4.0, -0.8))
	main.try_toggle_nearest_sluice(true)
	main.step_gameplay(0.016, Vector2.ZERO)
	_assert(main.get_state() == 3 and main.get_earned_stars() <= 2, "Using hint caps earned stars at 2 (got %d)" % main.get_earned_stars())

	# 10. Tie rule (t=0 simultaneously with 3rd bloom -> LOST)
	main.restart_game()
	main.set_spirit_xz(Vector2(0.0, -4.5))
	main.try_rotate_nearest_mirror(true)
	main.set_spirit_xz(Vector2(1.0, -2.2))
	main.try_toggle_nearest_sluice(true)
	main.set_spirit_xz(Vector2(0.0, 3.6))
	main.try_rotate_nearest_mirror(true)
	main.try_rotate_nearest_mirror(true)
	main.set_spirit_xz(Vector2(3.0, 1.8))
	main.try_toggle_nearest_sluice(true)
	main.set_spirit_xz(Vector2(7.0, 3.6))
	main.try_rotate_nearest_mirror(true)
	main.try_rotate_nearest_mirror(true)
	main.try_rotate_nearest_mirror(true)
	main.set_spirit_xz(Vector2(7.0, -2.6))
	main.try_rotate_nearest_mirror(true)
	main.try_rotate_nearest_mirror(true)
	main.set_spirit_xz(Vector2(4.0, -0.8))
	var rem: float = main.get_time_remaining()
	main.step_gameplay(rem, Vector2.ZERO, false, true)
	_assert(main.get_state() == 4, "Tie rule: timer=0 simultaneously with 3rd bloom -> LOST (4)")

	# 11. Level 2 (Moving Shadow Cloud + 5 Mirrors)
	main.start_level(1)
	_assert(main.get_mirror_rotations().size() == 5, "Level 2 loads 5 mirrors")
	# Solve all 5 mirrors & 3 sluices in Level 2 while cloud starts at (-4.8, 2.5) (clear of X=-1)
	var l2_mirrors := [
		[Vector2(-1.0, -5.5), 2], # Ayna 1: 2 -> 0
		[Vector2(-1.0, 4.5), 3],  # Ayna 2: 3 -> 2
		[Vector2(7.0, 4.5), 1],   # Ayna 3: 0 -> 1
		[Vector2(7.0, 0.5), 3],   # Ayna 4: 1 -> 0
		[Vector2(3.0, 0.5), 2],   # Ayna 5: 0 -> 2
	]
	for entry in l2_mirrors:
		main.set_spirit_xz(entry[0])
		for _t in range(int(entry[1])):
			main.try_rotate_nearest_mirror(true)
	for spos in [Vector2(0.5, -1.0), Vector2(2.5, 3.0), Vector2(5.0, -2.0)]:
		main.set_spirit_xz(spos)
		main.try_toggle_nearest_sluice(true)
	main.step_gameplay(0.016, Vector2.ZERO)
	_assert(main.get_state() == 3, "Level 2 solves cleanly and sets state to WON")
	_assert(main.save_manager.is_level_unlocked(2), "Winning Level 2 unlocks Level 3")

	# 12. Level 3 (Color Prism Filters: gold -> cyan -> magenta + 5 Mirrors)
	main.start_level(2)
	_assert(main.get_mirror_rotations().size() == 5, "Level 3 loads 5 mirrors")
	var l3_mirrors := [
		[Vector2(-2.0, -5.5), 2], # Ayna 1: 2 -> 0
		[Vector2(-2.0, 4.5), 1],  # Ayna 2: 1 -> 2
		[Vector2(7.0, 4.5), 2],   # Ayna 3: 3 -> 1
		[Vector2(7.0, -4.5), 3],  # Ayna 4: 1 -> 0
		[Vector2(3.0, -4.5), 1],  # Ayna 5: 2 -> 3
	]
	for entry in l3_mirrors:
		main.set_spirit_xz(entry[0])
		for _t in range(int(entry[1])):
			main.try_rotate_nearest_mirror(true)
	var segs: Array = main.get_beam_segments()
	var colors_seen := {}
	for sg in segs:
		colors_seen[String(sg["color"])] = true
	_assert(colors_seen.has("gold") and colors_seen.has("cyan") and colors_seen.has("magenta"), "Level 3 prisms refract gold -> cyan -> magenta beams")

	for spos in [Vector2(-0.5, -2.0), Vector2(1.0, 2.0), Vector2(3.0, -0.8)]:
		main.set_spirit_xz(spos)
		main.try_toggle_nearest_sluice(true)
	main.step_gameplay(0.016, Vector2.ZERO)
	_assert(main.get_bloomed_count() == 3 and main.get_state() == 3, "Level 3 all 3 prism-matched flowers bloom -> WON")

	if audio != null:
		_assert(audio.get_child_count() == 15, "Restarting & switching levels never duplicates AudioStreamPlayers")
		var glide_p: AudioStreamPlayer = audio.get_player("sfx_spirit_glide_loop")
		_assert(glide_p != null and not glide_p.playing, "Movement drone sfx_spirit_glide_loop is completely disabled")
		audio.stop_all_on_restart()

	# 13. Phase 4 Anti-Softlock: Level 2 cloud open ratio >= 65%
	var l2_cfg := LevelData.get_level(1)
	var cloud_cfg: Dictionary = l2_cfg["clouds"][0]
	var c_start: Vector2 = cloud_cfg["start"]
	var c_end: Vector2 = cloud_cfg["end"]
	var c_rad: float = float(cloud_cfg["radius"])
	var open_samples := 0
	var total_samples := 100
	for k in range(total_samples):
		var ph := float(k) / float(total_samples) * TAU
		var t := 0.5 - 0.5 * cos(ph)
		var cx := lerpf(c_start.x, c_end.x, t)
		if absf(cx - (-1.0)) >= c_rad:
			open_samples += 1
	var open_ratio := float(open_samples) / float(total_samples)
	_assert(open_ratio >= 0.65, "Level 2 moving cloud leaves beam open >= 65%% of cycle (actual=%.1f%%)" % (open_ratio * 100.0))

	# 14. Phase 4 Anti-Softlock: R reset recovers from messed-up Level 3 state & corner escape
	main.start_level(2)
	main.set_spirit_xz(Vector2(-9.5, -9.5))
	main.step_gameplay(0.25, Vector2(1.0, 1.0))
	var escaped_pos: Vector3 = main.get_spirit_position()
	_assert(escaped_pos.distance_to(Vector3(-9.5, 0.8, -9.5)) > 0.5, "Spirit escapes terrace corner cleanly without getting stuck")
	main.set_spirit_xz(Vector2(-2.0, -5.5))
	main.try_rotate_nearest_mirror(true)
	main.set_spirit_xz(Vector2(-0.5, -2.0))
	main.try_toggle_nearest_sluice(true)
	main.restart_game()
	_assert(main.get_score() == 0 and main.get_move_count() == 0 and main.get_bloomed_count() == 0 and main.get_sluice_states() == [false, false, false], "R reset cleanly recovers messed-up Level 3 state")

	# Clean up temporary test save file
	if FileAccess.file_exists(test_save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save_path))

	main.queue_free()
	await process_frame
	await process_frame

	if _failures.is_empty():
		print("ALL LUMEN GARDEN PHASE 3 TESTS PASSED (%d assertions)" % _pass_count)
		quit(0)
	else:
		printerr("TESTS FAILED: %d failure(s)" % _failures.size())
		quit(1)
