class_name CafeHUD
extends CanvasLayer

signal start_level_pressed(level_idx: int)
signal restart_pressed
signal resume_pressed
signal menu_pressed
signal next_level_pressed
signal quit_pressed
signal upgrade_selected(upgrade_id: String)
signal mute_toggled(muted: bool)
signal volume_changed(value: float)

const C_CREAM := Color("#FFFDF9")
const C_CREAM_SOFT := Color("#FAF2E6")
const C_BORDER := Color("#3D2419")
const C_MINT := Color("#6FD6B3")
const C_MINT_GLOW := Color("#45C79B")
const C_CORAL := Color("#FF7E6B")
const C_GOLD := Color("#F2B84B")
const C_GOLD_DIM := Color("#E2D4C0")
const C_ESPRESSO := Color("#4B2E22")
const C_OAK := Color("#D9B68C")
const C_BERRY := Color("#E84E58")
const C_SHADOW := Color(0.24, 0.14, 0.10, 0.16)


class DrawnIcon extends Control:
	var kind: String = "cup"
	var muted_flag: bool = false
	var filled_flag: bool = true

	func _init(p_kind: String = "cup", p_size: Vector2 = Vector2(28, 28), p_filled: bool = true) -> void:
		kind = p_kind
		filled_flag = p_filled
		custom_minimum_size = p_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_kind(p_kind: String) -> void:
		kind = p_kind
		queue_redraw()

	func set_filled(p_filled: bool) -> void:
		filled_flag = p_filled
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.42
		match kind:
			"clock":
				draw_circle(c, r, C_CREAM)
				draw_arc(c, r, 0.0, TAU, 24, C_BORDER, 2.2, true)
				draw_line(c, c + Vector2(0, -r * 0.55), C_BORDER, 2.2, true)
				draw_line(c, c + Vector2(r * 0.45, r * 0.15), C_BORDER, 2.2, true)
			"coin":
				draw_circle(c, r, C_GOLD)
				draw_arc(c, r, 0.0, TAU, 24, C_BORDER, 2.2, true)
				draw_arc(c, r * 0.55, 0.0, TAU, 18, Color("#FFF4CC"), 2.0, true)
			"cup":
				var body := Rect2(c.x - r * 0.65, c.y - r * 0.55, r * 1.3, r * 1.25)
				draw_rect(body, C_OAK)
				draw_rect(body, C_BORDER, false, 2.0)
				draw_rect(Rect2(c.x - r * 0.78, c.y - r * 0.72, r * 1.56, r * 0.32), C_CREAM)
				draw_rect(Rect2(c.x - r * 0.78, c.y - r * 0.72, r * 1.56, r * 0.32), C_BORDER, false, 2.0)
			"star":
				var pts := PackedVector2Array()
				for i in range(10):
					var ang := -PI * 0.5 + float(i) * PI / 5.0
					var rad := r * (1.0 if i % 2 == 0 else 0.44)
					pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
				var fill_c := C_GOLD if filled_flag else C_GOLD_DIM
				draw_colored_polygon(pts, fill_c)
				draw_polyline(pts + PackedVector2Array([pts[0]]), C_BORDER, 2.0, true)
			"Kahve Çekirdeği":
				draw_set_transform(c, -0.35, Vector2(1.0, 0.75))
				draw_circle(Vector2.ZERO, r * 0.92, C_ESPRESSO)
				draw_arc(Vector2.ZERO, r * 0.92, 0.0, TAU, 20, C_BORDER, 2.0, true)
				draw_line(Vector2(-r * 0.55, 0), Vector2(r * 0.55, 0), Color("#2A1710"), 2.0, true)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"Süt":
				var pts := PackedVector2Array([
					c + Vector2(-r * 0.45, -r * 0.7),
					c + Vector2(r * 0.45, -r * 0.7),
					c + Vector2(r * 0.65, r * 0.75),
					c + Vector2(-r * 0.65, r * 0.75),
				])
				draw_colored_polygon(pts, C_CREAM)
				draw_polyline(pts + PackedVector2Array([pts[0]]), C_BORDER, 2.0, true)
				draw_arc(c + Vector2(r * 0.62, 0.0), r * 0.28, -PI * 0.5, PI * 0.5, 10, C_BORDER, 2.0, true)
			"Kurabiye":
				draw_circle(c, r * 0.85, Color("#E0AC69"))
				draw_circle(c, r * 0.68, C_CORAL)
				draw_arc(c, r * 0.85, 0.0, TAU, 22, C_BORDER, 2.0, true)
				draw_circle(c + Vector2(-r * 0.28, -r * 0.18), 2.2, C_BORDER)
				draw_circle(c + Vector2(r * 0.26, -r * 0.1), 2.2, C_BORDER)
				draw_circle(c + Vector2(-r * 0.05, r * 0.26), 2.2, C_BORDER)
			"Pasta":
				draw_rect(Rect2(c.x - r * 0.72, c.y - r * 0.25, r * 1.44, r * 0.95), Color("#E0AC69"))
				draw_rect(Rect2(c.x - r * 0.72, c.y + r * 0.1, r * 1.44, r * 0.24), C_CREAM)
				draw_rect(Rect2(c.x - r * 0.74, c.y - r * 0.36, r * 1.48, r * 0.26), C_CORAL)
				draw_rect(Rect2(c.x - r * 0.72, c.y - r * 0.25, r * 1.44, r * 0.95), C_BORDER, false, 2.0)
				draw_circle(c + Vector2(0, -r * 0.55), r * 0.24, C_BERRY)
				draw_arc(c + Vector2(0, -r * 0.55), r * 0.24, 0.0, TAU, 14, C_BORDER, 1.8, true)
			"Espresso":
				draw_rect(Rect2(c.x - r * 0.62, c.y - r * 0.35, r * 1.24, r * 0.95), C_CREAM)
				draw_rect(Rect2(c.x - r * 0.62, c.y - r * 0.35, r * 1.24, r * 0.95), C_BORDER, false, 2.0)
				draw_rect(Rect2(c.x - r * 0.5, c.y - r * 0.32, r * 1.0, r * 0.28), C_ESPRESSO)
				draw_line(c + Vector2(-r * 0.8, r * 0.65), c + Vector2(r * 0.8, r * 0.65), C_BORDER, 2.5, true)
			"Latte":
				draw_rect(Rect2(c.x - r * 0.65, c.y - r * 0.45, r * 1.3, r * 1.1), C_CREAM)
				draw_rect(Rect2(c.x - r * 0.65, c.y - r * 0.45, r * 1.3, r * 1.1), C_BORDER, false, 2.0)
				draw_circle(c + Vector2(0, -r * 0.42), r * 0.52, C_OAK)
				draw_circle(c + Vector2(0, -r * 0.42), r * 0.24, C_CREAM)
			"Kapuçino":
				draw_rect(Rect2(c.x - r * 0.65, c.y - r * 0.3, r * 1.3, r * 0.95), C_CORAL)
				draw_rect(Rect2(c.x - r * 0.65, c.y - r * 0.3, r * 1.3, r * 0.95), C_BORDER, false, 2.0)
				draw_circle(c + Vector2(0, -r * 0.42), r * 0.56, C_CREAM)
				draw_arc(c + Vector2(0, -r * 0.42), r * 0.56, 0.0, TAU, 18, C_BORDER, 2.0, true)
				draw_circle(c + Vector2(0, -r * 0.48), r * 0.16, C_ESPRESSO)
			"Boş":
				draw_arc(c, r * 0.65, 0.0, TAU, 20, Color(0.24, 0.14, 0.1, 0.35), 2.2, true)
			"speaker":
				var cone := PackedVector2Array([
					c + Vector2(-r * 0.75, -r * 0.25),
					c + Vector2(-r * 0.35, -r * 0.25),
					c + Vector2(r * 0.2, -r * 0.68),
					c + Vector2(r * 0.2, r * 0.68),
					c + Vector2(-r * 0.35, r * 0.25),
					c + Vector2(-r * 0.75, r * 0.25),
				])
				draw_colored_polygon(cone, C_BORDER)
				if muted_flag:
					draw_line(c + Vector2(r * 0.4, -r * 0.35), c + Vector2(r * 0.9, r * 0.35), C_CORAL, 2.6, true)
					draw_line(c + Vector2(r * 0.9, -r * 0.35), c + Vector2(r * 0.4, r * 0.35), C_CORAL, 2.6, true)
				else:
					draw_arc(c + Vector2(r * 0.25, 0), r * 0.42, -0.7, 0.7, 10, C_BORDER, 2.2, true)
					draw_arc(c + Vector2(r * 0.25, 0), r * 0.68, -0.7, 0.7, 10, C_BORDER, 2.2, true)
			"reset_arrow":
				draw_arc(c, r * 0.65, -PI * 0.25, PI * 1.45, 22, C_BORDER, 2.8, true)
				var tip := c + Vector2(cos(-PI * 0.25), sin(-PI * 0.25)) * r * 0.65
				var tri := PackedVector2Array([
					tip + Vector2(4, -5),
					tip + Vector2(-7, -3),
					tip + Vector2(1, 6),
				])
				draw_colored_polygon(tri, C_BORDER)


var hud_root: Control
var time_pill: PanelContainer
var time_label: Label
var score_pill: PanelContainer
var score_label: Label
var order_label: Label
var status_pill: PanelContainer
var status_label: Label

var combo_pill: PanelContainer
var combo_label: Label

var order_cards: Array[PanelContainer] = []
var order_titles: Array[Label] = []
var order_icons_box: Array[HBoxContainer] = []
var order_dots: Array[Panel] = []
var order_patience_bars: Array[ProgressBar] = []

var held_badge_icon: DrawnIcon
var held_label: Label
var tutorial_pill: PanelContainer

var mute_button: Button
var mute_icon: DrawnIcon
var mute_dot: Panel
var volume_slider: HSlider
var restart_top_button: Button

var toast_panel: PanelContainer
var toast_label: Label
var _toast_timer: float = 0.0
var _pulse_time: float = 0.0

var floating_layer: Control

var start_overlay: Control
var level_buttons: Array[Button] = []
var level_star_icons: Array[Array] = []
var level_score_labels: Array[Label] = []
var selected_menu_level: int = 1

var pause_overlay: Control

var result_overlay: Control
var result_title_label: Label
var result_stats_label: Label
var result_record_badge: PanelContainer
var result_star_icons: Array[DrawnIcon] = []
var upgrade_section: VBoxContainer
var upgrade_buttons: Dictionary = {}
var next_level_button: Button


func _ready() -> void:
	layer = 10
	_build_ui()


func _process(delta: float) -> void:
	_pulse_time += delta
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			toast_panel.visible = false


func _make_pill_style(bg: Color = C_CREAM, border: Color = C_BORDER, border_w: int = 3, radius: int = 18) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = C_SHADOW
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 2)
	sb.content_margin_left = 12
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


func _style_label(lbl: Label, font_size: int, color: Color = C_BORDER) -> void:
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)


func _style_action_button(btn: Button, bg: Color = C_MINT, hover_bg: Color = C_MINT_GLOW, font_size: int = 19) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", C_BORDER)
	btn.add_theme_stylebox_override("normal", _make_pill_style(bg, C_BORDER, 3, 20))
	btn.add_theme_stylebox_override("hover", _make_pill_style(hover_bg, C_BORDER, 3, 20))
	btn.add_theme_stylebox_override("pressed", _make_pill_style(C_OAK, C_BORDER, 3, 20))
	btn.add_theme_stylebox_override("disabled", _make_pill_style(C_GOLD_DIM, Color(0.24, 0.14, 0.1, 0.45), 2, 20))


func _build_ui() -> void:
	hud_root = Control.new()
	hud_root.name = "HUDRoot"
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud_root)

	# --- TOP-LEFT STATS + ORDER CARDS ---
	var tl_vbox := VBoxContainer.new()
	tl_vbox.position = Vector2(22, 16)
	tl_vbox.add_theme_constant_override("separation", 10)
	tl_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(tl_vbox)

	var stats_hbox := HBoxContainer.new()
	stats_hbox.add_theme_constant_override("separation", 10)
	stats_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl_vbox.add_child(stats_hbox)

	var tp := _create_stat_pill(stats_hbox, "clock", "Süre: 90 sn")
	time_pill = tp["pill"]
	time_label = tp["label"]

	var sp := _create_stat_pill(stats_hbox, "coin", "Puan: 0")
	score_pill = sp["pill"]
	score_label = sp["label"]

	var op := _create_stat_pill(stats_hbox, "cup", "Sipariş: 0/5")
	order_label = op["label"]

	status_pill = PanelContainer.new()
	status_pill.add_theme_stylebox_override("panel", _make_pill_style(C_GOLD, C_BORDER, 3, 20))
	status_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_hbox.add_child(status_pill)
	status_label = Label.new()
	status_label.text = "Gün 1"
	_style_label(status_label, 16)
	status_pill.add_child(status_label)

	# Order cards row (up to 3 slots)
	var cards_hbox := HBoxContainer.new()
	cards_hbox.add_theme_constant_override("separation", 10)
	cards_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl_vbox.add_child(cards_hbox)

	for i in range(3):
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(134, 118)
		card.add_theme_stylebox_override("panel", _make_pill_style(C_CREAM, C_BORDER, 3, 18))
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cards_hbox.add_child(card)

		var cv := VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 6)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(cv)

		var header_row := HBoxContainer.new()
		header_row.alignment = BoxContainer.ALIGNMENT_CENTER
		header_row.add_theme_constant_override("separation", 6)
		cv.add_child(header_row)

		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(10, 10)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var dot_style := StyleBoxFlat.new()
		dot_style.bg_color = C_MINT
		dot_style.set_corner_radius_all(5)
		dot.add_theme_stylebox_override("panel", dot_style)
		header_row.add_child(dot)

		var title := Label.new()
		title.text = "Espresso"
		_style_label(title, 18)
		header_row.add_child(title)

		var icons_row := HBoxContainer.new()
		icons_row.alignment = BoxContainer.ALIGNMENT_CENTER
		icons_row.add_theme_constant_override("separation", 6)
		cv.add_child(icons_row)

		var pbar := ProgressBar.new()
		pbar.custom_minimum_size = Vector2(104, 10)
		pbar.show_percentage = false
		pbar.min_value = 0.0
		pbar.max_value = 100.0
		pbar.value = 100.0
		var pbg := StyleBoxFlat.new()
		pbg.bg_color = Color("#E5D9C7")
		pbg.set_corner_radius_all(5)
		var pfill := StyleBoxFlat.new()
		pfill.bg_color = C_MINT_GLOW
		pfill.set_corner_radius_all(5)
		pbar.add_theme_stylebox_override("background", pbg)
		pbar.add_theme_stylebox_override("fill", pfill)
		cv.add_child(pbar)

		order_cards.append(card)
		order_titles.append(title)
		order_icons_box.append(icons_row)
		order_dots.append(dot)
		order_patience_bars.append(pbar)

	# Combo Pill below order cards
	combo_pill = PanelContainer.new()
	combo_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	combo_pill.add_theme_stylebox_override("panel", _make_pill_style(C_GOLD, C_BORDER, 3, 18))
	combo_pill.visible = false
	combo_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl_vbox.add_child(combo_pill)
	combo_label = Label.new()
	combo_label.text = "KOMBO x2!"
	_style_label(combo_label, 19, C_BORDER)
	combo_pill.add_child(combo_label)

	# --- TOP-RIGHT AUDIO + RESTART CONTROLS ---
	var tr_vbox := VBoxContainer.new()
	tr_vbox.anchor_left = 1.0
	tr_vbox.anchor_right = 1.0
	tr_vbox.offset_left = -355
	tr_vbox.offset_right = -22
	tr_vbox.offset_top = 16
	tr_vbox.add_theme_constant_override("separation", 8)
	tr_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(tr_vbox)

	var audio_row := HBoxContainer.new()
	audio_row.alignment = BoxContainer.ALIGNMENT_END
	audio_row.add_theme_constant_override("separation", 16)
	tr_vbox.add_child(audio_row)

	var mute_box := VBoxContainer.new()
	mute_box.alignment = BoxContainer.ALIGNMENT_CENTER
	mute_box.add_theme_constant_override("separation", 4)
	audio_row.add_child(mute_box)

	mute_button = Button.new()
	mute_button.name = "MuteButton"
	mute_button.custom_minimum_size = Vector2(94, 44)
	mute_button.focus_mode = Control.FOCUS_NONE
	mute_button.add_theme_stylebox_override("normal", _make_pill_style(C_CREAM, C_BORDER, 3, 22))
	mute_button.add_theme_stylebox_override("hover", _make_pill_style(C_CREAM_SOFT, C_BORDER, 3, 22))
	mute_button.add_theme_stylebox_override("pressed", _make_pill_style(C_OAK, C_BORDER, 3, 22))
	mute_button.pressed.connect(_on_mute_pressed)
	mute_box.add_child(mute_button)

	var mb_row := HBoxContainer.new()
	mb_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	mb_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mb_row.add_theme_constant_override("separation", 10)
	mb_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mute_button.add_child(mb_row)

	mute_icon = DrawnIcon.new("speaker", Vector2(24, 24))
	mb_row.add_child(mute_icon)

	mute_dot = Panel.new()
	mute_dot.custom_minimum_size = Vector2(22, 22)
	mute_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mute_dot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mute_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dot_sb := StyleBoxFlat.new()
	dot_sb.bg_color = C_MINT
	dot_sb.border_color = C_BORDER
	dot_sb.set_border_width_all(2)
	dot_sb.set_corner_radius_all(11)
	mute_dot.add_theme_stylebox_override("panel", dot_sb)
	mb_row.add_child(mute_dot)

	var mute_lbl := Label.new()
	mute_lbl.text = "Ses Aç/Kapat"
	mute_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(mute_lbl, 14)
	mute_box.add_child(mute_lbl)

	var vol_box := VBoxContainer.new()
	vol_box.alignment = BoxContainer.ALIGNMENT_CENTER
	vol_box.add_theme_constant_override("separation", 4)
	audio_row.add_child(vol_box)

	var vol_pill := PanelContainer.new()
	vol_pill.custom_minimum_size = Vector2(174, 44)
	vol_pill.add_theme_stylebox_override("panel", _make_pill_style(C_CREAM, C_BORDER, 3, 22))
	vol_box.add_child(vol_pill)

	volume_slider = HSlider.new()
	volume_slider.name = "VolumeSlider"
	volume_slider.min_value = 0.0
	volume_slider.max_value = 100.0
	volume_slider.step = 5.0
	volume_slider.value = 80.0
	volume_slider.focus_mode = Control.FOCUS_NONE
	volume_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var track_bg := StyleBoxFlat.new()
	track_bg.bg_color = C_ESPRESSO
	track_bg.set_corner_radius_all(7)
	track_bg.content_margin_top = 6
	track_bg.content_margin_bottom = 6
	var fill_bg := StyleBoxFlat.new()
	fill_bg.bg_color = C_MINT
	fill_bg.set_corner_radius_all(7)
	volume_slider.add_theme_stylebox_override("slider", track_bg)
	volume_slider.add_theme_stylebox_override("grabber_area", fill_bg)
	volume_slider.add_theme_stylebox_override("grabber_area_highlight", fill_bg)
	volume_slider.value_changed.connect(_on_volume_changed)
	vol_pill.add_child(volume_slider)

	var vol_lbl := Label.new()
	vol_lbl.text = "Ses Düzeyi"
	vol_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(vol_lbl, 14)
	vol_box.add_child(vol_lbl)

	var restart_row := HBoxContainer.new()
	restart_row.alignment = BoxContainer.ALIGNMENT_END
	tr_vbox.add_child(restart_row)

	var r_box := VBoxContainer.new()
	r_box.alignment = BoxContainer.ALIGNMENT_CENTER
	r_box.add_theme_constant_override("separation", 4)
	restart_row.add_child(r_box)

	restart_top_button = Button.new()
	restart_top_button.name = "RestartTopButton"
	restart_top_button.custom_minimum_size = Vector2(64, 48)
	restart_top_button.focus_mode = Control.FOCUS_NONE
	restart_top_button.add_theme_stylebox_override("normal", _make_pill_style(C_CREAM, C_BORDER, 3, 22))
	restart_top_button.add_theme_stylebox_override("hover", _make_pill_style(C_CREAM_SOFT, C_BORDER, 3, 22))
	restart_top_button.add_theme_stylebox_override("pressed", _make_pill_style(C_OAK, C_BORDER, 3, 22))
	restart_top_button.pressed.connect(_on_restart_pressed)
	r_box.add_child(restart_top_button)

	var r_center := CenterContainer.new()
	r_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	r_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	restart_top_button.add_child(r_center)
	r_center.add_child(DrawnIcon.new("reset_arrow", Vector2(26, 26)))

	var r_lbl := Label.new()
	r_lbl.text = "Yeniden Başlat"
	r_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(r_lbl, 14)
	r_box.add_child(r_lbl)

	# --- BOTTOM-LEFT HELD ITEM BADGE ---
	var held_panel := PanelContainer.new()
	held_panel.anchor_top = 1.0
	held_panel.anchor_bottom = 1.0
	held_panel.offset_left = 22
	held_panel.offset_top = -92
	held_panel.offset_right = 232
	held_panel.offset_bottom = -18
	held_panel.add_theme_stylebox_override("panel", _make_pill_style(C_CREAM, C_BORDER, 3, 36))
	held_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(held_panel)

	var held_row := HBoxContainer.new()
	held_row.add_theme_constant_override("separation", 10)
	held_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	held_panel.add_child(held_row)

	var badge_circle := PanelContainer.new()
	badge_circle.custom_minimum_size = Vector2(52, 52)
	badge_circle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge_circle.add_theme_stylebox_override("panel", _make_pill_style(C_MINT, C_BORDER, 3, 26))
	held_row.add_child(badge_circle)
	held_badge_icon = DrawnIcon.new("Boş", Vector2(30, 30))
	var bc_center := CenterContainer.new()
	bc_center.add_child(held_badge_icon)
	badge_circle.add_child(bc_center)

	held_label = Label.new()
	held_label.text = "Elde:\nBoş"
	held_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_style_label(held_label, 17)
	held_row.add_child(held_label)

	# --- DAY 1 TUTORIAL STRIP (BOTTOM-CENTER) ---
	tutorial_pill = PanelContainer.new()
	tutorial_pill.anchor_left = 0.5
	tutorial_pill.anchor_right = 0.5
	tutorial_pill.anchor_top = 1.0
	tutorial_pill.anchor_bottom = 1.0
	tutorial_pill.offset_left = -225
	tutorial_pill.offset_right = 155
	tutorial_pill.offset_top = -62
	tutorial_pill.offset_bottom = -20
	tutorial_pill.add_theme_stylebox_override("panel", _make_pill_style(C_CREAM_SOFT, C_OAK, 2, 16))
	tutorial_pill.visible = false
	tutorial_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(tutorial_pill)
	var tut_lbl := Label.new()
	tut_lbl.text = "İpucu: Space ile al/koy • E ile demle • Hızlı servis = Bahşiş!"
	tut_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tut_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_label(tut_lbl, 13, C_ESPRESSO)
	tutorial_pill.add_child(tut_lbl)

	# --- BOTTOM-RIGHT KEY HINTS ---
	var keys_row := HBoxContainer.new()
	keys_row.anchor_left = 1.0
	keys_row.anchor_right = 1.0
	keys_row.anchor_top = 1.0
	keys_row.anchor_bottom = 1.0
	keys_row.offset_left = -525
	keys_row.offset_right = -22
	keys_row.offset_top = -90
	keys_row.offset_bottom = -16
	keys_row.alignment = BoxContainer.ALIGNMENT_END
	keys_row.add_theme_constant_override("separation", 14)
	keys_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(keys_row)

	_add_key_hint(keys_row, "WASD / Ok", "Hareket")
	_add_key_hint(keys_row, "Space", "Al / Çöp / Servis")
	_add_key_hint(keys_row, "E", "Demle")
	_add_key_hint(keys_row, "Esc / P", "Duraklat")

	# --- FLOATING SCORE LAYER ---
	floating_layer = Control.new()
	floating_layer.name = "FloatingLayer"
	floating_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	floating_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(floating_layer)

	# --- TRANSIENT TOAST MESSAGE ---
	toast_panel = PanelContainer.new()
	toast_panel.anchor_left = 0.5
	toast_panel.anchor_right = 0.5
	toast_panel.offset_left = -165
	toast_panel.offset_right = 165
	toast_panel.offset_top = 68
	toast_panel.offset_bottom = 112
	toast_panel.add_theme_stylebox_override("panel", _make_pill_style(C_CREAM, C_CORAL, 3, 20))
	toast_panel.visible = false
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(toast_panel)

	toast_label = Label.new()
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_label(toast_label, 17, C_BORDER)
	toast_panel.add_child(toast_label)

	# --- OVERLAYS ---
	start_overlay = _build_start_overlay(hud_root)
	pause_overlay = _build_pause_overlay(hud_root)
	result_overlay = _build_result_overlay(hud_root)


func _create_stat_pill(parent: HBoxContainer, icon_kind: String, initial_text: String) -> Dictionary:
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", _make_pill_style(C_CREAM, C_BORDER, 3, 22))
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(pill)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 7)
	pill.add_child(hb)
	hb.add_child(DrawnIcon.new(icon_kind, Vector2(22, 22)))

	var lbl := Label.new()
	lbl.text = initial_text
	_style_label(lbl, 17)
	hb.add_child(lbl)
	return {"pill": pill, "label": lbl}


func _add_key_hint(parent: HBoxContainer, key_text: String, desc_text: String) -> void:
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 4)
	parent.add_child(vb)

	var key_pill := PanelContainer.new()
	key_pill.add_theme_stylebox_override("panel", _make_pill_style(C_CREAM, C_BORDER, 3, 12))
	vb.add_child(key_pill)

	var kl := Label.new()
	kl.text = key_text
	kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(kl, 14)
	key_pill.add_child(kl)

	var dl := Label.new()
	dl.text = desc_text
	dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(dl, 13)
	vb.add_child(dl)


func _build_start_overlay(parent: Control) -> Control:
	var bg := ColorRect.new()
	bg.name = "StartOverlay"
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.24, 0.14, 0.10, 0.28)
	parent.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(720, 410)
	card.add_theme_stylebox_override("panel", _make_pill_style(C_CREAM, C_BORDER, 4, 28))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var title := Label.new()
	title.text = "Rush Cafe 3D"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(title, 34)
	vb.add_child(title)

	var sub := Label.new()
	sub.text = "3 Günlük Barista Maratonu • Siparişleri hazırla, kombo yap, yıldızları topla!"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(sub, 15, C_ESPRESSO)
	vb.add_child(sub)

	var lvl_row := HBoxContainer.new()
	lvl_row.alignment = BoxContainer.ALIGNMENT_CENTER
	lvl_row.add_theme_constant_override("separation", 14)
	vb.add_child(lvl_row)

	for lvl_idx in [1, 2, 3]:
		var cfg: Dictionary = CafeRules.LEVEL_CONFIGS[lvl_idx]
		var btn := Button.new()
		btn.name = "LevelButton_%d" % lvl_idx
		btn.custom_minimum_size = Vector2(208, 152)
		_style_action_button(btn, C_CREAM_SOFT, C_MINT, 16)
		lvl_row.add_child(btn)

		var lvb := VBoxContainer.new()
		lvb.set_anchors_preset(Control.PRESET_FULL_RECT)
		lvb.alignment = BoxContainer.ALIGNMENT_CENTER
		lvb.add_theme_constant_override("separation", 6)
		lvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(lvb)

		var ltitle := Label.new()
		ltitle.text = str(cfg["name"])
		ltitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_style_label(ltitle, 16)
		lvb.add_child(ltitle)

		var lsub := Label.new()
		lsub.text = str(cfg["subtitle"])
		lsub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lsub.autowrap_mode = TextServer.AUTOWRAP_WORD
		_style_label(lsub, 12, C_ESPRESSO)
		lvb.add_child(lsub)

		var stars_row := HBoxContainer.new()
		stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
		stars_row.add_theme_constant_override("separation", 4)
		lvb.add_child(stars_row)
		var star_arr: Array = []
		for _s in range(3):
			var si := DrawnIcon.new("star", Vector2(24, 24), false)
			stars_row.add_child(si)
			star_arr.append(si)

		var sc_lbl := Label.new()
		sc_lbl.text = "En İyi: 0"
		sc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_style_label(sc_lbl, 13, C_ESPRESSO)
		lvb.add_child(sc_lbl)

		var captured_lvl: int = lvl_idx
		btn.pressed.connect(func() -> void:
			selected_menu_level = captured_lvl
			var am := _audio()
			if am:
				am.play_ui_click()
			emit_signal("start_level_pressed", captured_lvl)
		)

		level_buttons.append(btn)
		level_star_icons.append(star_arr)
		level_score_labels.append(sc_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	vb.add_child(btn_row)

	var play_btn := Button.new()
	play_btn.name = "StartButton"
	play_btn.text = "Başla"
	play_btn.custom_minimum_size = Vector2(210, 50)
	_style_action_button(play_btn, C_MINT, C_MINT_GLOW, 21)
	play_btn.pressed.connect(func() -> void:
		var am := _audio()
		if am:
			am.play_ui_click()
		emit_signal("start_level_pressed", selected_menu_level)
	)
	btn_row.add_child(play_btn)

	var quit_btn := Button.new()
	quit_btn.name = "QuitButton"
	quit_btn.text = "Çıkış (Portal)" if OS.has_feature("web") else "Çıkış"
	quit_btn.custom_minimum_size = Vector2(190, 50)
	_style_action_button(quit_btn, C_CREAM_SOFT, C_CORAL, 18)
	quit_btn.pressed.connect(func() -> void:
		var am := _audio()
		if am:
			am.play_ui_click()
		emit_signal("quit_pressed")
	)
	btn_row.add_child(quit_btn)
	return bg


func _build_pause_overlay(parent: Control) -> Control:
	var bg := ColorRect.new()
	bg.name = "PauseOverlay"
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.24, 0.14, 0.10, 0.34)
	bg.visible = false
	parent.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(360, 330)
	card.add_theme_stylebox_override("panel", _make_pill_style(C_CREAM, C_BORDER, 4, 26))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var title := Label.new()
	title.text = "Duraklatıldı"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(title, 30)
	vb.add_child(title)

	var b_res := Button.new()
	b_res.text = "Devam Et"
	b_res.custom_minimum_size = Vector2(210, 46)
	b_res.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_action_button(b_res, C_MINT, C_MINT_GLOW, 19)
	b_res.pressed.connect(func() -> void:
		var am := _audio()
		if am:
			am.play_ui_click()
		emit_signal("resume_pressed")
	)
	vb.add_child(b_res)

	var b_rep := Button.new()
	b_rep.text = "Tekrar"
	b_rep.custom_minimum_size = Vector2(210, 44)
	b_rep.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_action_button(b_rep, C_CREAM_SOFT, C_OAK, 18)
	b_rep.pressed.connect(_on_restart_pressed)
	vb.add_child(b_rep)

	var b_menu := Button.new()
	b_menu.text = "Ana Menü"
	b_menu.custom_minimum_size = Vector2(210, 44)
	b_menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_action_button(b_menu, C_CREAM_SOFT, C_CORAL, 18)
	b_menu.pressed.connect(func() -> void:
		var am := _audio()
		if am:
			am.play_ui_click()
		emit_signal("menu_pressed")
	)
	vb.add_child(b_menu)

	var b_quit := Button.new()
	b_quit.text = "Çıkış (Portal)" if OS.has_feature("web") else "Çıkış"
	b_quit.custom_minimum_size = Vector2(210, 44)
	b_quit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_action_button(b_quit, C_BERRY, Color("#C63943"), 18)
	b_quit.add_theme_color_override("font_color", Color("#FFFFFF"))
	b_quit.pressed.connect(func() -> void:
		var am := _audio()
		if am:
			am.play_ui_click()
		emit_signal("quit_pressed")
	)
	vb.add_child(b_quit)
	return bg


func _build_result_overlay(parent: Control) -> Control:
	var bg := ColorRect.new()
	bg.name = "ResultOverlay"
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.24, 0.14, 0.10, 0.32)
	bg.visible = false
	parent.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(560, 390)
	card.add_theme_stylebox_override("panel", _make_pill_style(C_CREAM, C_BORDER, 4, 28))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var top_row := HBoxContainer.new()
	top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	top_row.add_theme_constant_override("separation", 10)
	vb.add_child(top_row)

	result_title_label = Label.new()
	result_title_label.text = "Gün Tamamlandı!"
	_style_label(result_title_label, 32)
	top_row.add_child(result_title_label)

	result_record_badge = PanelContainer.new()
	result_record_badge.add_theme_stylebox_override("panel", _make_pill_style(C_GOLD, C_BORDER, 2, 14))
	result_record_badge.visible = false
	top_row.add_child(result_record_badge)
	var rb_lbl := Label.new()
	rb_lbl.text = "YENİ REKOR!"
	_style_label(rb_lbl, 14)
	result_record_badge.add_child(rb_lbl)

	# 3 large stars
	var star_row := HBoxContainer.new()
	star_row.alignment = BoxContainer.ALIGNMENT_CENTER
	star_row.add_theme_constant_override("separation", 12)
	vb.add_child(star_row)
	for _i in range(3):
		var st := DrawnIcon.new("star", Vector2(52, 52), false)
		star_row.add_child(st)
		result_star_icons.append(st)

	result_stats_label = Label.new()
	result_stats_label.text = "Puan: 680   •   Sipariş: 5/5   •   En İyi: 680"
	result_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(result_stats_label, 18, C_ESPRESSO)
	vb.add_child(result_stats_label)

	# Between-days upgrade chooser
	upgrade_section = VBoxContainer.new()
	upgrade_section.alignment = BoxContainer.ALIGNMENT_CENTER
	upgrade_section.add_theme_constant_override("separation", 8)
	vb.add_child(upgrade_section)

	var up_title := Label.new()
	up_title.text = "Sonraki Gün İçin Yükseltme Seç:"
	up_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(up_title, 15, C_ESPRESSO)
	upgrade_section.add_child(up_title)

	var up_row := HBoxContainer.new()
	up_row.alignment = BoxContainer.ALIGNMENT_CENTER
	up_row.add_theme_constant_override("separation", 10)
	upgrade_section.add_child(up_row)

	var up_specs := [
		{"id": "fast_brew", "label": "Hızlı Demleme\n(-0.5 sn)"},
		{"id": "fast_move", "label": "Hızlı Hareket\n(+%20 Hız)"},
		{"id": "extra_patience", "label": "+Sabır\n(+%25 Süre)"},
	]
	for sp in up_specs:
		var uid: String = sp["id"]
		var ubtn := Button.new()
		ubtn.text = sp["label"]
		ubtn.custom_minimum_size = Vector2(154, 54)
		_style_action_button(ubtn, C_CREAM_SOFT, C_MINT, 14)
		ubtn.pressed.connect(func() -> void:
			var am := _audio()
			if am:
				am.play_ui_click()
			_highlight_upgrade_button(uid)
			emit_signal("upgrade_selected", uid)
		)
		up_row.add_child(ubtn)
		upgrade_buttons[uid] = ubtn

	# Bottom action buttons: Next / Retry / Menu
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	vb.add_child(btn_row)

	next_level_button = Button.new()
	next_level_button.name = "NextLevelButton"
	next_level_button.text = "Sonraki Bölüm"
	next_level_button.custom_minimum_size = Vector2(168, 48)
	_style_action_button(next_level_button, C_MINT, C_MINT_GLOW, 18)
	next_level_button.pressed.connect(func() -> void:
		var am := _audio()
		if am:
			am.play_ui_click()
		emit_signal("next_level_pressed")
	)
	btn_row.add_child(next_level_button)

	var retry_btn := Button.new()
	retry_btn.name = "ResultRestartButton"
	retry_btn.text = "Tekrar"
	retry_btn.custom_minimum_size = Vector2(126, 48)
	_style_action_button(retry_btn, C_CREAM_SOFT, C_OAK, 18)
	retry_btn.pressed.connect(_on_restart_pressed)
	btn_row.add_child(retry_btn)

	var menu_btn := Button.new()
	menu_btn.name = "ResultMenuButton"
	menu_btn.text = "Menü"
	menu_btn.custom_minimum_size = Vector2(116, 48)
	_style_action_button(menu_btn, C_CREAM_SOFT, C_CORAL, 18)
	menu_btn.pressed.connect(func() -> void:
		var am := _audio()
		if am:
			am.play_ui_click()
		emit_signal("menu_pressed")
	)
	btn_row.add_child(menu_btn)
	return bg


func _highlight_upgrade_button(selected_id: String) -> void:
	for uid in upgrade_buttons.keys():
		var btn: Button = upgrade_buttons[uid]
		if uid == selected_id:
			_style_action_button(btn, C_MINT, C_MINT_GLOW, 14)
		else:
			_style_action_button(btn, C_CREAM_SOFT, C_OAK, 14)


func show_toast(message: String, is_positive: bool = false) -> void:
	if message.is_empty():
		return
	toast_label.text = message
	var border_col := C_MINT_GLOW if is_positive else C_CORAL
	toast_panel.add_theme_stylebox_override("panel", _make_pill_style(C_CREAM, border_col, 3, 20))
	toast_panel.visible = true
	_toast_timer = 1.6


func spawn_floating_text(text_str: String, screen_pos: Vector2, color: Color = C_GOLD, persist_for_screenshot: bool = false) -> void:
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", _make_pill_style(color, C_BORDER, 3, 16))
	pill.position = screen_pos
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	floating_layer.add_child(pill)

	var lbl := Label.new()
	lbl.text = text_str
	_style_label(lbl, 19, C_BORDER)
	pill.add_child(lbl)

	if persist_for_screenshot:
		return

	pill.scale = Vector2(0.7, 0.7)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(pill, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(pill, "position:y", screen_pos.y - 68.0, 1.05).set_ease(Tween.EASE_OUT)
	tw.tween_property(pill, "modulate:a", 0.0, 0.35).set_delay(0.75)
	tw.chain().tween_callback(pill.queue_free)


func clear_floating_texts() -> void:
	for ch in floating_layer.get_children():
		ch.queue_free()


func pop_score_pill() -> void:
	score_pill.pivot_offset = score_pill.size * 0.5
	var tw := create_tween()
	tw.tween_property(score_pill, "scale", Vector2(1.14, 1.14), 0.09)
	tw.tween_property(score_pill, "scale", Vector2.ONE, 0.14)


func sync_save_menu(save_data: SaveData) -> void:
	for i in range(3):
		var lvl := i + 1
		var unlocked := save_data.is_level_unlocked(lvl)
		var stars := save_data.get_stars(lvl)
		var best := save_data.get_best_score(lvl)
		var btn: Button = level_buttons[i]
		btn.disabled = not unlocked
		if unlocked:
			_style_action_button(btn, C_CREAM_SOFT if lvl != selected_menu_level else Color("#DDF6EC"), C_MINT, 16)
		var s_arr: Array = level_star_icons[i]
		for s in range(3):
			(s_arr[s] as DrawnIcon).set_filled(s < stars)
		if unlocked:
			level_score_labels[i].text = "En İyi: %d" % best
		else:
			level_score_labels[i].text = "Kilitli (Gün %d ≥1★)" % (lvl - 1)


func sync_result_screen(rules: CafeRules, save_data: SaveData, is_new_record: bool) -> void:
	var earned_stars := rules.compute_stars()
	var best := save_data.get_best_score(rules.current_level)
	result_record_badge.visible = is_new_record and rules.phase == CafeRules.Phase.WON

	for i in range(3):
		var st := result_star_icons[i]
		st.set_filled(i < earned_stars)
		st.scale = Vector2.ONE
		if i < earned_stars:
			st.pivot_offset = st.custom_minimum_size * 0.5
			var tw := create_tween()
			tw.tween_property(st, "scale", Vector2(1.22, 1.22), 0.14).set_delay(float(i) * 0.12)
			tw.tween_property(st, "scale", Vector2.ONE, 0.14)

	if rules.phase == CafeRules.Phase.WON:
		result_title_label.text = "Gün %d Tamamlandı!" % rules.current_level
		next_level_button.visible = (rules.current_level < 3)
		upgrade_section.visible = (rules.current_level < 3)
		_highlight_upgrade_button(rules.active_upgrade)
	else:
		result_title_label.text = "Süre Doldu!"
		next_level_button.visible = false
		upgrade_section.visible = false

	result_stats_label.text = "Puan: %d   •   Sipariş: %d/%d   •   En İyi: %d" % [
		rules.score, rules.orders_served, rules.total_orders, best
	]


func sync_from_rules(rules: CafeRules, save_data: SaveData = null) -> void:
	var secs := int(ceil(rules.time_remaining))
	time_label.text = "Süre: %d sn" % secs
	score_label.text = "Puan: %d" % rules.score
	order_label.text = "Sipariş: %d/%d" % [rules.orders_served, rules.total_orders]

	# Urgent last-10-seconds pulse on Time Pill
	var urgent := (rules.phase == CafeRules.Phase.PLAYING and rules.time_remaining <= 10.0 and rules.time_remaining > 0.0)
	if urgent:
		var pulse := 1.0 + sin(_pulse_time * 10.0) * 0.06
		time_pill.pivot_offset = time_pill.size * 0.5
		time_pill.scale = Vector2(pulse, pulse)
		time_pill.add_theme_stylebox_override("panel", _make_pill_style(Color("#FFE4DF"), C_CORAL, 3, 22))
	else:
		time_pill.scale = Vector2.ONE
		time_pill.add_theme_stylebox_override("panel", _make_pill_style(C_CREAM, C_BORDER, 3, 22))

	# Day / Turbo / Rush status pill
	if rules.turbo_timer > 0.0:
		status_label.text = "TURBO %d sn" % int(ceil(rules.turbo_timer))
		status_pill.add_theme_stylebox_override("panel", _make_pill_style(C_GOLD, C_BORDER, 3, 20))
	elif rules.rush_hour_active:
		status_label.text = "YOĞUN SAAT!"
		status_pill.add_theme_stylebox_override("panel", _make_pill_style(C_CORAL, C_BORDER, 3, 20))
	else:
		status_label.text = "Gün %d" % rules.current_level
		status_pill.add_theme_stylebox_override("panel", _make_pill_style(C_CREAM_SOFT, C_BORDER, 3, 20))

	# Combo badge
	if rules.combo_streak >= 2 and rules.phase == CafeRules.Phase.PLAYING:
		combo_pill.visible = true
		combo_label.text = "KOMBO x%d!" % rules.combo_streak
	else:
		combo_pill.visible = false

	var held_text := rules.held_item if rules.held_item != "" else "Boş"
	held_label.text = "Elde:\n%s" % held_text
	held_badge_icon.set_kind(held_text)

	tutorial_pill.visible = (rules.phase == CafeRules.Phase.PLAYING and rules.current_level == 1)

	# Order cards with patience bars
	for i in range(3):
		var card := order_cards[i]
		if i < rules.active_orders.size():
			card.visible = true
			var entry: Dictionary = rules.active_orders[i]
			var recipe := str(entry["recipe"])
			var pat_ratio := clampf(float(entry["patience"]) / maxf(1.0, float(entry["max_patience"])), 0.0, 1.0)
			order_titles[i].text = recipe
			var is_ready_match := (rules.held_item == recipe)
			var border_col := C_MINT_GLOW if is_ready_match else C_BORDER
			var bw := 4 if is_ready_match else 3
			card.add_theme_stylebox_override("panel", _make_pill_style(C_CREAM, border_col, bw, 18))

			var dsb := order_dots[i].get_theme_stylebox("panel") as StyleBoxFlat
			if dsb:
				dsb.bg_color = C_MINT_GLOW if is_ready_match else C_CORAL

			var pbar := order_patience_bars[i]
			pbar.value = pat_ratio * 100.0
			var pfill := pbar.get_theme_stylebox("fill") as StyleBoxFlat
			if pfill:
				pfill.bg_color = C_MINT_GLOW if pat_ratio >= 0.6 else (C_GOLD if pat_ratio >= 0.3 else C_CORAL)

			for child in order_icons_box[i].get_children():
				child.queue_free()
			match recipe:
				"Espresso":
					order_icons_box[i].add_child(DrawnIcon.new("Kahve Çekirdeği", Vector2(30, 30)))
				"Latte":
					order_icons_box[i].add_child(DrawnIcon.new("Kahve Çekirdeği", Vector2(28, 28)))
					order_icons_box[i].add_child(DrawnIcon.new("Süt", Vector2(28, 28)))
				"Kapuçino":
					order_icons_box[i].add_child(DrawnIcon.new("Kahve Çekirdeği", Vector2(24, 24)))
					order_icons_box[i].add_child(DrawnIcon.new("Süt", Vector2(24, 24)))
					order_icons_box[i].add_child(DrawnIcon.new("Süt", Vector2(24, 24)))
				"Kurabiye":
					order_icons_box[i].add_child(DrawnIcon.new("Kurabiye", Vector2(30, 30)))
				"Pasta":
					order_icons_box[i].add_child(DrawnIcon.new("Pasta", Vector2(30, 30)))
		else:
			card.visible = false

	start_overlay.visible = (rules.phase == CafeRules.Phase.TITLE)
	pause_overlay.visible = (rules.phase == CafeRules.Phase.PAUSED)
	result_overlay.visible = (rules.phase == CafeRules.Phase.WON or rules.phase == CafeRules.Phase.LOST)
	if start_overlay.visible and save_data != null:
		sync_save_menu(save_data)


func _audio() -> Node:
	return get_tree().root.get_node_or_null("AudioManager") if get_tree() else null


func _on_mute_pressed() -> void:
	var am := _audio()
	var new_muted: bool = not bool(am.is_muted()) if am else false
	if am:
		am.set_muted(new_muted)
		am.play_ui_click()
	mute_icon.muted_flag = new_muted
	mute_icon.queue_redraw()
	var dot_sb := mute_dot.get_theme_stylebox("panel") as StyleBoxFlat
	if dot_sb:
		dot_sb.bg_color = C_CORAL if new_muted else C_MINT
	emit_signal("mute_toggled", new_muted)


func _on_volume_changed(val: float) -> void:
	var am := _audio()
	if am:
		am.set_master_volume_percent(val)
	emit_signal("volume_changed", val)


func _on_restart_pressed() -> void:
	var am := _audio()
	if am:
		am.play_ui_click()
	emit_signal("restart_pressed")
