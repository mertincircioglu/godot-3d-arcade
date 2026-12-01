extends Node3D
## Main game controller for Orbit Fix Bot (3 Waves, Stars, Combos, Power-ups, Fire Spread, Meteors, Pause, Save).

enum GameState { TITLE, PLAYING, PAUSED, WON, LOST }

const MAX_COOLANT := 100
const EXTINGUISH_COST := 50
const EXTINGUISH_SCORE := 100
const WELD_SCORE := 50
const CRYO_CHARGE_DURATION := 2.0
const CRYO_PAD_RADIUS := 2.75
const INTERACT_RADIUS := 3.3
const POWERUP_COLLECT_RADIUS := 1.65
const COMBO_WINDOW := 6.5
const MAX_COMBO := 4

const LEVEL_CONFIGS := {
	1: {
		"oxygen": 100.0,
		"spread_interval": 12.0,
		"meteor_interval": 0.0,
		"powerup_interval": 11.0,
		"star2_time": 28.0,
		"star3_time": 45.0,
		"star3_score": 550,
	},
	2: {
		"oxygen": 95.0,
		"spread_interval": 11.0,
		"meteor_interval": 17.0,
		"powerup_interval": 10.0,
		"star2_time": 24.0,
		"star3_time": 38.0,
		"star3_score": 800,
	},
	3: {
		"oxygen": 90.0,
		"spread_interval": 10.0,
		"meteor_interval": 14.0,
		"powerup_interval": 9.0,
		"star2_time": 20.0,
		"star3_time": 32.0,
		"star3_score": 1050,
	},
}

const POWERUP_SPAWN_POINTS := [
	Vector3(0.0, 0.0, 3.6),
	Vector3(3.4, 0.0, 0.0),
	Vector3(-3.4, 0.0, 0.0),
	Vector3(0.0, 0.0, -2.8),
	Vector3(3.5, 0.0, 3.5),
]

var game_state: GameState = GameState.TITLE
var current_level: int = 1
var coolant: int = 0
var score: int = 0
var oxygen_time: float = 100.0
var cryo_timer: float = 0.0
var is_charging: bool = false
var active_cryo_pad_index: int = 0

var combo_count: int = 0
var combo_timer: float = 0.0
var max_combo_reached: int = 1
var last_stars_earned: int = 0
var last_is_new_record: bool = false

var turbo_timer: float = 0.0
var double_coolant_timer: float = 0.0
var powerup_spawn_timer: float = 6.0
var fire_spread_timer: float = 0.0
var meteor_cooldown_timer: float = 10.0
var _last_urgent_sec: int = -1
var _rng := RandomNumberGenerator.new()

var save_mgr: SaveManager
var arena: OrbitStationArena
var bot: RepairBot
var hud: GameHUD


func _ready() -> void:
	_rng.seed = 20261130
	save_mgr = SaveManager.new()

	arena = OrbitStationArena.new()
	arena.name = "OrbitStationArena"
	add_child(arena)
	arena.meteor.impacted.connect(_on_meteor_impacted)

	bot = RepairBot.new()
	bot.name = "RepairBot"
	add_child(bot)

	hud = GameHUD.new()
	hud.name = "GameHUD"
	add_child(hud)
	hud.start_level_requested.connect(_on_start_level_requested)
	hud.restart_requested.connect(_on_restart_requested)
	hud.next_level_requested.connect(_on_next_level_requested)
	hud.menu_requested.connect(_on_menu_requested)
	hud.pause_toggled.connect(_on_pause_toggled)
	hud.quit_requested.connect(_on_quit_requested)
	hud.mute_toggled.connect(_on_mute_toggled)
	hud.volume_changed.connect(_on_volume_changed)

	_reset_world_state(1, GameState.TITLE)

	if "--capture-screenshots" in OS.get_cmdline_user_args():
		call_deferred("_run_screenshot_capture")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		if game_state == GameState.PLAYING or game_state == GameState.PAUSED:
			toggle_pause()


func _physics_process(delta: float) -> void:
	if game_state != GameState.PLAYING:
		return

	var input_dir := Vector2(
		Input.get_axis(&"move_left", &"move_right"),
		Input.get_axis(&"move_up", &"move_down")
	)
	var press_space := Input.is_action_just_pressed(&"extinguish")
	var press_e := Input.is_action_just_pressed(&"weld")

	step_simulation(delta, input_dir, press_space, press_e)


func step_simulation(delta: float, input_dir: Vector2, press_space: bool, press_e: bool) -> void:
	if game_state != GameState.PLAYING:
		return

	oxygen_time = maxf(0.0, oxygen_time - delta)
	var time_expired := oxygen_time <= 0.0

	# Last 10 seconds urgency tick & pitch boost
	var urgent_now := oxygen_time <= 10.0 and oxygen_time > 0.0
	AudioManager.set_urgency_mode(urgent_now)
	if urgent_now:
		var sec_now := int(ceil(oxygen_time))
		if sec_now != _last_urgent_sec:
			_last_urgent_sec = sec_now
			AudioManager.play_urgent_tick()

	# Active power-up timers
	if turbo_timer > 0.0:
		turbo_timer = maxf(0.0, turbo_timer - delta)
	if double_coolant_timer > 0.0:
		double_coolant_timer = maxf(0.0, double_coolant_timer - delta)
	_apply_bot_buffs()

	# Combo decay timer
	if combo_timer > 0.0:
		combo_timer = maxf(0.0, combo_timer - delta)
		if combo_timer <= 0.0:
			combo_count = 0

	for p in arena.panels:
		p.tick_grace(delta)

	bot.move_step(input_dir, delta)
	AudioManager.update_hover_movement(bot.is_moving, delta)

	_update_cryo_recharge(delta)
	_update_powerup(delta)
	_update_fire_spread(delta)
	_update_meteor_hazard(delta)

	if press_space:
		_handle_extinguish_action()
	if press_e:
		_handle_weld_action()

	var repaired_count := get_repaired_count()

	# Tie rule: if oxygen hits 0 before or simultaneously with final repair -> LOST
	if time_expired:
		_end_game(false)
		return
	if repaired_count >= arena.panels.size():
		_end_game(true)
		return

	_sync_hud()


func _apply_bot_buffs() -> void:
	bot.speed_multiplier = 1.45 if turbo_timer > 0.0 else 1.0
	if turbo_timer > 0.0:
		bot.set_aura_color(Color("#FACC15"))
	elif double_coolant_timer > 0.0:
		bot.set_aura_color(Color("#38BDF8"))
	else:
		bot.set_aura_color(Color("#22D3EE"))


func _update_cryo_recharge(delta: float) -> void:
	var pad_positions := arena.get_cryo_pad_positions()
	var bot_xz := Vector2(bot.position.x, bot.position.z)
	var found_pad := -1
	for i in pad_positions.size():
		if bot_xz.distance_to(pad_positions[i]) <= CRYO_PAD_RADIUS:
			found_pad = i
			break

	var can_charge := found_pad >= 0 and not bot.is_moving and coolant < MAX_COOLANT
	if not can_charge:
		if cryo_timer > 0.0 or is_charging:
			cryo_timer = 0.0
			is_charging = false
			AudioManager.stop_cryo_charge()
		arena.set_cryo_progress(0.0, false, 0)
		return

	active_cryo_pad_index = found_pad
	is_charging = true
	if not AudioManager.is_cryo_charge_playing():
		AudioManager.start_cryo_charge()

	var charge_duration := 1.0 if turbo_timer > 0.0 else CRYO_CHARGE_DURATION
	cryo_timer += delta
	var progress := clampf(cryo_timer / charge_duration, 0.0, 1.0)
	arena.set_cryo_progress(progress, true, active_cryo_pad_index)

	if cryo_timer >= charge_duration:
		coolant = MAX_COOLANT
		cryo_timer = 0.0
		is_charging = false
		arena.set_cryo_progress(0.0, false, active_cryo_pad_index)
		AudioManager.play_cryo_complete()
		_spawn_popup_at_world(bot.position + Vector3(0.0, 1.2, 0.0), "ŞARJ DOLDU!", Color("#7DD3FC"))


func _update_powerup(delta: float) -> void:
	if arena.powerup.active:
		var bot_xz := Vector2(bot.position.x, bot.position.z)
		var p_xz := Vector2(arena.powerup.position.x, arena.powerup.position.z)
		if bot_xz.distance_to(p_xz) <= POWERUP_COLLECT_RADIUS:
			var picked_kind := arena.powerup.kind
			arena.powerup.despawn()
			_apply_powerup(picked_kind)
		return

	powerup_spawn_timer -= delta
	if powerup_spawn_timer <= 0.0:
		var cfg: Dictionary = LEVEL_CONFIGS[current_level]
		powerup_spawn_timer = float(cfg["powerup_interval"])
		var spawn_pt: Vector3 = POWERUP_SPAWN_POINTS[_rng.randi() % POWERUP_SPAWN_POINTS.size()]
		var kind := PowerUpPickup.Kind.TURBO if _rng.randf() < 0.5 else PowerUpPickup.Kind.DOUBLE_COOLANT
		arena.powerup.spawn_at(spawn_pt, kind)


func _apply_powerup(kind: PowerUpPickup.Kind) -> void:
	AudioManager.play_powerup()
	arena.add_camera_shake(0.14)
	if kind == PowerUpPickup.Kind.TURBO:
		turbo_timer = 8.0
		_spawn_popup_at_world(bot.position + Vector3(0.0, 1.3, 0.0), "TURBO HIZ!", Color("#FACC15"))
	else:
		double_coolant_timer = 10.0
		coolant = MAX_COOLANT
		_spawn_popup_at_world(bot.position + Vector3(0.0, 1.3, 0.0), "ÇİFT SOĞUTUCU!", Color("#38BDF8"))
	_apply_bot_buffs()


func _update_fire_spread(delta: float) -> void:
	var burning_panels: Array[SolarPanelUnit] = []
	var extinguished_targets: Array[SolarPanelUnit] = []
	var repaired_targets: Array[SolarPanelUnit] = []
	for p in arena.panels:
		if p.state == SolarPanelUnit.State.BURNING:
			burning_panels.append(p)
		elif p.state == SolarPanelUnit.State.EXTINGUISHED:
			extinguished_targets.append(p)
		elif p.state == SolarPanelUnit.State.REPAIRED and not p.is_protected_from_spread():
			repaired_targets.append(p)

	var preferred_targets := extinguished_targets if not extinguished_targets.is_empty() else repaired_targets
	if burning_panels.is_empty() or preferred_targets.is_empty():
		fire_spread_timer = 0.0
		return

	var cfg: Dictionary = LEVEL_CONFIGS[current_level]
	var spread_interval: float = float(cfg["spread_interval"])
	fire_spread_timer += delta
	if fire_spread_timer >= spread_interval:
		fire_spread_timer = 0.0
		var src := burning_panels[0]
		var target := preferred_targets[0]
		var best_d := src.position.distance_to(target.position)
		for cand in preferred_targets:
			var d := src.position.distance_to(cand.position)
			if d < best_d:
				best_d = d
				target = cand
		target.set_panel_state(SolarPanelUnit.State.BURNING)
		AudioManager.play_fire_spread()
		arena.add_camera_shake(0.16)
		hud.show_warning("Yangın komşu panele sıçradı!")
		_spawn_popup_at_world(target.position + Vector3(0.0, 1.6, 0.0), "YANGIN SIÇRADI!", Color("#FB923C"))


func _update_meteor_hazard(delta: float) -> void:
	var cfg: Dictionary = LEVEL_CONFIGS[current_level]
	var interval: float = float(cfg["meteor_interval"])
	if interval <= 0.0:
		return

	if arena.meteor.active:
		arena.meteor.step(delta)
		return

	meteor_cooldown_timer -= delta
	if meteor_cooldown_timer <= 0.0:
		meteor_cooldown_timer = interval
		var bot_xz := Vector2(bot.position.x, bot.position.z)
		var is_final_panel := get_repaired_count() == arena.panels.size() - 1
		if is_final_panel:
			for p in arena.panels:
				if p.state != SolarPanelUnit.State.REPAIRED:
					if bot_xz.distance_to(Vector2(p.position.x, p.position.z)) <= INTERACT_RADIUS:
						return

		var candidates: Array[int] = []
		for i in arena.panels.size():
			var p := arena.panels[i]
			if p.state != SolarPanelUnit.State.BURNING and not p.is_protected_from_spread():
				candidates.append(i)
		if candidates.is_empty():
			for i in arena.panels.size():
				if arena.panels[i].state != SolarPanelUnit.State.BURNING:
					candidates.append(i)
		if candidates.is_empty():
			candidates.append(_rng.randi() % arena.panels.size())
		var idx: int = candidates[_rng.randi() % candidates.size()]
		arena.meteor.launch(idx, arena.panels[idx].position)
		AudioManager.play_meteor_warn()
		hud.show_warning("Dikkat: Meteor yaklaşıyor!")


func _on_meteor_impacted(panel_idx: int) -> void:
	if game_state != GameState.PLAYING:
		return
	if panel_idx >= 0 and panel_idx < arena.panels.size():
		var panel := arena.panels[panel_idx]
		panel.set_panel_state(SolarPanelUnit.State.BURNING)
		AudioManager.play_meteor_impact()
		arena.add_camera_shake(0.32)
		_spawn_popup_at_world(panel.position + Vector3(0.0, 1.8, 0.0), "METEOR ÇARPTI!", Color("#F87171"))


func _handle_extinguish_action() -> void:
	var panel := _find_nearest_panel()
	if panel == null:
		_trigger_invalid("Yakında yanan panel yok!")
		return
	if panel.state != SolarPanelUnit.State.BURNING:
		_trigger_invalid("Bu paneldeki yangın zaten söndürüldü!")
		return
	var cost := 25 if double_coolant_timer > 0.0 else EXTINGUISH_COST
	if coolant < cost:
		_trigger_invalid("Yetersiz soğutucu! (En az %d gerekli)" % cost)
		return

	coolant -= cost
	fire_spread_timer = 0.0
	var mult := _advance_combo()
	var gained := EXTINGUISH_SCORE * mult
	score += gained
	panel.extinguish()
	AudioManager.play_extinguish()
	if mult >= 2:
		AudioManager.play_combo(mult)
	arena.add_camera_shake(0.14)
	var popup_txt := "+%d  KOMBO x%d!" % [gained, mult] if mult >= 2 else "+%d" % gained
	_spawn_popup_at_world(panel.position + Vector3(0.0, 1.5, 0.0), popup_txt, Color("#7DD3FC"))


func _handle_weld_action() -> void:
	var panel := _find_nearest_panel()
	if panel == null:
		_trigger_invalid("Yakında onarılacak panel yok!")
		return
	if panel.state == SolarPanelUnit.State.BURNING:
		_trigger_invalid("Önce Space ile yangını söndür!")
		return
	if panel.state == SolarPanelUnit.State.REPAIRED:
		_trigger_invalid("Bu panel zaten onarıldı!")
		return

	var mult := _advance_combo()
	var gained := WELD_SCORE * mult
	score += gained
	panel.repair()
	AudioManager.play_weld()
	if mult >= 2:
		AudioManager.play_combo(mult)
	arena.add_camera_shake(0.12)
	var popup_txt := "+%d  KOMBO x%d!" % [gained, mult] if mult >= 2 else "+%d" % gained
	_spawn_popup_at_world(panel.position + Vector3(0.0, 1.5, 0.0), popup_txt, Color("#4ADE80"))


func _advance_combo() -> int:
	if combo_timer > 0.0:
		combo_count = mini(MAX_COMBO, combo_count + 1)
	else:
		combo_count = 1
	combo_timer = COMBO_WINDOW
	max_combo_reached = maxi(max_combo_reached, combo_count)
	return combo_count


func _find_nearest_panel() -> SolarPanelUnit:
	var best: SolarPanelUnit = null
	var best_dist := INTERACT_RADIUS
	var bot_xz := Vector2(bot.position.x, bot.position.z)
	for panel in arena.panels:
		var panel_xz := Vector2(panel.position.x, panel.position.z)
		var d := bot_xz.distance_to(panel_xz)
		if d <= best_dist:
			best_dist = d
			best = panel
	return best


func _trigger_invalid(message: String) -> void:
	hud.show_warning(message)
	AudioManager.play_invalid_warning()


func get_repaired_count() -> int:
	var count := 0
	for panel in arena.panels:
		if panel.state == SolarPanelUnit.State.REPAIRED:
			count += 1
	return count


func calculate_stars(level_num: int, won: bool, final_score: int, remaining_sec: float) -> int:
	if not won:
		return 0
	var cfg: Dictionary = LEVEL_CONFIGS[clampi(level_num, 1, 3)]
	if remaining_sec >= float(cfg["star3_time"]) and final_score >= int(cfg["star3_score"]):
		return 3
	if remaining_sec >= float(cfg["star2_time"]):
		return 2
	return 1


func start_game(level_num: int = 1) -> void:
	var clamped := clampi(level_num, 1, 3)
	_reset_world_state(clamped, GameState.PLAYING)
	AudioManager.set_hover_hum_active(true)


func restart_game() -> void:
	AudioManager.reset_for_restart()
	_reset_world_state(current_level, GameState.PLAYING)
	AudioManager.set_hover_hum_active(true)


func toggle_pause() -> void:
	if game_state == GameState.PLAYING:
		game_state = GameState.PAUSED
		AudioManager.stop_gameplay_loops()
		hud.show_pause_screen(true)
	elif game_state == GameState.PAUSED:
		game_state = GameState.PLAYING
		AudioManager.set_hover_hum_active(true)
		hud.show_pause_screen(false)


func return_to_menu() -> void:
	AudioManager.reset_for_restart()
	_reset_world_state(current_level, GameState.TITLE)


func _reset_world_state(level_num: int, target_state: GameState) -> void:
	current_level = clampi(level_num, 1, 3)
	var cfg: Dictionary = LEVEL_CONFIGS[current_level]
	arena.configure_level(current_level)

	game_state = target_state
	coolant = 0
	score = 0
	oxygen_time = float(cfg["oxygen"])
	cryo_timer = 0.0
	is_charging = false
	active_cryo_pad_index = 0
	combo_count = 0
	combo_timer = 0.0
	max_combo_reached = 1
	last_stars_earned = 0
	last_is_new_record = false
	turbo_timer = 0.0
	double_coolant_timer = 0.0
	powerup_spawn_timer = 6.0
	fire_spread_timer = 0.0
	meteor_cooldown_timer = maxf(6.0, float(cfg["meteor_interval"]) * 0.7)
	_last_urgent_sec = -1

	bot.reset_bot()
	if current_level == 3:
		bot.position = Vector3(-2.85, RepairBot.HOVER_HEIGHT, 0.55)
	for panel in arena.panels:
		panel.reset_panel()
	arena.set_cryo_progress(0.0, false, 0)

	hud.sync_audio_controls(AudioManager.is_muted(), AudioManager.get_volume_percent())
	_sync_hud()

	if target_state == GameState.TITLE:
		AudioManager.stop_gameplay_loops()
		hud.show_title_screen(save_mgr)
	else:
		hud.hide_overlays()
		hud.clear_warning()


func _end_game(won: bool) -> void:
	game_state = GameState.WON if won else GameState.LOST
	cryo_timer = 0.0
	is_charging = false
	bot.is_moving = false
	bot.velocity_xz = Vector2.ZERO
	arena.set_cryo_progress(0.0, false, 0)
	arena.meteor.cancel()

	last_stars_earned = calculate_stars(current_level, won, score, oxygen_time)
	last_is_new_record = save_mgr.record_result(current_level, score, last_stars_earned)

	if won:
		AudioManager.play_win()
		if last_stars_earned > 0:
			AudioManager.play_star_earn(last_stars_earned)
	else:
		AudioManager.play_loss()

	_sync_hud()
	hud.show_result_screen(
		current_level,
		won,
		last_stars_earned,
		score,
		save_mgr.get_best_score(current_level),
		last_is_new_record,
		oxygen_time,
		get_repaired_count(),
		arena.panels.size(),
		max_combo_reached
	)


func _get_tutorial_hint() -> String:
	if current_level != 1 or game_state != GameState.PLAYING:
		return ""
	if coolant < 50 and get_repaired_count() == 0:
		var any_ext := false
		for p in arena.panels:
			if p.state == SolarPanelUnit.State.EXTINGUISHED:
				any_ext = true
		if not any_ext:
			return "İpucu: Kriyo-pedde 2 sn durup soğutucu şarj et!"
	for p in arena.panels:
		if p.state == SolarPanelUnit.State.EXTINGUISHED:
			return "İpucu: Sönmüş panele yaklaşıp E ile kaynak yap!"
	if coolant >= 50:
		return "İpucu: Yanan panele yaklaşıp Space ile söndür!"
	return ""


func _sync_hud() -> void:
	var charge_dur := 1.0 if turbo_timer > 0.0 else CRYO_CHARGE_DURATION
	var progress := clampf(cryo_timer / charge_dur, 0.0, 1.0)
	var p_text := ""
	var p_col := Color("#FEF08A")
	if turbo_timer > 0.0:
		p_text = "TURBO HIZ: %.1f sn" % turbo_timer
		p_col = Color("#FEF08A")
	elif double_coolant_timer > 0.0:
		p_text = "ÇİFT SOĞUTUCU: %.1f sn" % double_coolant_timer
		p_col = Color("#7DD3FC")

	hud.update_stats(
		current_level,
		coolant,
		get_repaired_count(),
		arena.panels.size(),
		oxygen_time,
		score,
		progress,
		is_charging,
		combo_count,
		p_text,
		p_col,
		_get_tutorial_hint()
	)


func _spawn_popup_at_world(world_pos: Vector3, text: String, color: Color) -> void:
	if arena == null or arena.camera == null:
		return
	var screen_pos := arena.camera.unproject_position(world_pos)
	hud.spawn_floating_text(screen_pos, text, color)


func _on_start_level_requested(level_num: int) -> void:
	AudioManager.play_ui_click()
	if save_mgr.is_level_unlocked(level_num):
		start_game(level_num)


func _on_restart_requested() -> void:
	AudioManager.play_ui_click()
	restart_game()


func _on_next_level_requested() -> void:
	AudioManager.play_ui_click()
	if current_level < 3 and save_mgr.is_level_unlocked(current_level + 1):
		start_game(current_level + 1)


const GITHUB_REPO_URL := "https://mertincircioglu.github.io/godot-3d-arcade/"


func _on_menu_requested() -> void:
	AudioManager.play_ui_click()
	return_to_menu()


func _on_quit_requested() -> void:
	AudioManager.play_ui_click()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.location.href = '%s';" % GITHUB_REPO_URL)
	else:
		get_tree().quit(0)


func _on_pause_toggled() -> void:
	AudioManager.play_ui_click()
	toggle_pause()


func _on_mute_toggled(muted: bool) -> void:
	if not muted:
		AudioManager.set_muted(false)
		AudioManager.play_ui_click()
	else:
		AudioManager.play_ui_click()
		AudioManager.set_muted(true)


func _on_volume_changed(percent: float) -> void:
	AudioManager.set_volume_percent(percent)


func _run_screenshot_capture() -> void:
	DirAccess.make_dir_recursive_absolute("res://screenshots")

	# 1. Title screenshot with Level Select (show Dalga 1 completed with 2 stars, Dalga 2 unlocked!)
	var preview_save := SaveManager.new("user://screenshot_preview_save.cfg")
	preview_save.clear_all()
	preview_save.record_result(1, 550, 2)
	save_mgr = preview_save
	_reset_world_state(1, GameState.TITLE)
	hud.selected_level = 2
	hud.show_title_screen(save_mgr)
	await _wait_frames(4)
	_save_viewport_png("res://screenshots/title.png")

	# 2. Gameplay screenshot (Dalga 2: 4 panels, active Meteor warning shadow, Turbo Power-up on deck, KOMBO x2 + floating popup!)
	_reset_world_state(2, GameState.PLAYING)
	arena.panels[0].set_panel_state(SolarPanelUnit.State.REPAIRED)
	arena.panels[1].set_panel_state(SolarPanelUnit.State.EXTINGUISHED)
	arena.panels[2].set_panel_state(SolarPanelUnit.State.BURNING)
	arena.panels[3].set_panel_state(SolarPanelUnit.State.REPAIRED)
	arena.powerup.spawn_at(Vector3(0.2, 0.0, 3.8), PowerUpPickup.Kind.TURBO)
	arena.meteor.set_visual_preview(3, arena.panels[3].position, 0.55)
	coolant = 50
	score = 550
	oxygen_time = 64.0
	combo_count = 2
	combo_timer = 4.5
	turbo_timer = 5.4
	_apply_bot_buffs()
	cryo_timer = 0.72
	is_charging = true
	bot.position = Vector3(0.0, RepairBot.HOVER_HEIGHT, 0.0)
	bot.rotation.y = 0.3
	arena.set_cryo_progress(0.72, true, 0)
	_sync_hud()
	_spawn_popup_at_world(arena.panels[0].position + Vector3(0.0, 1.5, 0.0), "+100  KOMBO x2!", Color("#4ADE80"))
	await _wait_frames(4)
	_save_viewport_png("res://screenshots/gameplay.png")

	# 3. Result screenshot (3-Star Victory with New Record badge & Next Level button!)
	for panel in arena.panels:
		panel.set_panel_state(SolarPanelUnit.State.REPAIRED)
	arena.powerup.despawn()
	arena.meteor.cancel()
	coolant = 75
	score = 950
	oxygen_time = 46.0
	max_combo_reached = 3
	_end_game(true)
	await _wait_frames(4)
	_save_viewport_png("res://screenshots/result.png")

	get_tree().quit(0)


func _wait_frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame


func _save_viewport_png(res_path: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(res_path)
