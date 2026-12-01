class_name HudUI
extends CanvasLayer

signal level_selected(level_index: int)
signal restart_requested
signal next_level_requested
signal menu_requested
signal resume_requested
signal pause_requested
signal quit_requested
signal mute_toggled
signal volume_changed(percent: float)

var _fuel_bar: ProgressBar
var _fuel_value_label: Label
var _carried_swatch: ColorRect
var _carried_label: Label
var _boost_panel: PanelContainer
var _boost_label: Label

var _timer_badge: PanelContainer
var _timer_label: Label
var _delivery_label: Label
var _level_label: Label
var _combo_panel: PanelContainer
var _combo_label: Label
var _tutorial_panel: PanelContainer
var _tutorial_label: Label
var _recharge_panel: PanelContainer
var _recharge_bar: ProgressBar
var _warning_panel: PanelContainer
var _warning_label: Label
var _warning_timer: float = 0.0

var _score_label: Label
var _mute_btn: Button
var _volume_slider: HSlider
var _pause_btn: Button
var _restart_btn: Button

var _float_layer: Control
var _floating_items: Array[Dictionary] = []
var _pulse_time: float = 0.0
var _urgent_timer: bool = false

var _start_overlay: Control
var _level_cards: Array[Dictionary] = []

var _pause_overlay: Control

var _result_overlay: Control
var _result_title_label: Label
var _result_stars_label: Label
var _result_detail_label: Label
var _result_record_label: Label
var _result_next_btn: Button


func _ready() -> void:
	_build_ui()


func _process(delta: float) -> void:
	if _warning_timer > 0.0:
		_warning_timer -= delta
		if _warning_timer <= 0.0:
			_warning_panel.visible = false

	if _urgent_timer and _timer_badge != null:
		_pulse_time += delta
		var s := 1.0 + 0.06 * sin(_pulse_time * 9.0)
		_timer_badge.scale = Vector2(s, s)
	elif _timer_badge != null:
		_timer_badge.scale = Vector2.ONE

	for i: int in range(_floating_items.size() - 1, -1, -1):
		var item: Dictionary = _floating_items[i]
		if bool(item["frozen"]):
			continue
		item["life"] = float(item["life"]) - delta
		var lbl: Label = item["node"]
		if float(item["life"]) <= 0.0 or not is_instance_valid(lbl):
			if is_instance_valid(lbl):
				lbl.queue_free()
			_floating_items.remove_at(i)
		else:
			lbl.position.y -= delta * 54.0
			var t := float(item["life"]) / float(item["max_life"])
			lbl.modulate.a = clampf(t * 1.4, 0.0, 1.0)


func _make_pill_style(bg: Color, radius: int = 16, border_col: Color = Color(0, 0, 0, 0), border_w: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.border_color = border_col
	sb.border_width_left = border_w
	sb.border_width_right = border_w
	sb.border_width_top = border_w
	sb.border_width_bottom = border_w
	sb.shadow_color = Color(0.08, 0.18, 0.28, 0.18)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _build_ui() -> void:
	var root := Control.new()
	root.name = "HudRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_float_layer = Control.new()
	_float_layer.name = "FloatingScoreLayer"
	_float_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_float_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_float_layer)

	var cream_bg := Color("#FAF6EE")
	var cream_border := Color("#DFD5C5")
	var navy_bg := Color("#2C4563")
	var navy_text := Color("#1B324C")
	var soft_blue_bg := Color("#EBF4F9")

	# --- TOP LEFT: Fuel, Carried, Boost ---
	var top_left := VBoxContainer.new()
	top_left.position = Vector2(22, 16)
	top_left.add_theme_constant_override("separation", 8)
	root.add_child(top_left)

	var fuel_card := PanelContainer.new()
	fuel_card.custom_minimum_size = Vector2(236, 66)
	fuel_card.add_theme_stylebox_override("panel", _make_pill_style(cream_bg, 18, cream_border, 2))
	top_left.add_child(fuel_card)

	var fuel_vbox := VBoxContainer.new()
	fuel_vbox.add_theme_constant_override("separation", 5)
	fuel_card.add_child(fuel_vbox)

	var fuel_title := Label.new()
	fuel_title.text = "Yakıt"
	fuel_title.add_theme_color_override("font_color", navy_text)
	fuel_title.add_theme_font_size_override("font_size", 17)
	fuel_vbox.add_child(fuel_title)

	var bar_stack := Control.new()
	bar_stack.custom_minimum_size = Vector2(204, 24)
	fuel_vbox.add_child(bar_stack)

	_fuel_bar = ProgressBar.new()
	_fuel_bar.min_value = 0
	_fuel_bar.max_value = 100
	_fuel_bar.value = 100
	_fuel_bar.show_percentage = false
	_fuel_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bar_bg := _make_pill_style(Color("#D4BA8A"), 12, Color("#A98752"), 2)
	bar_bg.shadow_size = 0
	bar_bg.content_margin_left = 0
	bar_bg.content_margin_right = 0
	bar_bg.content_margin_top = 0
	bar_bg.content_margin_bottom = 0
	var bar_fill := _make_pill_style(Color("#32C5C0"), 10)
	bar_fill.shadow_size = 0
	bar_fill.content_margin_left = 0
	bar_fill.content_margin_right = 0
	bar_fill.content_margin_top = 0
	bar_fill.content_margin_bottom = 0
	_fuel_bar.add_theme_stylebox_override("background", bar_bg)
	_fuel_bar.add_theme_stylebox_override("fill", bar_fill)
	bar_stack.add_child(_fuel_bar)

	_fuel_value_label = Label.new()
	_fuel_value_label.text = "100/100"
	_fuel_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fuel_value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fuel_value_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fuel_value_label.add_theme_color_override("font_color", Color("#FFFFFF"))
	_fuel_value_label.add_theme_color_override("font_outline_color", Color("#1C3B4A"))
	_fuel_value_label.add_theme_constant_override("outline_size", 3)
	_fuel_value_label.add_theme_font_size_override("font_size", 15)
	bar_stack.add_child(_fuel_value_label)

	var carried_card := PanelContainer.new()
	carried_card.custom_minimum_size = Vector2(226, 58)
	carried_card.add_theme_stylebox_override("panel", _make_pill_style(soft_blue_bg, 16, Color("#C6DCE8"), 2))
	top_left.add_child(carried_card)

	var carried_vbox := VBoxContainer.new()
	carried_vbox.add_theme_constant_override("separation", 3)
	carried_card.add_child(carried_vbox)

	var carried_hdr := Label.new()
	carried_hdr.text = "Taşınan:"
	carried_hdr.add_theme_color_override("font_color", navy_text)
	carried_hdr.add_theme_font_size_override("font_size", 15)
	carried_vbox.add_child(carried_hdr)

	var carried_row := HBoxContainer.new()
	carried_row.add_theme_constant_override("separation", 8)
	carried_vbox.add_child(carried_row)

	_carried_swatch = ColorRect.new()
	_carried_swatch.custom_minimum_size = Vector2(18, 18)
	_carried_swatch.color = Color("#B0C4D4")
	carried_row.add_child(_carried_swatch)

	_carried_label = Label.new()
	_carried_label.text = "Yok"
	_carried_label.add_theme_color_override("font_color", navy_text)
	_carried_label.add_theme_font_size_override("font_size", 15)
	carried_row.add_child(_carried_label)

	_boost_panel = PanelContainer.new()
	_boost_panel.visible = false
	_boost_panel.add_theme_stylebox_override("panel", _make_pill_style(Color("#FFF5CC"), 14, Color("#F2B830"), 2))
	top_left.add_child(_boost_panel)

	_boost_label = Label.new()
	_boost_label.text = "Kuyruk Rüzgârı: 6.0 sn"
	_boost_label.add_theme_color_override("font_color", Color("#7A4C00"))
	_boost_label.add_theme_font_size_override("font_size", 14)
	_boost_panel.add_child(_boost_label)

	# --- TOP CENTER: Timer, Delivery, Level & Combo ---
	var top_center_vbox := VBoxContainer.new()
	top_center_vbox.anchor_left = 0.5
	top_center_vbox.anchor_right = 0.5
	top_center_vbox.offset_left = -220
	top_center_vbox.offset_right = 220
	top_center_vbox.offset_top = 14
	top_center_vbox.offset_bottom = 176
	top_center_vbox.add_theme_constant_override("separation", 6)
	top_center_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_center_vbox)

	var center_pill := PanelContainer.new()
	center_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	center_pill.add_theme_stylebox_override("panel", _make_pill_style(cream_bg, 22, cream_border, 2))
	top_center_vbox.add_child(center_pill)

	var center_hbox := HBoxContainer.new()
	center_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	center_hbox.add_theme_constant_override("separation", 10)
	center_pill.add_child(center_hbox)

	_timer_badge = PanelContainer.new()
	_timer_badge.pivot_offset = Vector2(72, 16)
	var timer_sb := _make_pill_style(navy_bg, 16)
	timer_sb.shadow_size = 0
	timer_sb.content_margin_top = 4
	timer_sb.content_margin_bottom = 4
	_timer_badge.add_theme_stylebox_override("panel", timer_sb)
	center_hbox.add_child(_timer_badge)

	_timer_label = Label.new()
	_timer_label.text = "Süre: 105 sn"
	_timer_label.add_theme_color_override("font_color", Color("#FFF8E7"))
	_timer_label.add_theme_font_size_override("font_size", 19)
	_timer_badge.add_child(_timer_label)

	var delivery_badge := PanelContainer.new()
	var del_sb := _make_pill_style(soft_blue_bg, 16)
	del_sb.shadow_size = 0
	del_sb.content_margin_top = 4
	del_sb.content_margin_bottom = 4
	delivery_badge.add_theme_stylebox_override("panel", del_sb)
	center_hbox.add_child(delivery_badge)

	_delivery_label = Label.new()
	_delivery_label.text = "Teslimat: 0/4"
	_delivery_label.add_theme_color_override("font_color", navy_text)
	_delivery_label.add_theme_font_size_override("font_size", 19)
	delivery_badge.add_child(_delivery_label)

	var sub_row := HBoxContainer.new()
	sub_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sub_row.add_theme_constant_override("separation", 8)
	top_center_vbox.add_child(sub_row)

	var lvl_pill := PanelContainer.new()
	var lsb := _make_pill_style(Color(0.98, 0.96, 0.93, 0.92), 14, cream_border, 1)
	lsb.content_margin_top = 3
	lsb.content_margin_bottom = 3
	lvl_pill.add_theme_stylebox_override("panel", lsb)
	sub_row.add_child(lvl_pill)

	_level_label = Label.new()
	_level_label.text = "Bölüm 1: Güneşli Liman"
	_level_label.add_theme_color_override("font_color", navy_text)
	_level_label.add_theme_font_size_override("font_size", 13)
	lvl_pill.add_child(_level_label)

	_combo_panel = PanelContainer.new()
	_combo_panel.visible = false
	var csb := _make_pill_style(Color("#FF9F1C"), 14, Color("#FFF4CC"), 2)
	csb.content_margin_top = 3
	csb.content_margin_bottom = 3
	_combo_panel.add_theme_stylebox_override("panel", csb)
	sub_row.add_child(_combo_panel)

	_combo_label = Label.new()
	_combo_label.text = "KOMBO x2"
	_combo_label.add_theme_color_override("font_color", Color("#FFFFFF"))
	_combo_label.add_theme_font_size_override("font_size", 14)
	_combo_panel.add_child(_combo_label)

	_recharge_panel = PanelContainer.new()
	_recharge_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_recharge_panel.visible = false
	_recharge_panel.add_theme_stylebox_override("panel", _make_pill_style(Color("#E3FAF8"), 14, Color("#3CE0D0"), 2))
	top_center_vbox.add_child(_recharge_panel)

	var rech_hbox := HBoxContainer.new()
	rech_hbox.add_theme_constant_override("separation", 8)
	_recharge_panel.add_child(rech_hbox)

	var rech_lbl := Label.new()
	rech_lbl.text = "Dolum:"
	rech_lbl.add_theme_color_override("font_color", navy_text)
	rech_lbl.add_theme_font_size_override("font_size", 13)
	rech_hbox.add_child(rech_lbl)

	_recharge_bar = ProgressBar.new()
	_recharge_bar.min_value = 0.0
	_recharge_bar.max_value = 100.0
	_recharge_bar.show_percentage = false
	_recharge_bar.custom_minimum_size = Vector2(140, 14)
	_recharge_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var rbg := _make_pill_style(Color("#C9E7EC"), 7)
	rbg.shadow_size = 0
	rbg.content_margin_left = 0
	rbg.content_margin_right = 0
	rbg.content_margin_top = 0
	rbg.content_margin_bottom = 0
	var rfill := _make_pill_style(Color("#26C6DA"), 7)
	rfill.shadow_size = 0
	rfill.content_margin_left = 0
	rfill.content_margin_right = 0
	rfill.content_margin_top = 0
	rfill.content_margin_bottom = 0
	_recharge_bar.add_theme_stylebox_override("background", rbg)
	_recharge_bar.add_theme_stylebox_override("fill", rfill)
	rech_hbox.add_child(_recharge_bar)

	_warning_panel = PanelContainer.new()
	_warning_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_warning_panel.visible = false
	_warning_panel.add_theme_stylebox_override("panel", _make_pill_style(Color("#D84B49"), 16, Color("#FFF0EE"), 2))
	top_center_vbox.add_child(_warning_panel)

	_warning_label = Label.new()
	_warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warning_label.add_theme_color_override("font_color", Color("#FFFFFF"))
	_warning_label.add_theme_font_size_override("font_size", 15)
	_warning_panel.add_child(_warning_label)

	_tutorial_panel = PanelContainer.new()
	_tutorial_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_tutorial_panel.visible = false
	var tsb := _make_pill_style(Color(0.17, 0.27, 0.39, 0.88), 14, Color("#7ED6DF"), 1)
	tsb.content_margin_top = 4
	tsb.content_margin_bottom = 4
	_tutorial_panel.add_theme_stylebox_override("panel", tsb)
	top_center_vbox.add_child(_tutorial_panel)

	_tutorial_label = Label.new()
	_tutorial_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tutorial_label.add_theme_color_override("font_color", Color("#F4FBFF"))
	_tutorial_label.add_theme_font_size_override("font_size", 13)
	_tutorial_panel.add_child(_tutorial_label)

	# --- TOP RIGHT: Score, Audio, Pause & Restart ---
	var top_right := VBoxContainer.new()
	top_right.anchor_left = 1.0
	top_right.anchor_right = 1.0
	top_right.offset_left = -290
	top_right.offset_right = -20
	top_right.offset_top = 16
	top_right.offset_bottom = 220
	top_right.add_theme_constant_override("separation", 8)
	root.add_child(top_right)

	var score_pill := PanelContainer.new()
	score_pill.add_theme_stylebox_override("panel", _make_pill_style(navy_bg, 20, Color("#F0D890"), 2))
	top_right.add_child(score_pill)

	_score_label = Label.new()
	_score_label.text = "Puan: 0"
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_label.add_theme_color_override("font_color", GameConstants.COL_GOLD)
	_score_label.add_theme_font_size_override("font_size", 20)
	score_pill.add_child(_score_label)

	var audio_row := HBoxContainer.new()
	audio_row.add_theme_constant_override("separation", 8)
	top_right.add_child(audio_row)

	_mute_btn = Button.new()
	_mute_btn.text = "Ses Aç/Kapat"
	_mute_btn.custom_minimum_size = Vector2(124, 46)
	_mute_btn.add_theme_color_override("font_color", navy_text)
	_mute_btn.add_theme_font_size_override("font_size", 14)
	_mute_btn.add_theme_stylebox_override("normal", _make_pill_style(cream_bg, 14, cream_border, 2))
	_mute_btn.add_theme_stylebox_override("hover", _make_pill_style(Color("#FFFDF9"), 14, cream_border, 2))
	_mute_btn.add_theme_stylebox_override("pressed", _make_pill_style(Color("#EAE0D0"), 14, cream_border, 2))
	_mute_btn.pressed.connect(func() -> void: mute_toggled.emit())
	audio_row.add_child(_mute_btn)

	var vol_card := PanelContainer.new()
	vol_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vsb := _make_pill_style(cream_bg, 14, cream_border, 2)
	vsb.content_margin_top = 4
	vsb.content_margin_bottom = 4
	vol_card.add_theme_stylebox_override("panel", vsb)
	audio_row.add_child(vol_card)

	var vol_vbox := VBoxContainer.new()
	vol_vbox.add_theme_constant_override("separation", 2)
	vol_card.add_child(vol_vbox)

	var vol_lbl := Label.new()
	vol_lbl.text = "Ses Düzeyi"
	vol_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vol_lbl.add_theme_color_override("font_color", navy_text)
	vol_lbl.add_theme_font_size_override("font_size", 13)
	vol_vbox.add_child(vol_lbl)

	_volume_slider = HSlider.new()
	_volume_slider.min_value = 0.0
	_volume_slider.max_value = 100.0
	_volume_slider.step = 1.0
	_volume_slider.value = 80.0
	_volume_slider.value_changed.connect(func(val: float) -> void: volume_changed.emit(val))
	vol_vbox.add_child(_volume_slider)

	var ctrl_row := HBoxContainer.new()
	ctrl_row.add_theme_constant_override("separation", 8)
	ctrl_row.alignment = BoxContainer.ALIGNMENT_END
	top_right.add_child(ctrl_row)

	_pause_btn = Button.new()
	_pause_btn.text = "Duraklat"
	_pause_btn.custom_minimum_size = Vector2(106, 36)
	_pause_btn.add_theme_color_override("font_color", navy_text)
	_pause_btn.add_theme_font_size_override("font_size", 14)
	_pause_btn.add_theme_stylebox_override("normal", _make_pill_style(cream_bg, 15, cream_border, 2))
	_pause_btn.add_theme_stylebox_override("hover", _make_pill_style(Color("#FFFDF9"), 15, cream_border, 2))
	_pause_btn.add_theme_stylebox_override("pressed", _make_pill_style(Color("#EAE0D0"), 15, cream_border, 2))
	_pause_btn.pressed.connect(func() -> void: pause_requested.emit())
	ctrl_row.add_child(_pause_btn)

	_restart_btn = Button.new()
	_restart_btn.text = "Yeniden Başlat"
	_restart_btn.custom_minimum_size = Vector2(142, 36)
	_restart_btn.add_theme_color_override("font_color", navy_text)
	_restart_btn.add_theme_font_size_override("font_size", 14)
	_restart_btn.add_theme_stylebox_override("normal", _make_pill_style(cream_bg, 15, cream_border, 2))
	_restart_btn.add_theme_stylebox_override("hover", _make_pill_style(Color("#FFFDF9"), 15, cream_border, 2))
	_restart_btn.add_theme_stylebox_override("pressed", _make_pill_style(Color("#EAE0D0"), 15, cream_border, 2))
	_restart_btn.pressed.connect(func() -> void: restart_requested.emit())
	ctrl_row.add_child(_restart_btn)

	# --- BOTTOM CENTER: Key Hints ---
	var hints_hbox := HBoxContainer.new()
	hints_hbox.anchor_left = 0.5
	hints_hbox.anchor_right = 0.5
	hints_hbox.anchor_top = 1.0
	hints_hbox.anchor_bottom = 1.0
	hints_hbox.offset_left = -360
	hints_hbox.offset_right = 360
	hints_hbox.offset_top = -56
	hints_hbox.offset_bottom = -14
	hints_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hints_hbox.add_theme_constant_override("separation", 10)
	root.add_child(hints_hbox)

	for hint_pair: Array in [
		["WASD / Oklar", "Hareket"],
		["Space", "Paket Al"],
		["E", "Teslim Et"],
		["Esc / P", "Duraklat"],
	]:
		var hp := PanelContainer.new()
		var hsb := _make_pill_style(cream_bg, 18, cream_border, 2)
		hsb.content_margin_left = 10
		hsb.content_margin_right = 12
		hsb.content_margin_top = 5
		hsb.content_margin_bottom = 5
		hp.add_theme_stylebox_override("panel", hsb)
		hints_hbox.add_child(hp)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		hp.add_child(row)

		var key_pill := PanelContainer.new()
		var ksb := _make_pill_style(Color("#F6C445"), 12)
		ksb.shadow_size = 0
		ksb.content_margin_left = 8
		ksb.content_margin_right = 8
		ksb.content_margin_top = 2
		ksb.content_margin_bottom = 2
		key_pill.add_theme_stylebox_override("panel", ksb)
		row.add_child(key_pill)

		var kl := Label.new()
		kl.text = hint_pair[0]
		kl.add_theme_color_override("font_color", navy_text)
		kl.add_theme_font_size_override("font_size", 13)
		key_pill.add_child(kl)

		var al := Label.new()
		al.text = hint_pair[1]
		al.add_theme_color_override("font_color", navy_text)
		al.add_theme_font_size_override("font_size", 14)
		row.add_child(al)

	_build_start_overlay(root, cream_bg, cream_border, navy_text, soft_blue_bg)
	_build_pause_overlay(root, cream_bg, cream_border, navy_text)
	_build_result_overlay(root, cream_bg, cream_border, navy_text)


func _build_start_overlay(root: Control, cream_bg: Color, cream_border: Color, navy_text: Color, soft_blue_bg: Color) -> void:
	_start_overlay = ColorRect.new()
	_start_overlay.name = "StartOverlay"
	_start_overlay.color = Color(0.08, 0.20, 0.32, 0.45)
	_start_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_start_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_start_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(760, 445)
	card.add_theme_stylebox_override("panel", _make_pill_style(cream_bg, 24, cream_border, 3))
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	var title_lbl := Label.new()
	title_lbl.text = "Gök Limanı Teslimat"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_color_override("font_color", navy_text)
	title_lbl.add_theme_font_size_override("font_size", 30)
	vbox.add_child(title_lbl)

	var desc_lbl := Label.new()
	desc_lbl.text = "Merkezden renkli kargo paketlerini al (Space), eşleşen rıhtımlara yetiştir (E) ve kombo/yıldız topla!"
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.add_theme_color_override("font_color", Color("#3E5872"))
	desc_lbl.add_theme_font_size_override("font_size", 15)
	vbox.add_child(desc_lbl)

	var cards_row := HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.add_theme_constant_override("separation", 14)
	vbox.add_child(cards_row)

	_level_cards.clear()
	for cfg: Dictionary in GameConstants.LEVELS:
		var lvl_idx: int = cfg["index"]
		var lc := PanelContainer.new()
		lc.custom_minimum_size = Vector2(220, 218)
		lc.add_theme_stylebox_override("panel", _make_pill_style(soft_blue_bg, 18, Color("#C6DCE8"), 2))
		cards_row.add_child(lc)

		var lv := VBoxContainer.new()
		lv.alignment = BoxContainer.ALIGNMENT_CENTER
		lv.add_theme_constant_override("separation", 7)
		lc.add_child(lv)

		var num_lbl := Label.new()
		num_lbl.text = "Bölüm %d" % lvl_idx
		num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num_lbl.add_theme_color_override("font_color", Color("#268EA3"))
		num_lbl.add_theme_font_size_override("font_size", 14)
		lv.add_child(num_lbl)

		var name_lbl := Label.new()
		name_lbl.text = cfg["short_tr"]
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_color_override("font_color", navy_text)
		name_lbl.add_theme_font_size_override("font_size", 18)
		lv.add_child(name_lbl)

		var mech_lbl := Label.new()
		mech_lbl.text = cfg["mechanic_tr"]
		mech_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mech_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mech_lbl.add_theme_color_override("font_color", Color("#4A637B"))
		mech_lbl.add_theme_font_size_override("font_size", 13)
		lv.add_child(mech_lbl)

		var stars_lbl := Label.new()
		stars_lbl.text = "☆ ☆ ☆"
		stars_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stars_lbl.add_theme_color_override("font_color", Color("#E6A817"))
		stars_lbl.add_theme_font_size_override("font_size", 22)
		lv.add_child(stars_lbl)

		var best_lbl := Label.new()
		best_lbl.text = "Rekor: 0"
		best_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		best_lbl.add_theme_color_override("font_color", Color("#4A637B"))
		best_lbl.add_theme_font_size_override("font_size", 13)
		lv.add_child(best_lbl)

		var play_btn := Button.new()
		play_btn.text = "Başla"
		play_btn.custom_minimum_size = Vector2(140, 38)
		play_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		play_btn.add_theme_color_override("font_color", Color("#FFFFFF"))
		play_btn.add_theme_font_size_override("font_size", 16)
		play_btn.add_theme_stylebox_override("normal", _make_pill_style(Color("#26C6DA"), 14, Color("#189AA9"), 2))
		play_btn.add_theme_stylebox_override("hover", _make_pill_style(Color("#38D6E8"), 14, Color("#189AA9"), 2))
		play_btn.add_theme_stylebox_override("pressed", _make_pill_style(Color("#1BA8B9"), 14, Color("#189AA9"), 2))
		play_btn.add_theme_stylebox_override("disabled", _make_pill_style(Color("#9AAAB8"), 14, Color("#7F8E9C"), 2))
		play_btn.pressed.connect(func() -> void: level_selected.emit(lvl_idx))
		lv.add_child(play_btn)

		_level_cards.append({
			"level": lvl_idx,
			"stars_label": stars_lbl,
			"best_label": best_lbl,
			"button": play_btn,
		})

	var exit_btn := Button.new()
	exit_btn.text = "Çıkış (Portal)" if OS.has_feature("web") else "Çıkış"
	exit_btn.custom_minimum_size = Vector2(210, 40)
	exit_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	exit_btn.add_theme_color_override("font_color", Color("#FFFFFF"))
	exit_btn.add_theme_font_size_override("font_size", 15)
	exit_btn.add_theme_stylebox_override("normal", _make_pill_style(Color("#D9534F"), 14, Color("#A93834"), 2))
	exit_btn.add_theme_stylebox_override("hover", _make_pill_style(Color("#E86A66"), 14, Color("#A93834"), 2))
	exit_btn.add_theme_stylebox_override("pressed", _make_pill_style(Color("#B8403C"), 14, Color("#A93834"), 2))
	exit_btn.pressed.connect(func() -> void: quit_requested.emit())
	vbox.add_child(exit_btn)


func _build_pause_overlay(root: Control, cream_bg: Color, cream_border: Color, navy_text: Color) -> void:
	_pause_overlay = ColorRect.new()
	_pause_overlay.name = "PauseOverlay"
	_pause_overlay.color = Color(0.08, 0.20, 0.32, 0.48)
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.visible = false
	root.add_child(_pause_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(360, 315)
	card.add_theme_stylebox_override("panel", _make_pill_style(cream_bg, 24, cream_border, 3))
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	var hdr := Label.new()
	hdr.text = "Duraklatıldı"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_color_override("font_color", navy_text)
	hdr.add_theme_font_size_override("font_size", 28)
	vbox.add_child(hdr)

	var resume_btn := Button.new()
	resume_btn.text = "Devam Et"
	resume_btn.custom_minimum_size = Vector2(210, 44)
	resume_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	resume_btn.add_theme_color_override("font_color", Color("#FFFFFF"))
	resume_btn.add_theme_font_size_override("font_size", 18)
	resume_btn.add_theme_stylebox_override("normal", _make_pill_style(Color("#26C6DA"), 16, Color("#189AA9"), 2))
	resume_btn.pressed.connect(func() -> void: resume_requested.emit())
	vbox.add_child(resume_btn)

	var restart_btn := Button.new()
	restart_btn.text = "Yeniden Başlat"
	restart_btn.custom_minimum_size = Vector2(210, 42)
	restart_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	restart_btn.add_theme_color_override("font_color", navy_text)
	restart_btn.add_theme_font_size_override("font_size", 16)
	restart_btn.add_theme_stylebox_override("normal", _make_pill_style(Color("#F0E8DA"), 16, cream_border, 2))
	restart_btn.pressed.connect(func() -> void: restart_requested.emit())
	vbox.add_child(restart_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Ana Menü"
	menu_btn.custom_minimum_size = Vector2(210, 42)
	menu_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	menu_btn.add_theme_color_override("font_color", navy_text)
	menu_btn.add_theme_font_size_override("font_size", 16)
	menu_btn.add_theme_stylebox_override("normal", _make_pill_style(Color("#F0E8DA"), 16, cream_border, 2))
	menu_btn.pressed.connect(func() -> void: menu_requested.emit())
	vbox.add_child(menu_btn)

	var exit_btn := Button.new()
	exit_btn.text = "Çıkış (Portal)" if OS.has_feature("web") else "Çıkış"
	exit_btn.custom_minimum_size = Vector2(210, 42)
	exit_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	exit_btn.add_theme_color_override("font_color", Color("#FFFFFF"))
	exit_btn.add_theme_font_size_override("font_size", 16)
	exit_btn.add_theme_stylebox_override("normal", _make_pill_style(Color("#D9534F"), 16, Color("#A93834"), 2))
	exit_btn.add_theme_stylebox_override("hover", _make_pill_style(Color("#E86A66"), 16, Color("#A93834"), 2))
	exit_btn.add_theme_stylebox_override("pressed", _make_pill_style(Color("#B8403C"), 16, Color("#A93834"), 2))
	exit_btn.pressed.connect(func() -> void: quit_requested.emit())
	vbox.add_child(exit_btn)


func _build_result_overlay(root: Control, cream_bg: Color, cream_border: Color, navy_text: Color) -> void:
	_result_overlay = ColorRect.new()
	_result_overlay.name = "ResultOverlay"
	_result_overlay.color = Color(0.08, 0.20, 0.32, 0.48)
	_result_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_result_overlay.visible = false
	root.add_child(_result_overlay)

	var res_center := CenterContainer.new()
	res_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_result_overlay.add_child(res_center)

	var res_card := PanelContainer.new()
	res_card.custom_minimum_size = Vector2(520, 320)
	res_card.add_theme_stylebox_override("panel", _make_pill_style(cream_bg, 24, cream_border, 3))
	res_center.add_child(res_card)

	var res_vbox := VBoxContainer.new()
	res_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	res_vbox.add_theme_constant_override("separation", 10)
	res_card.add_child(res_vbox)

	var res_hdr := Label.new()
	res_hdr.text = "Sonuç"
	res_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	res_hdr.add_theme_color_override("font_color", Color("#5B748F"))
	res_hdr.add_theme_font_size_override("font_size", 15)
	res_vbox.add_child(res_hdr)

	_result_title_label = Label.new()
	_result_title_label.text = "Bölüm Tamamlandı!"
	_result_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_title_label.add_theme_color_override("font_color", navy_text)
	_result_title_label.add_theme_font_size_override("font_size", 28)
	res_vbox.add_child(_result_title_label)

	_result_stars_label = Label.new()
	_result_stars_label.text = "★ ★ ★"
	_result_stars_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_stars_label.add_theme_color_override("font_color", Color("#F2A918"))
	_result_stars_label.add_theme_font_size_override("font_size", 42)
	res_vbox.add_child(_result_stars_label)

	_result_detail_label = Label.new()
	_result_detail_label.text = "Teslimat: 4/4  |  Puan: 960"
	_result_detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_detail_label.add_theme_color_override("font_color", Color("#3E5872"))
	_result_detail_label.add_theme_font_size_override("font_size", 18)
	res_vbox.add_child(_result_detail_label)

	_result_record_label = Label.new()
	_result_record_label.text = "Yeni Rekor!"
	_result_record_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_record_label.add_theme_color_override("font_color", Color("#268EA3"))
	_result_record_label.add_theme_font_size_override("font_size", 15)
	res_vbox.add_child(_result_record_label)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 10)
	res_vbox.add_child(btn_row)

	_result_next_btn = Button.new()
	_result_next_btn.text = "Sonraki Bölüm"
	_result_next_btn.custom_minimum_size = Vector2(156, 44)
	_result_next_btn.add_theme_color_override("font_color", Color("#FFFFFF"))
	_result_next_btn.add_theme_font_size_override("font_size", 16)
	_result_next_btn.add_theme_stylebox_override("normal", _make_pill_style(Color("#26C6DA"), 16, Color("#189AA9"), 2))
	_result_next_btn.pressed.connect(func() -> void: next_level_requested.emit())
	btn_row.add_child(_result_next_btn)

	var replay_btn := Button.new()
	replay_btn.text = "Tekrar"
	replay_btn.custom_minimum_size = Vector2(120, 44)
	replay_btn.add_theme_color_override("font_color", navy_text)
	replay_btn.add_theme_font_size_override("font_size", 16)
	replay_btn.add_theme_stylebox_override("normal", _make_pill_style(Color("#F0E8DA"), 16, cream_border, 2))
	replay_btn.pressed.connect(func() -> void: restart_requested.emit())
	btn_row.add_child(replay_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Ana Menü"
	menu_btn.custom_minimum_size = Vector2(126, 44)
	menu_btn.add_theme_color_override("font_color", navy_text)
	menu_btn.add_theme_font_size_override("font_size", 16)
	menu_btn.add_theme_stylebox_override("normal", _make_pill_style(Color("#F0E8DA"), 16, cream_border, 2))
	menu_btn.pressed.connect(func() -> void: menu_requested.emit())
	btn_row.add_child(menu_btn)


func _format_stars(count: int) -> String:
	var s := ""
	for i: int in range(3):
		s += "★" if i < count else "☆"
		if i < 2:
			s += " "
	return s


func refresh_level_select(save_mgr: SaveManager) -> void:
	for card_info: Dictionary in _level_cards:
		var lvl: int = card_info["level"]
		var unlocked := save_mgr.is_level_unlocked(lvl)
		var stars := save_mgr.get_best_stars(lvl)
		var best := save_mgr.get_best_score(lvl)
		(card_info["stars_label"] as Label).text = _format_stars(stars)
		(card_info["best_label"] as Label).text = "Rekor: %d" % best
		var btn: Button = card_info["button"]
		btn.disabled = not unlocked
		btn.text = "Oyna" if unlocked else "Kilitli"


func update_stats(fuel: int, score: int, time_remaining: float, delivered_count: int, target_deliveries: int, carried_id: String, level_name: String, combo_count: int, boost_remaining: float) -> void:
	_fuel_bar.value = fuel
	_fuel_value_label.text = "%d/100" % fuel
	_score_label.text = "Puan: %d" % score
	_timer_label.text = "Süre: %d sn" % int(ceilf(maxf(0.0, time_remaining)))
	_delivery_label.text = "Teslimat: %d/%d" % [delivered_count, target_deliveries]
	_level_label.text = level_name

	# Urgent last-10-seconds styling
	var urgent := time_remaining > 0.0 and time_remaining <= 10.0
	if urgent != _urgent_timer:
		_urgent_timer = urgent
		var bg := Color("#C93838") if urgent else Color("#2C4563")
		var sb := _make_pill_style(bg, 16)
		sb.shadow_size = 0
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		_timer_badge.add_theme_stylebox_override("panel", sb)

	if carried_id.is_empty():
		_carried_swatch.color = Color("#B0C4D4")
		_carried_label.text = "Yok"
	else:
		var info: Dictionary = GameConstants.PARCEL_INFO[carried_id]
		_carried_swatch.color = info["color"]
		_carried_label.text = info["name_tr"]

	if combo_count >= 2:
		_combo_panel.visible = true
		_combo_label.text = "KOMBO x%d" % combo_count
	else:
		_combo_panel.visible = false

	if boost_remaining > 0.05:
		_boost_panel.visible = true
		_boost_label.text = "Kuyruk Rüzgârı: %.1f sn" % boost_remaining
	else:
		_boost_panel.visible = false


func update_tutorial_hint(text: String) -> void:
	_tutorial_panel.visible = not text.is_empty()
	_tutorial_label.text = text


func update_recharge_bar(progress: float, visible_now: bool) -> void:
	_recharge_panel.visible = visible_now
	_recharge_bar.value = clampf(progress * 100.0, 0.0, 100.0)


func show_warning(text: String) -> void:
	_warning_label.text = text
	_warning_panel.visible = true
	_warning_timer = 1.8


func clear_warning() -> void:
	_warning_timer = 0.0
	_warning_panel.visible = false


func spawn_floating_text(screen_pos: Vector2, text: String, color: Color = GameConstants.COL_GOLD, frozen: bool = false) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color("#182C42"))
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.position = Vector2(clampf(screen_pos.x - 65.0, 40.0, 1080.0), clampf(screen_pos.y - 45.0, 80.0, 620.0))
	_float_layer.add_child(lbl)
	_floating_items.append({"node": lbl, "life": 1.15, "max_life": 1.15, "frozen": frozen})


func clear_floating_texts() -> void:
	for item: Dictionary in _floating_items:
		var lbl: Label = item["node"]
		if is_instance_valid(lbl):
			lbl.queue_free()
	_floating_items.clear()


func set_screen_mode(show_start: bool, show_pause: bool, show_result: bool, won: bool = false, delivered_count: int = 0, target_deliveries: int = 4, score: int = 0, stars: int = 0, best_score: int = 0, is_new_record: bool = false, has_next_level: bool = false, time_bonus: int = 0) -> void:
	_start_overlay.visible = show_start
	_pause_overlay.visible = show_pause
	_result_overlay.visible = show_result
	if show_result:
		_result_title_label.text = "Bölüm Tamamlandı!" if won else "Süre Doldu!"
		_result_stars_label.text = _format_stars(stars)
		if won and time_bonus > 0:
			_result_detail_label.text = "Teslimat: %d/%d  |  Puan: %d (+%d süre)" % [delivered_count, target_deliveries, score, time_bonus]
		else:
			_result_detail_label.text = "Teslimat: %d/%d  |  Puan: %d" % [delivered_count, target_deliveries, score]
		_result_record_label.text = "Yeni Rekor! (%d)" % best_score if is_new_record else "En Yüksek Skor: %d" % best_score
		_result_next_btn.visible = won and has_next_level


func update_audio_controls(muted: bool, volume_percent: float) -> void:
	_mute_btn.text = "Ses Kapalı" if muted else "Ses Aç/Kapat"
	if not is_equal_approx(_volume_slider.value, volume_percent):
		_volume_slider.set_value_no_signal(volume_percent)
