class_name MainGame
extends Node

enum GameState { TITLE, PLAYING, PAUSED, WON, LOST }

var state: GameState = GameState.TITLE
var current_level: int = 1
var target_deliveries: int = 4
var remaining_spawns: int = 0

var fuel: int = GameConstants.START_FUEL
var score: int = 0
var time_remaining: float = GameConstants.START_TIME
var delivered_count: int = 0
var carried_parcel: String = ""
var waiting_parcels: Array[String] = []
var delivered_docks_completed: Array[String] = [] # In level 1 (4 parcels), prevents repeating same dock
var scored_pickup_ids: Array[String] = [] # Ensures returning & re-picking a parcel never double-awards pickup score

var combo_count: int = 0
var combo_timer: float = 0.0
var boost_timer: float = 0.0

var recharge_timer: float = 0.0
var is_recharging: bool = false
var last_warning_text: String = ""
var earned_stars: int = 0
var last_time_bonus: int = 0
var last_is_new_record: bool = false

# Power-up runtime state
var active_powerup_kind: String = ""
var active_powerup_pos: Vector3 = Vector3.ZERO
var _powerup_spawn_timer: float = 5.5
var _powerup_toggle_idx: int = 0

# Lightning hazard runtime state (Level 3)
var lightning_warning_active: bool = false
var lightning_target_pos: Vector3 = Vector3.ZERO
var lightning_warn_timer: float = 0.0
var _lightning_cooldown: float = 4.0
var _lightning_pos_idx: int = 0

var save_manager: SaveManager
var world: HarborWorld
var hud: HudUI


func _ready() -> void:
	save_manager = SaveManager.new()

	world = HarborWorld.new()
	world.name = "HarborWorld"
	add_child(world)

	hud = HudUI.new()
	hud.name = "HudUI"
	add_child(hud)

	world.skiff.moved_state_changed.connect(_on_skiff_moved_state_changed)
	hud.level_selected.connect(_on_level_selected)
	hud.restart_requested.connect(_on_restart_requested)
	hud.next_level_requested.connect(_on_next_level_requested)
	hud.menu_requested.connect(_on_menu_requested)
	hud.resume_requested.connect(_on_resume_requested)
	hud.pause_requested.connect(_on_pause_requested)
	hud.quit_requested.connect(_on_quit_requested)
	hud.mute_toggled.connect(_on_mute_toggled)
	hud.volume_changed.connect(_on_volume_changed)

	show_title_menu()

	if "--capture-screenshots" in OS.get_cmdline_user_args():
		call_deferred("_run_screenshot_capture")


func _audio() -> Node:
	return get_node_or_null("/root/AudioManager")


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("pause"):
		if state == GameState.PLAYING:
			pause_game()
			return
		elif state == GameState.PAUSED:
			resume_game()
			return

	if state == GameState.PLAYING:
		step_game(delta)


func show_title_menu() -> void:
	if _audio():
		_audio().stop_all_for_restart()
	_reset_state(GameState.TITLE, current_level)
	hud.refresh_level_select(save_manager)
	hud.set_screen_mode(true, false, false)


func start_level(level_index: int) -> bool:
	if not save_manager.is_level_unlocked(level_index):
		return false
	current_level = clampi(level_index, 1, GameConstants.LEVELS.size())
	if _audio():
		_audio().stop_all_for_restart()
	_reset_state(GameState.PLAYING, current_level)
	if _audio():
		_audio().start_wind_loop()
	return true


func start_game() -> void:
	start_level(current_level)


func restart_game() -> void:
	start_level(current_level)


func pause_game() -> void:
	if state != GameState.PLAYING:
		return
	state = GameState.PAUSED
	world.skiff.step_movement(0.0, false)
	if _audio():
		_audio().pause_gameplay_loops()
	hud.set_screen_mode(false, true, false)


func resume_game() -> void:
	if state != GameState.PAUSED:
		return
	state = GameState.PLAYING
	if _audio():
		_audio().resume_gameplay_loops()
	hud.set_screen_mode(false, false, false)


func _reset_state(target_state: GameState, level_index: int) -> void:
	current_level = clampi(level_index, 1, GameConstants.LEVELS.size())
	var cfg := GameConstants.get_level_config(current_level)

	state = target_state
	target_deliveries = int(cfg["target_deliveries"])
	remaining_spawns = maxi(0, target_deliveries - GameConstants.PARCEL_IDS.size())

	fuel = GameConstants.START_FUEL
	score = 0
	time_remaining = float(cfg["time_limit"])
	delivered_count = 0
	carried_parcel = ""
	waiting_parcels.clear()
	for pid: String in GameConstants.PARCEL_IDS:
		waiting_parcels.append(pid)
	delivered_docks_completed.clear()
	scored_pickup_ids.clear()

	combo_count = 0
	combo_timer = 0.0
	boost_timer = 0.0
	recharge_timer = 0.0
	is_recharging = false
	last_warning_text = ""
	earned_stars = 0
	last_time_bonus = 0
	last_is_new_record = false

	active_powerup_kind = ""
	active_powerup_pos = Vector3.ZERO
	_powerup_spawn_timer = 5.0
	lightning_warning_active = false
	lightning_warn_timer = 0.0
	_lightning_cooldown = 4.0

	world.configure_level_visuals(cfg)
	world.skiff.reset_to_start()
	world.reset_parcels()
	world.set_recharge_progress(0.0, false)
	hud.clear_warning()
	hud.clear_floating_texts()
	hud.update_recharge_bar(0.0, false)
	if _audio():
		hud.update_audio_controls(_audio().is_muted(), _audio().get_master_volume_percent())
		_audio().set_urgent_mode(false)
	_sync_hud()
	hud.set_screen_mode(target_state == GameState.TITLE, false, false)


func step_game(delta: float) -> void:
	if state != GameState.PLAYING:
		return

	time_remaining = maxf(0.0, time_remaining - delta)
	# Tie/timeout rule: if timer hits 0 before OR simultaneously with final delivery -> lose
	if time_remaining <= 0.0:
		_finish_game(false)
		return

	if _audio():
		_audio().set_urgent_mode(time_remaining <= 10.0)

	# Combo decay
	if combo_timer > 0.0:
		combo_timer = maxf(0.0, combo_timer - delta)
		if combo_timer <= 0.0:
			combo_count = 0

	# Tailwind boost decay
	if boost_timer > 0.0:
		boost_timer = maxf(0.0, boost_timer - delta)
		world.skiff.speed_multiplier = GameConstants.TAILWIND_SPEED_MULT if boost_timer > 0.0 else 1.0
	else:
		world.skiff.speed_multiplier = 1.0

	var cfg := GameConstants.get_level_config(current_level)
	var wind_force := world.get_wind_force_at(world.skiff.position) if bool(cfg["has_wind"]) else Vector3.ZERO
	world.skiff.step_movement(delta, true, wind_force)
	world.step_visual_effects(delta)

	_process_recharge(delta)
	_process_powerups(delta)
	if bool(cfg["has_lightning"]):
		_process_lightning(delta)

	if Input.is_action_just_pressed("pickup"):
		try_pickup()
	if Input.is_action_just_pressed("deliver"):
		try_deliver()

	_sync_hud()


func try_pickup() -> bool:
	if state != GameState.PLAYING:
		return false

	var skiff_xz := Vector2(world.skiff.position.x, world.skiff.position.z)

	# Anti-softlock: pressing Space near central pier while carrying a parcel returns it to its central pad
	if not carried_parcel.is_empty():
		var pad_pos: Vector3 = GameConstants.PARCEL_INFO[carried_parcel]["pad_pos"]
		var near_center := skiff_xz.length() <= 4.6 or skiff_xz.distance_to(Vector2(pad_pos.x, pad_pos.z)) <= GameConstants.PICKUP_RANGE
		if near_center and not (carried_parcel in waiting_parcels):
			var returned_id := carried_parcel
			carried_parcel = ""
			waiting_parcels.append(returned_id)
			world.skiff.clear_carried_parcel()
			world.spawn_waiting_parcel(returned_id, true)
			hud.spawn_floating_text(world.project_to_screen(world.skiff.position + Vector3(0, 1.2, 0)), "Paket Bırakıldı", Color("#DCEFFF"))
			if _audio():
				_audio().play_sfx("parcel_pickup")
			_sync_hud()
			return true
		_trigger_invalid("Zaten paket taşıyorsun! Merkezde bırakabilirsin.")
		return false

	var best_id := ""
	var best_dist := INF
	for pid: String in waiting_parcels:
		var p_pos: Vector3 = GameConstants.PARCEL_INFO[pid]["pad_pos"]
		var d := skiff_xz.distance_to(Vector2(p_pos.x, p_pos.z))
		if d <= GameConstants.PICKUP_RANGE and d < best_dist:
			best_dist = d
			best_id = pid

	if best_id.is_empty():
		_trigger_invalid("Yakında alınacak paket yok!")
		return false

	carried_parcel = best_id
	waiting_parcels.erase(best_id)
	world.remove_waiting_parcel(best_id)
	world.skiff.set_carried_parcel(best_id)
	if not (best_id in scored_pickup_ids):
		scored_pickup_ids.append(best_id)
		score += GameConstants.PICKUP_SCORE
		hud.spawn_floating_text(world.project_to_screen(world.skiff.position + Vector3(0, 1.2, 0)), "+%d" % GameConstants.PICKUP_SCORE, Color("#FFF8D6"))
	if _audio():
		_audio().play_sfx("parcel_pickup")
	_sync_hud()
	return true


func try_deliver() -> bool:
	if state != GameState.PLAYING:
		return false

	if carried_parcel.is_empty():
		_trigger_invalid("Taşınan paket yok! Merkezden al.")
		return false

	var skiff_xz := Vector2(world.skiff.position.x, world.skiff.position.z)
	var nearest_dock_id := ""
	var best_dist := INF
	for pid: String in GameConstants.PARCEL_IDS:
		var d_pos: Vector3 = GameConstants.PARCEL_INFO[pid]["dock_pos"]
		var d := skiff_xz.distance_to(Vector2(d_pos.x, d_pos.z))
		if d <= GameConstants.DELIVERY_RANGE and d < best_dist:
			best_dist = d
			nearest_dock_id = pid

	if nearest_dock_id.is_empty():
		_trigger_invalid("Teslimat rıhtımına yanaş!")
		return false

	if nearest_dock_id in delivered_docks_completed:
		_trigger_invalid("Bu rıhtım zaten teslim edildi!")
		return false

	if nearest_dock_id != carried_parcel:
		_trigger_invalid("Yanlış rıhtım! Eşleşen renge git.")
		return false

	if fuel < GameConstants.DELIVERY_FUEL_COST:
		_trigger_invalid("Yetersiz yakıt! Merkez iskelede doldur.")
		return false

	if time_remaining <= 0.0:
		_finish_game(false)
		return false

	fuel -= GameConstants.DELIVERY_FUEL_COST
	if combo_timer > 0.0:
		combo_count += 1
	else:
		combo_count = 1
	combo_timer = GameConstants.COMBO_WINDOW

	var delivery_pts := GameConstants.DELIVERY_SCORE + maxi(0, combo_count - 1) * GameConstants.COMBO_STEP_BONUS
	score += delivery_pts
	delivered_count += 1
	carried_parcel = ""
	world.skiff.clear_carried_parcel()
	world.spawn_delivered_parcel(nearest_dock_id, true)

	var dock_pos: Vector3 = GameConstants.PARCEL_INFO[nearest_dock_id]["dock_pos"]
	var dock_col: Color = GameConstants.PARCEL_INFO[nearest_dock_id]["color"]
	world.spawn_burst_particles(dock_pos + Vector3(0, 0.5, 0), dock_col, 14)
	world.trigger_camera_shake(0.12, 0.14)

	var screen_pos := world.project_to_screen(dock_pos + Vector3(0, 1.3, 0))
	if combo_count >= 2:
		hud.spawn_floating_text(screen_pos, "+%d  KOMBO x%d!" % [delivery_pts, combo_count], Color("#FFD166"))
		if _audio():
			_audio().play_sfx("combo_chime")
	else:
		hud.spawn_floating_text(screen_pos, "+%d" % delivery_pts, Color("#B8FFCB"))
		if _audio():
			_audio().play_sfx("delivery_chime")

	# For multi-wave levels (Levels 2 & 3), respawn a fresh parcel on this pad if more deliveries remain
	if remaining_spawns > 0:
		remaining_spawns -= 1
		scored_pickup_ids.erase(nearest_dock_id)
		waiting_parcels.append(nearest_dock_id)
		world.spawn_waiting_parcel(nearest_dock_id, true)
	else:
		delivered_docks_completed.append(nearest_dock_id)

	_sync_hud()

	if delivered_count >= target_deliveries:
		_finish_game(true)
	return true


func _process_recharge(delta: float) -> void:
	var skiff_xz := Vector2(world.skiff.position.x, world.skiff.position.z)
	var in_zone := skiff_xz.length() <= GameConstants.RECHARGE_RANGE
	var stationary := world.skiff.velocity.length() < 0.2

	if in_zone and stationary and fuel < GameConstants.MAX_FUEL:
		if not is_recharging:
			is_recharging = true
			if _audio():
				_audio().start_recharge_loop()
		recharge_timer += delta
		var progress := clampf(recharge_timer / GameConstants.RECHARGE_DURATION, 0.0, 1.0)
		world.set_recharge_progress(progress, true)
		hud.update_recharge_bar(progress, true)
		if recharge_timer >= GameConstants.RECHARGE_DURATION:
			fuel = GameConstants.MAX_FUEL
			recharge_timer = 0.0
			is_recharging = false
			if _audio():
				_audio().stop_recharge_loop()
				_audio().play_sfx("recharge_complete")
			world.set_recharge_progress(0.0, false)
			hud.update_recharge_bar(0.0, false)
			hud.spawn_floating_text(world.project_to_screen(Vector3(0, 1.2, 0)), "YAKIT DOLDU!", GameConstants.COL_RECHARGE_CYAN)
	else:
		if is_recharging or recharge_timer > 0.0:
			recharge_timer = 0.0
			is_recharging = false
			if _audio():
				_audio().stop_recharge_loop()
			world.set_recharge_progress(0.0, false)
			hud.update_recharge_bar(0.0, false)


func spawn_powerup(kind: String, pos: Vector3) -> void:
	active_powerup_kind = kind
	active_powerup_pos = pos
	world.spawn_powerup_visual(kind, pos)


func _process_powerups(delta: float) -> void:
	if active_powerup_kind.is_empty():
		_powerup_spawn_timer -= delta
		if _powerup_spawn_timer <= 0.0:
			_powerup_spawn_timer = GameConstants.POWERUP_SPAWN_INTERVAL
			var pt: Vector3 = GameConstants.POWERUP_SPAWN_POINTS[_powerup_toggle_idx % GameConstants.POWERUP_SPAWN_POINTS.size()]
			var kind := "tailwind" if (_powerup_toggle_idx % 2 == 0) else "star"
			_powerup_toggle_idx += 1
			spawn_powerup(kind, pt)
	else:
		var skiff_xz := Vector2(world.skiff.position.x, world.skiff.position.z)
		var p_xz := Vector2(active_powerup_pos.x, active_powerup_pos.z)
		if skiff_xz.distance_to(p_xz) <= GameConstants.POWERUP_RANGE:
			_collect_active_powerup()


func _collect_active_powerup() -> void:
	var kind := active_powerup_kind
	var pos := active_powerup_pos
	active_powerup_kind = ""
	world.clear_powerup()
	if kind == "tailwind":
		boost_timer = GameConstants.TAILWIND_DURATION
		world.skiff.speed_multiplier = GameConstants.TAILWIND_SPEED_MULT
		fuel = mini(GameConstants.MAX_FUEL, fuel + GameConstants.TAILWIND_FUEL_BONUS)
		score += GameConstants.TAILWIND_SCORE_BONUS
		world.spawn_burst_particles(pos, GameConstants.COL_RECHARGE_CYAN, 12)
		hud.spawn_floating_text(world.project_to_screen(pos + Vector3(0, 1.0, 0)), "KUYRUK RÜZGÂRI! +%d" % GameConstants.TAILWIND_SCORE_BONUS, GameConstants.COL_RECHARGE_CYAN)
	else:
		score += GameConstants.STAR_SCORE_BONUS
		if combo_count > 0:
			combo_timer = GameConstants.COMBO_WINDOW
		world.spawn_burst_particles(pos, GameConstants.COL_GOLD, 12)
		hud.spawn_floating_text(world.project_to_screen(pos + Vector3(0, 1.0, 0)), "+%d ALTIN YILDIZ!" % GameConstants.STAR_SCORE_BONUS, GameConstants.COL_GOLD)
	if _audio():
		_audio().play_sfx("powerup_collect")


func start_lightning_warning_at(pos: Vector3) -> void:
	lightning_warning_active = true
	lightning_target_pos = pos
	lightning_warn_timer = 0.0
	world.show_lightning_warning(pos, 0.0)
	if _audio():
		_audio().play_sfx("lightning_warning")


func _process_lightning(delta: float) -> void:
	if not lightning_warning_active:
		_lightning_cooldown -= delta
		if _lightning_cooldown <= 0.0:
			_lightning_cooldown = GameConstants.LIGHTNING_INTERVAL
			var pos: Vector3 = GameConstants.LIGHTNING_CANDIDATE_POINTS[_lightning_pos_idx % GameConstants.LIGHTNING_CANDIDATE_POINTS.size()]
			_lightning_pos_idx += 1
			start_lightning_warning_at(pos)
	else:
		lightning_warn_timer += delta
		var progress := clampf(lightning_warn_timer / GameConstants.LIGHTNING_WARN_TIME, 0.0, 1.0)
		world.show_lightning_warning(lightning_target_pos, progress)
		if lightning_warn_timer >= GameConstants.LIGHTNING_WARN_TIME:
			lightning_warning_active = false
			world.trigger_lightning_strike_visual(lightning_target_pos)
			if _audio():
				_audio().play_sfx("lightning_hit")
			var dist := Vector2(world.skiff.position.x - lightning_target_pos.x, world.skiff.position.z - lightning_target_pos.z).length()
			if dist <= GameConstants.LIGHTNING_RADIUS:
				fuel = maxi(0, fuel - GameConstants.LIGHTNING_FUEL_PENALTY)
				combo_count = 0
				combo_timer = 0.0
				hud.show_warning("Yıldırım çarptı! -%d yakıt!" % GameConstants.LIGHTNING_FUEL_PENALTY)
				hud.spawn_floating_text(world.project_to_screen(world.skiff.position + Vector3(0, 1.2, 0)), "-%d YAKIT!" % GameConstants.LIGHTNING_FUEL_PENALTY, Color("#FF7070"))


func _trigger_invalid(msg: String) -> void:
	last_warning_text = msg
	combo_count = 0
	combo_timer = 0.0
	hud.show_warning(msg)
	if _audio():
		_audio().play_sfx("invalid_warning")


func _finish_game(won: bool) -> void:
	state = GameState.WON if won else GameState.LOST
	is_recharging = false
	recharge_timer = 0.0
	lightning_warning_active = false
	world.hide_lightning_warning()
	world.skiff.step_movement(0.0, false)
	world.set_recharge_progress(0.0, false)
	hud.update_recharge_bar(0.0, false)

	last_time_bonus = int(floorf(time_remaining)) * GameConstants.TIME_BONUS_PER_SEC if won else 0
	if won:
		score += last_time_bonus
	earned_stars = GameConstants.calculate_stars(current_level, score, won)
	last_is_new_record = save_manager.record_level_result(current_level, score, earned_stars)
	var best_sc := save_manager.get_best_score(current_level)

	if _audio():
		_audio().stop_wind_loop()
		_audio().stop_recharge_loop()
		_audio().set_urgent_mode(false)
		_audio().play_sfx("win_jingle" if won else "loss_jingle")
		if won and earned_stars > 0:
			_audio().play_sfx("star_pop")

	_sync_hud()
	hud.refresh_level_select(save_manager)
	hud.set_screen_mode(false, false, true, won, delivered_count, target_deliveries, score, earned_stars, best_sc, last_is_new_record, current_level < GameConstants.LEVELS.size(), last_time_bonus)


func _compute_tutorial_hint() -> String:
	if state != GameState.PLAYING or current_level != 1:
		return ""
	if delivered_count == 0 and carried_parcel.is_empty():
		return "İpucu: Merkezdeki renkli pakete yanaş ve Space ile al!"
	if delivered_count == 0 and not carried_parcel.is_empty():
		return "İpucu: Eşleşen renkteki rıhtıma git ve E ile teslim et!"
	if fuel < GameConstants.DELIVERY_FUEL_COST:
		return "İpucu: Yakıt az! Merkez dolum halkasında 2 sn sabit dur."
	return ""


func _sync_hud() -> void:
	var cfg := GameConstants.get_level_config(current_level)
	hud.update_stats(fuel, score, time_remaining, delivered_count, target_deliveries, carried_parcel, cfg["name_tr"], combo_count, boost_timer)
	hud.update_tutorial_hint(_compute_tutorial_hint())


func _on_skiff_moved_state_changed(moving: bool) -> void:
	if _audio():
		_audio().set_wind_moving(moving)


func _on_level_selected(level_index: int) -> void:
	if _audio():
		_audio().play_sfx("ui_click")
	start_level(level_index)


func _on_restart_requested() -> void:
	if _audio():
		_audio().play_sfx("ui_click")
	restart_game()


func _on_next_level_requested() -> void:
	if _audio():
		_audio().play_sfx("ui_click")
	if current_level < GameConstants.LEVELS.size():
		start_level(current_level + 1)


const GITHUB_REPO_URL := "https://mertincircioglu.github.io/godot-3d-arcade/"


func _on_menu_requested() -> void:
	if _audio():
		_audio().play_sfx("ui_click")
	show_title_menu()


func _on_quit_requested() -> void:
	if _audio():
		_audio().play_sfx("ui_click")
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.location.href = '%s';" % GITHUB_REPO_URL)
	else:
		get_tree().quit(0)


func _on_pause_requested() -> void:
	if _audio():
		_audio().play_sfx("ui_click")
	if state == GameState.PLAYING:
		pause_game()


func _on_resume_requested() -> void:
	if _audio():
		_audio().play_sfx("ui_click")
	resume_game()


func _on_mute_toggled() -> void:
	if _audio():
		var muted: bool = _audio().toggle_muted()
		hud.update_audio_controls(muted, _audio().get_master_volume_percent())
		if not muted:
			_audio().play_sfx("ui_click")


func _on_volume_changed(percent: float) -> void:
	if _audio():
		_audio().set_master_volume_percent(percent)


func _run_screenshot_capture() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://screenshots"))
	var backup_scores := save_manager.best_scores.duplicate()
	var backup_stars := save_manager.best_stars.duplicate()

	# 1) Title screenshot with 3-level selector (Level 1 completed with 3 stars, Level 2 unlocked, Level 3 locked)
	save_manager.best_scores = {1: 980, 2: 0, 3: 0}
	save_manager.best_stars = {1: 3, 2: 0, 3: 0}
	_reset_state(GameState.TITLE, 1)
	hud.refresh_level_select(save_manager)
	hud.set_screen_mode(true, false, false)
	await get_tree().process_frame
	await get_tree().process_frame
	_save_viewport_png("res://screenshots/title.png")

	# 2) Gameplay screenshot on Level 2 (Wind Currents + Golden Star Power-up + Combo x2 + Floating Score + Particles)
	_reset_state(GameState.PLAYING, 2)
	state = GameState.PLAYING
	fuel = 50
	score = 500
	time_remaining = 74.0
	delivered_count = 2
	remaining_spawns = 0
	combo_count = 2
	combo_timer = 11.0
	boost_timer = 4.2
	waiting_parcels = ["red", "purple"]
	carried_parcel = "yellow"
	world.remove_waiting_parcel("green")
	world.remove_waiting_parcel("yellow")
	world.spawn_delivered_parcel("green", false)
	world.skiff.position = Vector3(2.8, GameConstants.SKIFF_HOVER_Y, 4.7)
	world.skiff.rotation = Vector3(0.0, deg_to_rad(-44.0), 0.0)
	world.skiff.speed_multiplier = GameConstants.TAILWIND_SPEED_MULT
	world.skiff.set_carried_parcel_immediate("yellow")
	world.skiff.spawn_static_screenshot_wake()
	spawn_powerup("star", Vector3(-4.8, 0.65, 4.8))
	world.spawn_burst_particles(Vector3(0.0, 0.6, -8.0), Color("#4CAF6E"), 12)
	hud.set_screen_mode(false, false, false)
	_sync_hud()
	hud.spawn_floating_text(world.project_to_screen(Vector3(0.0, 1.8, -8.0)), "+150  KOMBO x2!", Color("#FFD166"), true)
	await get_tree().process_frame
	await get_tree().process_frame
	_save_viewport_png("res://screenshots/gameplay.png")

	# 3) Result screenshot (3-Star Victory on Level 2 with Next Level / Replay / Menu)
	_reset_state(GameState.PLAYING, 2)
	waiting_parcels.clear()
	for pid: String in GameConstants.PARCEL_IDS:
		world.remove_waiting_parcel(pid)
		world.spawn_delivered_parcel(pid, false)
	delivered_count = 6
	score = 1460
	fuel = 50
	time_remaining = 42.0
	state = GameState.WON
	world.skiff.position = Vector3(4.5, GameConstants.SKIFF_HOVER_Y, 0.2)
	world.skiff.clear_wake_puffs()
	_sync_hud()
	hud.set_screen_mode(false, false, true, true, 6, 6, 1460, 3, 1460, true, true, 84)
	await get_tree().process_frame
	await get_tree().process_frame
	_save_viewport_png("res://screenshots/result.png")

	save_manager.best_scores = backup_scores
	save_manager.best_stars = backup_stars
	get_tree().quit(0)


func _save_viewport_png(res_path: String) -> void:
	var img := get_viewport().get_texture().get_image()
	var abs_path := ProjectSettings.globalize_path(res_path)
	img.save_png(abs_path)
