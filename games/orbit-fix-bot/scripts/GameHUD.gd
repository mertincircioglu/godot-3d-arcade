class_name GameHUD
extends CanvasLayer
## Turkish HUD with level select, star rating, combo popups, power-up status, tutorial hints, and pause menu.

signal start_level_requested(level_num: int)
signal restart_requested
signal next_level_requested
signal menu_requested
signal pause_toggled
signal quit_requested
signal mute_toggled(muted: bool)
signal volume_changed(percent: float)

const LEVEL_CARDS_META := {
	1: {"title": "Dalga 1", "subtitle": "İlk Müdahale", "desc": "3 Panel • 100 sn\nAteş Sıçraması"},
	2: {"title": "Dalga 2", "subtitle": "Meteor Yağmuru", "desc": "4 Panel • 95 sn\nMeteor Uyarısı"},
	3: {"title": "Dalga 3", "subtitle": "Çift Kriyo", "desc": "5 Panel • 90 sn\n2 Ped + Hızlı Tempo"},
}

var selected_level: int = 1

var _coolant_value_label: Label
var _coolant_bar: ProgressBar
var _target_value_label: Label
var _wave_badge_label: Label
var _oxygen_pill: PanelContainer
var _oxygen_label: Label
var _score_pill: PanelContainer
var _score_label: Label
var _mute_button: Button
var _volume_slider: HSlider
var _pause_hud_button: Button
var _restart_hud_button: Button

var _charge_pill: PanelContainer
var _charge_label: Label
var _powerup_pill: PanelContainer
var _powerup_label: Label
var _combo_pill: PanelContainer
var _combo_label: Label
var _tutorial_pill: PanelContainer
var _tutorial_label: Label
var _warning_pill: PanelContainer
var _warning_label: Label
var _warning_timer: float = 0.0
var _floating_layer: Control

var _title_overlay: Control
var _level_buttons: Dictionary = {}
var _level_star_labels: Dictionary = {}
var _level_best_labels: Dictionary = {}
var _level_lock_labels: Dictionary = {}
var _start_button: Button

var _pause_overlay: Control
var _result_overlay: Control
var _result_title_label: Label
var _result_stars_label: Label
var _result_record_badge: Label
var _result_summary_label: Label
var _result_next_button: Button

var _suppress_audio_signals: bool = false
var _last_score_shown: int = 0
var _urgent_pulse_time: float = 0.0
var _is_urgent: bool = false


func _ready() -> void:
	layer = 10
	_build_ui()


func _process(delta: float) -> void:
	if _warning_timer > 0.0:
		_warning_timer = maxf(0.0, _warning_timer - delta)
		if _warning_timer <= 0.0:
			_warning_pill.visible = false
		elif _warning_timer < 0.35:
			_warning_pill.modulate.a = _warning_timer / 0.35
		else:
			_warning_pill.modulate.a = 1.0

	if _is_urgent and _oxygen_pill != null:
		_urgent_pulse_time += delta * 7.5
		var s := 1.0 + sin(_urgent_pulse_time) * 0.065
		_oxygen_pill.scale = Vector2(s, s)
	elif _oxygen_pill != null:
		_oxygen_pill.scale = Vector2.ONE


func _build_ui() -> void:
	var root := Control.new()
	root.name = "HudRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_floating_layer = Control.new()
	_floating_layer.name = "FloatingTextLayer"
	_floating_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_floating_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_floating_layer)

	# 1. Top-Left Status Card
	var top_left_card := _make_card(Color(0.045, 0.075, 0.145, 0.88), Color("#22D3EE"), 14)
	top_left_card.position = Vector2(20, 14)
	top_left_card.custom_minimum_size = Vector2(296, 94)
	root.add_child(top_left_card)

	var tl_vbox := VBoxContainer.new()
	tl_vbox.add_theme_constant_override("separation", 5)
	top_left_card.add_child(tl_vbox)

	var coolant_row := HBoxContainer.new()
	tl_vbox.add_child(coolant_row)

	var coolant_title := _make_label("Soğutucu / Şarj", 15, Color("#E2F8FF"), true)
	coolant_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coolant_row.add_child(coolant_title)

	_coolant_value_label = _make_label("0/100", 15, Color("#7DD3FC"), true)
	coolant_row.add_child(_coolant_value_label)

	_coolant_bar = ProgressBar.new()
	_coolant_bar.min_value = 0.0
	_coolant_bar.max_value = 100.0
	_coolant_bar.value = 0.0
	_coolant_bar.show_percentage = false
	_coolant_bar.custom_minimum_size = Vector2(0, 13)
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color("#162338")
	bar_bg.border_color = Color("#334155")
	bar_bg.set_border_width_all(1)
	bar_bg.set_corner_radius_all(6)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color("#22D3EE")
	bar_fill.set_corner_radius_all(6)
	_coolant_bar.add_theme_stylebox_override("background", bar_bg)
	_coolant_bar.add_theme_stylebox_override("fill", bar_fill)
	tl_vbox.add_child(_coolant_bar)

	var target_row := HBoxContainer.new()
	tl_vbox.add_child(target_row)

	_wave_badge_label = _make_label("Dalga 1/3", 14, Color("#38BDF8"), true)
	target_row.add_child(_wave_badge_label)

	var sep_lbl := _make_label(" • Hedef", 14, Color("#E2F8FF"), true)
	sep_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	target_row.add_child(sep_lbl)

	var check_badge := PanelContainer.new()
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color("#22C55E")
	badge_style.set_corner_radius_all(5)
	badge_style.set_content_margin_all(2)
	check_badge.add_theme_stylebox_override("panel", badge_style)
	check_badge.custom_minimum_size = Vector2(21, 21)
	var badge_txt := _make_label("✓", 13, Color("#052E16"), true)
	badge_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	check_badge.add_child(badge_txt)
	target_row.add_child(check_badge)

	var spacer_t := Control.new()
	spacer_t.custom_minimum_size = Vector2(6, 0)
	target_row.add_child(spacer_t)

	_target_value_label = _make_label("0/3", 16, Color("#E2F8FF"), true)
	target_row.add_child(_target_value_label)

	# Sub-pills under Top-Left card (Cryo charge + Power-up timer)
	var left_sub_vbox := VBoxContainer.new()
	left_sub_vbox.position = Vector2(20, 114)
	left_sub_vbox.add_theme_constant_override("separation", 6)
	root.add_child(left_sub_vbox)

	_charge_pill = _make_card(Color(0.05, 0.14, 0.24, 0.90), Color("#22D3EE"), 12)
	_charge_pill.custom_minimum_size = Vector2(200, 32)
	_charge_pill.visible = false
	left_sub_vbox.add_child(_charge_pill)

	_charge_label = _make_label("Kriyo Şarj: %0", 14, Color("#7DD3FC"), true)
	_charge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_charge_pill.add_child(_charge_label)

	_powerup_pill = _make_card(Color(0.20, 0.14, 0.03, 0.92), Color("#FACC15"), 12)
	_powerup_pill.custom_minimum_size = Vector2(228, 32)
	_powerup_pill.visible = false
	left_sub_vbox.add_child(_powerup_pill)

	_powerup_label = _make_label("TURBO: 8.0 sn", 14, Color("#FEF08A"), true)
	_powerup_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_powerup_pill.add_child(_powerup_label)

	# 2. Top-Center Oxygen Pill + Combo / Tutorial Pill
	_oxygen_pill = _make_card(Color(0.045, 0.075, 0.145, 0.88), Color("#38BDF8"), 18)
	_oxygen_pill.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_oxygen_pill.offset_left = -134
	_oxygen_pill.offset_right = 134
	_oxygen_pill.offset_top = 14
	_oxygen_pill.offset_bottom = 54
	_oxygen_pill.pivot_offset = Vector2(134, 20)
	root.add_child(_oxygen_pill)

	_oxygen_label = _make_label("Oksijen Süresi: 100 sn", 17, Color("#FBBF24"), true)
	_oxygen_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_oxygen_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_oxygen_pill.add_child(_oxygen_label)

	_combo_pill = _make_card(Color(0.24, 0.14, 0.03, 0.94), Color("#FACC15"), 14)
	_combo_pill.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_combo_pill.offset_left = -96
	_combo_pill.offset_right = 96
	_combo_pill.offset_top = 60
	_combo_pill.offset_bottom = 92
	_combo_pill.pivot_offset = Vector2(96, 16)
	_combo_pill.visible = false
	root.add_child(_combo_pill)

	_combo_label = _make_label("KOMBO x2!", 15, Color("#FDE047"), true)
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_pill.add_child(_combo_label)

	_tutorial_pill = _make_card(Color(0.05, 0.11, 0.21, 0.86), Color("#38BDF8"), 12)
	_tutorial_pill.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_tutorial_pill.offset_left = -225
	_tutorial_pill.offset_right = 225
	_tutorial_pill.offset_top = 60
	_tutorial_pill.offset_bottom = 92
	_tutorial_pill.visible = false
	root.add_child(_tutorial_pill)

	_tutorial_label = _make_label("", 13, Color("#BAE6FD"), false)
	_tutorial_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tutorial_pill.add_child(_tutorial_label)

	# 3. Top-Right Score & Compact Audio / Pause / Restart Bar
	var top_right_vbox := VBoxContainer.new()
	top_right_vbox.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_right_vbox.offset_left = -384
	top_right_vbox.offset_right = -16
	top_right_vbox.offset_top = 12
	top_right_vbox.offset_bottom = 100
	top_right_vbox.add_theme_constant_override("separation", 5)
	root.add_child(top_right_vbox)

	var score_row := HBoxContainer.new()
	score_row.alignment = BoxContainer.ALIGNMENT_END
	top_right_vbox.add_child(score_row)

	_score_pill = _make_card(Color(0.045, 0.075, 0.145, 0.88), Color("#38BDF8"), 16)
	_score_pill.custom_minimum_size = Vector2(162, 36)
	_score_pill.pivot_offset = Vector2(81, 18)
	score_row.add_child(_score_pill)

	_score_label = _make_label("Puan: 0", 18, Color("#7DD3FC"), true)
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_score_pill.add_child(_score_label)

	var controls_pill := _make_card(Color(0.045, 0.075, 0.145, 0.90), Color("#38BDF8"), 14)
	controls_pill.custom_minimum_size = Vector2(368, 40)
	top_right_vbox.add_child(controls_pill)

	var ctrl_hbox := HBoxContainer.new()
	ctrl_hbox.add_theme_constant_override("separation", 6)
	ctrl_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	controls_pill.add_child(ctrl_hbox)

	_mute_button = _make_toolbar_button("Ses: Açık")
	_mute_button.toggle_mode = true
	_mute_button.pressed.connect(_on_mute_pressed)
	ctrl_hbox.add_child(_mute_button)

	var vol_box := VBoxContainer.new()
	vol_box.add_theme_constant_override("separation", 0)
	vol_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ctrl_hbox.add_child(vol_box)

	var vol_lbl := _make_label("Ses Düzeyi", 10, Color("#BAE6FD"), false)
	vol_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vol_box.add_child(vol_lbl)

	_volume_slider = HSlider.new()
	_volume_slider.min_value = 0.0
	_volume_slider.max_value = 100.0
	_volume_slider.step = 1.0
	_volume_slider.value = 80.0
	_volume_slider.custom_minimum_size = Vector2(76, 15)
	_volume_slider.value_changed.connect(_on_volume_slider_changed)
	vol_box.add_child(_volume_slider)

	_pause_hud_button = _make_toolbar_button("Duraklat")
	_pause_hud_button.pressed.connect(func() -> void: pause_toggled.emit())
	ctrl_hbox.add_child(_pause_hud_button)

	_restart_hud_button = _make_toolbar_button("Tekrar")
	_restart_hud_button.pressed.connect(func() -> void: restart_requested.emit())
	ctrl_hbox.add_child(_restart_hud_button)

	# 4. Warning Toast
	_warning_pill = _make_card(Color(0.24, 0.06, 0.08, 0.92), Color("#F87171"), 14)
	_warning_pill.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_warning_pill.offset_left = -225
	_warning_pill.offset_right = 225
	_warning_pill.offset_top = -108
	_warning_pill.offset_bottom = -70
	_warning_pill.visible = false
	root.add_child(_warning_pill)

	_warning_label = _make_label("", 15, Color("#FECACA"), true)
	_warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warning_pill.add_child(_warning_label)

	# 5. Bottom-Center Key Hints Bar
	var hints_hbox := HBoxContainer.new()
	hints_hbox.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hints_hbox.offset_left = -450
	hints_hbox.offset_right = 450
	hints_hbox.offset_top = -60
	hints_hbox.offset_bottom = -14
	hints_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hints_hbox.add_theme_constant_override("separation", 12)
	root.add_child(hints_hbox)

	hints_hbox.add_child(_make_key_hint("WASD / Oklar", "Hareket"))
	hints_hbox.add_child(_make_key_hint("Space", "Söndür"))
	hints_hbox.add_child(_make_key_hint("E", "Kaynak / Onar"))
	hints_hbox.add_child(_make_key_hint("Esc / P", "Duraklat"))

	# 6. Overlays
	_title_overlay = _build_title_overlay()
	root.add_child(_title_overlay)

	_pause_overlay = _build_pause_overlay()
	_pause_overlay.visible = false
	root.add_child(_pause_overlay)

	_result_overlay = _build_result_overlay()
	_result_overlay.visible = false
	root.add_child(_result_overlay)


func _build_title_overlay() -> Control:
	var overlay := ColorRect.new()
	overlay.name = "TitleOverlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.02, 0.04, 0.09, 0.62)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var card := _make_card(Color(0.05, 0.085, 0.17, 0.96), Color("#22D3EE"), 20)
	card.custom_minimum_size = Vector2(740, 410)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(vbox)

	var title := _make_label("YÖRÜNGE TAMİR BOTU", 28, Color("#E2F8FF"), true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var subtitle := _make_label("ORBIT FIX BOT — 3 DALGA GÖREVİ", 14, Color("#38BDF8"), true)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(subtitle)

	var desc := _make_label(
		"Kriyo-pedde 2 sn durup şarj et • Space ile söndür • E ile kaynakla onar • Kombo ve güçlendirmeleri yakala!",
		14, Color("#CBD5E1"), false
	)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(desc)

	var levels_hbox := HBoxContainer.new()
	levels_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	levels_hbox.add_theme_constant_override("separation", 14)
	vbox.add_child(levels_hbox)

	for lvl in range(1, 4):
		var meta: Dictionary = LEVEL_CARDS_META[lvl]
		var lvl_btn := Button.new()
		lvl_btn.custom_minimum_size = Vector2(215, 162)
		lvl_btn.focus_mode = Control.FOCUS_NONE
		lvl_btn.pressed.connect(func() -> void: _select_level(lvl))
		levels_hbox.add_child(lvl_btn)
		_level_buttons[lvl] = lvl_btn

		var margin := MarginContainer.new()
		margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 10)
		margin.add_theme_constant_override("margin_right", 10)
		margin.add_theme_constant_override("margin_top", 10)
		margin.add_theme_constant_override("margin_bottom", 10)
		lvl_btn.add_child(margin)

		var lv := VBoxContainer.new()
		lv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lv.add_theme_constant_override("separation", 4)
		margin.add_child(lv)

		var t_lbl := _make_label("%s: %s" % [meta["title"], meta["subtitle"]], 14, Color("#E2F8FF"), true)
		t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lv.add_child(t_lbl)

		var d_lbl := _make_label(meta["desc"], 12, Color("#94A3B8"), false)
		d_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lv.add_child(d_lbl)

		var s_lbl := _make_label("☆☆☆", 20, Color("#FACC15"), true)
		s_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lv.add_child(s_lbl)
		_level_star_labels[lvl] = s_lbl

		var b_lbl := _make_label("En Yüksek: 0", 12, Color("#7DD3FC"), false)
		b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lv.add_child(b_lbl)
		_level_best_labels[lvl] = b_lbl

		var lock_lbl := _make_label("", 11, Color("#F87171"), true)
		lock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lv.add_child(lock_lbl)
		_level_lock_labels[lvl] = lock_lbl

	var btn_box := CenterContainer.new()
	vbox.add_child(btn_box)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	btn_box.add_child(btn_row)

	_start_button = _make_primary_button("Başla (Dalga 1)", Color("#22D3EE"), Color("#062030"))
	_start_button.custom_minimum_size = Vector2(240, 48)
	_start_button.pressed.connect(func() -> void: start_level_requested.emit(selected_level))
	btn_row.add_child(_start_button)

	var exit_btn := _make_primary_button("Çıkış (Portal)" if OS.has_feature("web") else "Çıkış", Color("#EF4444"), Color("#FFFFFF"))
	exit_btn.custom_minimum_size = Vector2(180, 48)
	exit_btn.pressed.connect(func() -> void: quit_requested.emit())
	btn_row.add_child(exit_btn)

	return overlay


func _build_pause_overlay() -> Control:
	var overlay := ColorRect.new()
	overlay.name = "PauseOverlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.02, 0.04, 0.09, 0.68)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var card := _make_card(Color(0.05, 0.085, 0.17, 0.96), Color("#38BDF8"), 20)
	card.custom_minimum_size = Vector2(400, 325)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(vbox)

	var title := _make_label("DURAKLATILDI", 26, Color("#E2F8FF"), true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var resume_btn := _make_primary_button("Devam Et", Color("#22D3EE"), Color("#062030"))
	resume_btn.custom_minimum_size = Vector2(240, 44)
	resume_btn.pressed.connect(func() -> void: pause_toggled.emit())
	vbox.add_child(resume_btn)

	var retry_btn := _make_primary_button("Tekrar", Color("#334155"), Color("#E2F8FF"))
	retry_btn.custom_minimum_size = Vector2(240, 42)
	retry_btn.pressed.connect(func() -> void: restart_requested.emit())
	vbox.add_child(retry_btn)

	var menu_btn := _make_primary_button("Ana Menü", Color("#1E293B"), Color("#BAE6FD"))
	menu_btn.custom_minimum_size = Vector2(240, 42)
	menu_btn.pressed.connect(func() -> void: menu_requested.emit())
	vbox.add_child(menu_btn)

	var exit_btn := _make_primary_button("Çıkış (Portal)" if OS.has_feature("web") else "Çıkış", Color("#EF4444"), Color("#FFFFFF"))
	exit_btn.custom_minimum_size = Vector2(240, 42)
	exit_btn.pressed.connect(func() -> void: quit_requested.emit())
	vbox.add_child(exit_btn)

	return overlay


func _build_result_overlay() -> Control:
	var overlay := ColorRect.new()
	overlay.name = "ResultOverlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.02, 0.04, 0.09, 0.65)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var card := _make_card(Color(0.05, 0.085, 0.17, 0.96), Color("#38BDF8"), 20)
	card.custom_minimum_size = Vector2(540, 355)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(vbox)

	var header := _make_label("SONUÇ", 13, Color("#7DD3FC"), true)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(header)

	_result_title_label = _make_label("DALGA 1 TAMAMLANDI!", 25, Color("#4ADE80"), true)
	_result_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_result_title_label)

	_result_stars_label = _make_label("★ ★ ★", 36, Color("#FACC15"), true)
	_result_stars_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_result_stars_label)

	_result_record_badge = _make_label("YENİ REKOR!", 15, Color("#FDE047"), true)
	_result_record_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_record_badge.visible = false
	vbox.add_child(_result_record_badge)

	_result_summary_label = _make_label("", 16, Color("#E2F8FF"), false)
	_result_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_result_summary_label)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 12)
	vbox.add_child(btns)

	_result_next_button = _make_primary_button("Sonraki Bölüm", Color("#4ADE80"), Color("#052E16"))
	_result_next_button.custom_minimum_size = Vector2(165, 44)
	_result_next_button.pressed.connect(func() -> void: next_level_requested.emit())
	btns.add_child(_result_next_button)

	var retry_btn := _make_primary_button("Tekrar", Color("#22D3EE"), Color("#062030"))
	retry_btn.custom_minimum_size = Vector2(130, 44)
	retry_btn.pressed.connect(func() -> void: restart_requested.emit())
	btns.add_child(retry_btn)

	var menu_btn := _make_primary_button("Menü", Color("#334155"), Color("#E2F8FF"))
	menu_btn.custom_minimum_size = Vector2(115, 44)
	menu_btn.pressed.connect(func() -> void: menu_requested.emit())
	btns.add_child(menu_btn)

	return overlay


func refresh_level_select(save_mgr: SaveManager) -> void:
	for lvl in range(1, 4):
		var unlocked := save_mgr.is_level_unlocked(lvl)
		var stars := save_mgr.get_stars(lvl)
		var best := save_mgr.get_best_score(lvl)

		var btn: Button = _level_buttons[lvl]
		btn.disabled = not unlocked
		var s_lbl: Label = _level_star_labels[lvl]
		s_lbl.text = _format_stars(stars)
		s_lbl.add_theme_color_override("font_color", Color("#FACC15") if stars > 0 else Color("#475569"))

		var b_lbl: Label = _level_best_labels[lvl]
		b_lbl.text = "En Yüksek: %d" % best

		var lock_lbl: Label = _level_lock_labels[lvl]
		lock_lbl.text = "" if unlocked else "Kilitli (Dalga %d ≥ 1★)" % (lvl - 1)

	if not save_mgr.is_level_unlocked(selected_level):
		selected_level = 1
	_style_level_buttons(save_mgr)


func _select_level(lvl: int) -> void:
	selected_level = lvl
	_start_button.text = "Başla (Dalga %d)" % selected_level
	for i in range(1, 4):
		var btn: Button = _level_buttons[i]
		var is_sel := (i == selected_level)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#132A46") if is_sel else Color("#0C1628")
		sb.border_color = Color("#22D3EE") if is_sel else Color("#334155")
		sb.set_border_width_all(3 if is_sel else 1)
		sb.set_corner_radius_all(12)
		btn.add_theme_stylebox_override("normal", sb)
		var hov := sb.duplicate() as StyleBoxFlat
		hov.bg_color = Color("#183658")
		btn.add_theme_stylebox_override("hover", hov)
		btn.add_theme_stylebox_override("pressed", hov)


func _style_level_buttons(save_mgr: SaveManager) -> void:
	_select_level(selected_level)
	for i in range(1, 4):
		if not save_mgr.is_level_unlocked(i):
			var btn: Button = _level_buttons[i]
			var dis := StyleBoxFlat.new()
			dis.bg_color = Color(0.06, 0.08, 0.13, 0.75)
			dis.border_color = Color("#1E293B")
			dis.set_border_width_all(1)
			dis.set_corner_radius_all(12)
			btn.add_theme_stylebox_override("disabled", dis)


func _format_stars(stars: int) -> String:
	var out := ""
	for i in range(3):
		out += "★" if i < stars else "☆"
		if i < 2:
			out += " "
	return out


func update_stats(
	level_num: int,
	coolant: int,
	repaired_count: int,
	total_panels: int,
	oxygen_seconds: float,
	score: int,
	cryo_progress: float,
	is_charging: bool,
	combo_mult: int,
	powerup_text: String,
	powerup_color: Color,
	tutorial_text: String
) -> void:
	_wave_badge_label.text = "Dalga %d/3" % level_num
	_coolant_value_label.text = "%d/100" % coolant
	_coolant_bar.value = float(coolant)
	_target_value_label.text = "%d/%d" % [repaired_count, total_panels]

	var display_sec := maxi(0, int(ceil(oxygen_seconds)))
	_oxygen_label.text = "Oksijen Süresi: %d sn" % display_sec
	_is_urgent = display_sec <= 10 and display_sec > 0
	if display_sec <= 10:
		_oxygen_label.add_theme_color_override("font_color", Color("#F87171"))
	elif display_sec <= 25:
		_oxygen_label.add_theme_color_override("font_color", Color("#FB923C"))
	else:
		_oxygen_label.add_theme_color_override("font_color", Color("#FBBF24"))

	_score_label.text = "Puan: %d" % score
	if score > _last_score_shown and _score_pill != null:
		var tw := create_tween()
		tw.tween_property(_score_pill, "scale", Vector2(1.12, 1.12), 0.08)
		tw.tween_property(_score_pill, "scale", Vector2.ONE, 0.12)
	_last_score_shown = score

	_charge_pill.visible = is_charging
	if is_charging:
		var pct := int(clampf(cryo_progress * 100.0, 0.0, 100.0))
		_charge_label.text = "Kriyo Şarj: %%%d" % pct

	_powerup_pill.visible = not powerup_text.is_empty()
	if _powerup_pill.visible:
		_powerup_label.text = powerup_text
		_powerup_label.add_theme_color_override("font_color", powerup_color)

	if combo_mult >= 2:
		_combo_pill.visible = true
		_combo_label.text = "KOMBO x%d!" % combo_mult
		_tutorial_pill.visible = false
	else:
		_combo_pill.visible = false
		_tutorial_pill.visible = not tutorial_text.is_empty()
		if _tutorial_pill.visible:
			_tutorial_label.text = tutorial_text


func spawn_floating_text(screen_pos: Vector2, text: String, color: Color) -> void:
	if _floating_layer == null:
		return
	var lbl := _make_label(text, 20, color, true)
	lbl.position = screen_pos - Vector2(60, 18)
	lbl.pivot_offset = Vector2(60, 14)
	lbl.scale = Vector2(0.75, 0.75)
	_floating_layer.add_child(lbl)

	var tw := create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 54.0, 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector2(1.12, 1.12), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.45).set_delay(0.5)
	tw.chain().tween_callback(lbl.queue_free)


func show_warning(message: String) -> void:
	_warning_label.text = message
	_warning_pill.visible = true
	_warning_pill.modulate.a = 1.0
	_warning_timer = 1.8


func clear_warning() -> void:
	_warning_timer = 0.0
	_warning_pill.visible = false


func show_title_screen(save_mgr: SaveManager) -> void:
	refresh_level_select(save_mgr)
	_title_overlay.visible = true
	_pause_overlay.visible = false
	_result_overlay.visible = false
	_is_urgent = false
	clear_warning()


func hide_overlays() -> void:
	_title_overlay.visible = false
	_pause_overlay.visible = false
	_result_overlay.visible = false


func show_pause_screen(paused: bool) -> void:
	_pause_overlay.visible = paused
	if paused:
		_is_urgent = false


func show_result_screen(
	level_num: int,
	won: bool,
	stars: int,
	score: int,
	best_score: int,
	is_new_record: bool,
	remaining_seconds: float,
	repaired_count: int,
	total_panels: int,
	max_combo: int
) -> void:
	_title_overlay.visible = false
	_pause_overlay.visible = false
	_result_overlay.visible = true
	_is_urgent = false
	clear_warning()

	if won:
		_result_title_label.text = "DALGA %d TAMAMLANDI!" % level_num
		_result_title_label.add_theme_color_override("font_color", Color("#4ADE80"))
	else:
		_result_title_label.text = "OKSİJEN TÜKENDİ!"
		_result_title_label.add_theme_color_override("font_color", Color("#F87171"))

	_result_stars_label.text = _format_stars(stars)
	_result_stars_label.add_theme_color_override("font_color", Color("#FACC15") if stars > 0 else Color("#475569"))
	_result_record_badge.visible = is_new_record and score > 0
	_result_next_button.visible = won and level_num < 3

	var sec := maxi(0, int(ceil(remaining_seconds)))
	_result_summary_label.text = (
		"Puan: %d   •   En Yüksek: %d\n"
		+ "Onarılan Panel: %d/%d   •   Kalan Süre: %d sn\n"
		+ "En Yüksek Kombo: x%d"
	) % [score, best_score, repaired_count, total_panels, sec, max_combo]


func sync_audio_controls(muted: bool, volume_percent: float) -> void:
	_suppress_audio_signals = true
	_mute_button.button_pressed = muted
	_mute_button.text = "Ses: Kapalı" if muted else "Ses: Açık"
	_volume_slider.value = volume_percent
	_suppress_audio_signals = false


func _make_card(bg: Color, border: Color, radius: int) -> PanelContainer:
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	card.add_theme_stylebox_override("panel", sb)
	return card


func _make_label(text: String, font_size: int, color: Color, bold: bool) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	if bold:
		lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.58))
		lbl.add_theme_constant_override("outline_size", 2)
	return lbl


func _make_toolbar_button(text: String) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.add_theme_font_size_override("font_size", 11)
	btn.add_theme_color_override("font_color", Color("#E2F8FF"))
	btn.focus_mode = Control.FOCUS_NONE
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#13233A")
	normal.border_color = Color("#38BDF8")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(8)
	normal.content_margin_left = 7
	normal.content_margin_right = 7
	normal.content_margin_top = 3
	normal.content_margin_bottom = 3
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#1E3A5F")
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	return btn


func _make_primary_button(text: String, bg_col: Color, fg_col: Color) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.add_theme_font_size_override("font_size", 17)
	btn.add_theme_color_override("font_color", fg_col)
	btn.add_theme_color_override("font_hover_color", fg_col)
	btn.add_theme_color_override("font_pressed_color", fg_col)
	btn.focus_mode = Control.FOCUS_NONE
	var normal := StyleBoxFlat.new()
	normal.bg_color = bg_col
	normal.set_corner_radius_all(12)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg_col.lightened(0.14)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	return btn


func _make_key_hint(key_text: String, action_text: String) -> PanelContainer:
	var card := _make_card(Color(0.045, 0.075, 0.145, 0.88), Color("#22D3EE"), 14)
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 7)
	card.add_child(hbox)

	var key_badge := PanelContainer.new()
	var kstyle := StyleBoxFlat.new()
	kstyle.bg_color = Color("#38BDF8")
	kstyle.set_corner_radius_all(7)
	kstyle.content_margin_left = 8
	kstyle.content_margin_right = 8
	kstyle.content_margin_top = 2
	kstyle.content_margin_bottom = 2
	key_badge.add_theme_stylebox_override("panel", kstyle)
	var key_lbl := _make_label(key_text, 13, Color("#041524"), true)
	key_badge.add_child(key_lbl)
	hbox.add_child(key_badge)

	var act_lbl := _make_label(": " + action_text, 14, Color("#E2F8FF"), true)
	hbox.add_child(act_lbl)
	return card


func _on_mute_pressed() -> void:
	if _suppress_audio_signals:
		return
	var muted := _mute_button.button_pressed
	_mute_button.text = "Ses: Kapalı" if muted else "Ses: Açık"
	mute_toggled.emit(muted)


func _on_volume_slider_changed(val: float) -> void:
	if _suppress_audio_signals:
		return
	volume_changed.emit(val)
