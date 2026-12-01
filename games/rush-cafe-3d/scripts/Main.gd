extends Node

var rules: CafeRules
var save_data: SaveData
var world: CafeWorld
var hud: CafeHUD

var _capturing_screenshots: bool = false


func _ready() -> void:
	save_data = SaveData.new()
	rules = CafeRules.new()
	rules.active_upgrade = save_data.selected_upgrade

	world = CafeWorld.new()
	world.name = "CafeWorld"
	add_child(world)

	hud = CafeHUD.new()
	hud.name = "CafeHUD"
	add_child(hud)

	hud.start_level_pressed.connect(_on_start_level_pressed)
	hud.restart_pressed.connect(_on_restart_pressed)
	hud.resume_pressed.connect(_on_resume_pressed)
	hud.menu_pressed.connect(_on_menu_pressed)
	hud.next_level_pressed.connect(_on_next_level_pressed)
	hud.quit_pressed.connect(_on_quit_pressed)
	hud.upgrade_selected.connect(_on_upgrade_selected)

	world.sync_visuals(rules, false, 0.0)
	hud.sync_from_rules(rules, save_data)

	if OS.get_cmdline_user_args().has("--capture-screenshots"):
		_capturing_screenshots = true
		call_deferred("_run_screenshot_capture")


func _audio() -> Node:
	return get_tree().root.get_node_or_null("AudioManager") if get_tree() else null


func _process(delta: float) -> void:
	if _capturing_screenshots:
		return

	var am := _audio()

	if Input.is_action_just_pressed("pause_toggle"):
		if rules.phase == CafeRules.Phase.PLAYING or rules.phase == CafeRules.Phase.PAUSED:
			var now_paused := rules.toggle_pause()
			if am:
				am.play_ui_click()
				if now_paused:
					am.stop_all_gameplay_audio()
			hud.sync_from_rules(rules, save_data)
			return

	if rules.phase != CafeRules.Phase.PLAYING:
		if am:
			am.set_barista_moving(false, delta)
		world.sync_visuals(rules, false, delta)
		return

	var move_input := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	var space_pressed := Input.is_action_just_pressed("interact_primary")
	var brew_pressed := Input.is_action_just_pressed("interact_brew")

	var step := rules.step_frame(delta, move_input, space_pressed, brew_pressed)

	if am:
		am.set_barista_moving(bool(step["moved"]), delta)

	if bool(step["urgent_tick"]) and am:
		var pitch := 1.0 + (10.0 - clampf(rules.time_remaining, 0.0, 10.0)) * 0.03
		am.play_urgent_tick(pitch)

	if bool(step["rush_started"]):
		world.trigger_camera_shake(0.16, 0.22)
		hud.show_toast("YOĞUN SAAT! +25 Bonus!", false)

	if bool(step["powerup_collected"]):
		if am:
			am.play_powerup_collect()
		world.trigger_confetti_burst(rules.barista_pos + Vector3(0, 1.2, 0))
		hud.spawn_floating_text("TURBO! 2x Hız", Vector2(560, 290), CafeHUD.C_GOLD)

	if bool(step["patience_expired"]):
		if am:
			am.play_patience_lost()
		world.trigger_camera_shake(0.12, 0.16)
		hud.show_toast("Müşteri sabırsızlandı!", false)

	if bool(step["brew_completed"]):
		if am:
			am.play_brew_ready()
		hud.show_toast("İçecek hazır!", true)

	var action: Dictionary = step["action"]
	if not action.is_empty():
		_handle_action_feedback(action)

	var ended: String = step["game_ended"]
	if ended == "won":
		var stars := rules.compute_stars()
		var is_new_rec := save_data.record_level_win(rules.current_level, rules.score, stars)
		if am:
			am.play_win()
			am.play_star_pop(1.0 + float(stars - 1) * 0.12)
		hud.sync_result_screen(rules, save_data, is_new_rec)
	elif ended == "lost":
		if am:
			am.play_loss()
		hud.sync_result_screen(rules, save_data, false)

	world.sync_visuals(rules, bool(step["moved"]), delta)
	hud.sync_from_rules(rules, save_data)


func _handle_action_feedback(action: Dictionary) -> void:
	var ev: String = action.get("event", "")
	if ev == "frozen":
		return
	var am := _audio()
	if not bool(action.get("ok", false)):
		if am:
			am.play_invalid_warning()
		world.trigger_camera_shake(0.10, 0.14)
		hud.show_toast(action.get("message", "Geçersiz eylem!"), false)
		return

	match ev:
		"pickup", "return_item", "place_ingredient", "pickup_drink":
			if am:
				am.play_pickup(float(action.get("pitch", 1.0)))
		"trash":
			if am:
				am.play_pickup(0.70)
			hud.spawn_floating_text("Çöpe Atıldı!", Vector2(680, 495), CafeHUD.C_CREAM_SOFT)
		"brew_start":
			if am:
				am.start_brew_loop()
		"serve":
			var is_combo := bool(action.get("is_combo", false))
			var mult := int(action.get("combo_mult", 1))
			var pts := int(action.get("points", 100))
			var tip := int(action.get("tip_bonus", 0))
			world.trigger_customer_pop()
			world.trigger_confetti_burst()
			hud.pop_score_pill()
			if is_combo:
				world.trigger_camera_shake(0.14, 0.16)
			if rules.phase != CafeRules.Phase.WON and am:
				am.play_serve(is_combo)
			var txt := "+%d" % pts
			if mult >= 2:
				txt += " • KOMBO x%d!" % mult
			hud.spawn_floating_text(txt, Vector2(730, 355), CafeHUD.C_GOLD if mult >= 2 else CafeHUD.C_MINT)
			if tip > 0:
				hud.spawn_floating_text("+%d BAHŞİŞ!" % tip, Vector2(760, 405), CafeHUD.C_CREAM)


func _on_start_level_pressed(level_idx: int) -> void:
	if not save_data.is_level_unlocked(level_idx):
		return
	var am := _audio()
	if am:
		am.stop_all_gameplay_audio()
	hud.clear_floating_texts()
	rules.start_level(level_idx, save_data.selected_upgrade)
	world.sync_visuals(rules, false, 0.0)
	hud.sync_from_rules(rules, save_data)


func _on_restart_pressed() -> void:
	var am := _audio()
	if am:
		am.stop_all_gameplay_audio()
	hud.clear_floating_texts()
	rules.restart_game()
	world.sync_visuals(rules, false, 0.0)
	hud.sync_from_rules(rules, save_data)


func _on_resume_pressed() -> void:
	rules.set_paused(false)
	hud.sync_from_rules(rules, save_data)


const GITHUB_REPO_URL := "https://mertincircioglu.github.io/godot-3d-arcade/"


func _on_menu_pressed() -> void:
	var am := _audio()
	if am:
		am.stop_all_gameplay_audio()
	hud.clear_floating_texts()
	rules.reset_to_title(rules.current_level)
	world.sync_visuals(rules, false, 0.0)
	hud.sync_from_rules(rules, save_data)


func _on_quit_pressed() -> void:
	var am := _audio()
	if am:
		am.play_ui_click()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.location.href = '%s';" % GITHUB_REPO_URL)
	else:
		get_tree().quit(0)


func _on_next_level_pressed() -> void:
	var next_lvl := mini(3, rules.current_level + 1)
	_on_start_level_pressed(next_lvl)


func _on_upgrade_selected(upgrade_id: String) -> void:
	save_data.set_upgrade(upgrade_id)
	rules.active_upgrade = upgrade_id


func _run_screenshot_capture() -> void:
	var dir_path := ProjectSettings.globalize_path("res://screenshots")
	DirAccess.make_dir_recursive_absolute(dir_path)

	# Isolated preview save data (does not modify real user://save.cfg)
	var preview_save := SaveData.new("user://screenshot_preview_unused.cfg")
	preview_save.best_scores = {1: 710, 2: 960, 3: 0}
	preview_save.best_stars = {1: 3, 2: 2, 3: 0}
	preview_save.selected_upgrade = "fast_brew"

	# 1. Title screenshot: 3-Day level selection menu with stars & best scores
	rules.reset_to_title(2)
	hud.selected_menu_level = 2
	world.sync_visuals(rules, false, 0.0)
	hud.sync_from_rules(rules, preview_save)
	await _wait_frames(3)
	await _save_viewport_png(dir_path + "/title.png")

	# 2. Gameplay screenshot: Day 2 showcasing Pastry station, Kapuçino + Pasta orders with patience bars,
	#    Golden Bean power-up on floor, KOMBO x2 badge, floating score popup & confetti burst!
	rules.start_level(2, "fast_brew")
	rules.time_remaining = 62.0
	rules.orders_served = 3
	rules.score = 465
	rules.combo_streak = 2
	rules.time_since_last_serve = 3.0
	rules.active_orders = [
		{"recipe": "Kapuçino", "patience": 28.0, "max_patience": 36.0},
		{"recipe": "Pasta", "patience": 19.0, "max_patience": 36.0},
	]
	rules.held_item = "Kapuçino"
	rules.barista_pos = Vector3(0.3, 0.0, 0.35)
	rules.barista_facing = 0.85
	rules.station_brewing = true
	rules.station_brew_target = "Latte"
	rules.station_brew_timer = 1.05
	rules.spawn_powerup_now(Vector3(-1.3, 0.0, 2.0))
	world.trigger_confetti_burst(Vector3(4.55, 1.7, 0.15))
	world.sync_visuals(rules, false, 0.25)
	world.barista_root.rotation.y = 0.85
	hud.sync_from_rules(rules, preview_save)
	hud.spawn_floating_text("+155 • KOMBO x2!", Vector2(735, 325), CafeHUD.C_GOLD, true)
	await _wait_frames(3)
	await _save_viewport_png(dir_path + "/gameplay.png")

	# 3. Result screenshot: Day 2 Completed with 3 stars, New Record badge, Upgrade Picker, Next/Retry/Menu
	hud.clear_floating_texts()
	rules.phase = CafeRules.Phase.WON
	rules.orders_served = 7
	rules.score = 1120
	rules.time_remaining = 22.0
	rules.held_item = ""
	rules.active_orders.clear()
	rules.station_brewing = false
	rules.powerup_active = false
	preview_save.best_scores[2] = 1120
	preview_save.best_stars[2] = 3
	world.sync_visuals(rules, false, 0.1)
	hud.sync_from_rules(rules, preview_save)
	hud.sync_result_screen(rules, preview_save, true)
	await _wait_frames(3)
	await _save_viewport_png(dir_path + "/result.png")

	get_tree().quit(0)


func _wait_frames(count: int) -> void:
	for _i in range(count):
		await get_tree().process_frame


func _save_viewport_png(abs_path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(abs_path)
