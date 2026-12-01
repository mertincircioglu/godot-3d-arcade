extends Node3D

enum GameState {
	TITLE,
	PLAYING,
	PAUSED,
	WON,
	LOST,
}

const SPIRIT_CLAMP := 9.5
const SPIRIT_Y := 0.8
const SPIRIT_RADIUS := 0.48
const SPIRIT_BASE_SPEED := 6.2
const SPIRIT_BOOST_MULT := 1.4
const INTERACT_RANGE := 2.2
const PICKUP_RANGE := 1.25
const MIRROR_TURN_DURATION := 0.20
const COMBO_WINDOW := 14.0

const COL_TERRACE_BASE := Color("#BA9E7B")
const COL_TERRACE_RIM := Color("#AC916E")
const COL_TILE_A := Color("#E5D3B3")
const COL_TILE_B := Color("#DBC49E")
const COL_TILE_C := Color("#D1B68B")
const COL_STONE_DARK := Color("#887158")
const COL_STONE_MED := Color("#A68E72")
const COL_STONE_LIGHT := Color("#BEA78B")
const COL_WATER := Color("#2EC4B6")
const COL_WATER_BRIGHT := Color("#48DBE0")
const COL_SUN_CORE := Color("#FFF7C2")
const COL_SUN_GLOW := Color("#FFC43D")
const COL_CYAN_CORE := Color("#C9FDFF")
const COL_CYAN_GLOW := Color("#2EC4B6")
const COL_MAG_CORE := Color("#FFD6FF")
const COL_MAG_GLOW := Color("#E056FD")
const COL_MIRROR_GLASS := Color("#7CC6E8")
const COL_SPIRIT_CORE := Color("#BDF8FF")
const COL_SPIRIT_GLOW := Color("#3AD6E6")
const COL_WITHERED := Color("#6B5B7B")
const COL_WITHERED_STEM := Color("#4E415C")
const COL_BLOOM_LEAF := Color("#2ECC71")
const COL_BLOOM_PETAL_A := Color("#E056FD")
const COL_BLOOM_PETAL_B := Color("#FF6EC7")
const COL_GATE_WOOD := Color("#7A5C43")
const COL_HUD_BG := Color("#F7EEDB")
const COL_HUD_BORDER := Color("#9A8060")
const COL_HUD_TEXT := Color("#3D2E1E")
const COL_HUD_SUBTEXT := Color("#6B5742")
const COL_URGENT_BG := Color("#FFE5DF")
const COL_URGENT_BORDER := Color("#D94A38")

@onready var camera: Camera3D = $Camera3D
@onready var world_root: Node3D = $WorldRoot
@onready var hud_layer: CanvasLayer = $HUD

var save_manager: SaveManager
var current_level_index: int = 0
var current_level_cfg: Dictionary = {}

var game_state: GameState = GameState.TITLE
var time_remaining: float = 90.0
var score: int = 0
var time_bonus_awarded: int = 0
var move_count: int = 0
var hint_used: bool = false
var earned_stars: int = 0
var is_new_record_run: bool = false

var combo_count: int = 0
var combo_timer: float = 0.0
var speed_boost_timer: float = 0.0
var shake_timer: float = 0.0
var shake_strength: float = 0.0
var _camera_base_pos := Vector3(16.0, 17.5, 20.5)
var _camera_look_target := Vector3(-0.30, 0.0, -0.60)

var spirit_xz: Vector2 = Vector2(-4.0, 2.0)
var spirit_facing_angle: float = 0.0
var is_moving_now: bool = false
var bob_time: float = 0.0
var is_screenshot_mode: bool = false

var _tutorial_rotated_once: bool = false
var _tutorial_sluiced_once: bool = false

var _solid_colliders: Array[Dictionary] = []
var _mirrors: Array[Dictionary] = []
var _flowers: Array[Dictionary] = []
var _sluices: Array[Dictionary] = []
var _clouds: Array[Dictionary] = []
var _prisms: Array[Dictionary] = []
var _pickups: Array[Dictionary] = []
var _beam_segments: Array[Dictionary] = []
var _particles: Array[Dictionary] = []
var _floating_texts: Array[Dictionary] = []

var _spirit_node: Node3D
var _spirit_aura: MeshInstance3D
var _interact_ring: MeshInstance3D
var _hint_beacon: MeshInstance3D
var _beam_root: Node3D
var _particle_root: Node3D
var _beam_materials: Array[StandardMaterial3D] = []
var _shared_beam_mats: Dictionary = {}
var _shared_particle_mesh: BoxMesh
var _shared_particle_mats: Dictionary = {}
var _last_beam_signature: String = ""
var _water_mats: Array[StandardMaterial3D] = []

var _was_cloud_blocking: bool = false
var _lit_prism_count: int = 0

# HUD controls
var _hud_root: Control
var _float_layer: Control
var _timer_panel: PanelContainer
var _timer_label: Label
var _score_label: Label
var _bloom_label: Label
var _moves_label: Label
var _level_badge_label: Label
var _combo_badge: PanelContainer
var _combo_label: Label
var _boost_badge: PanelContainer
var _tutorial_panel: PanelContainer
var _tutorial_label: Label
var _flower_indicators: Array[Dictionary] = []
var _sound_btn_icon: Control
var _sound_btn_label: Label
var _volume_slider: HSlider
var _warning_panel: PanelContainer
var _warning_label: Label
var _warning_timer: float = 0.0
var _last_warning_text: String = ""

var _title_overlay: Control
var _level_cards_box: HBoxContainer
var _pause_overlay: Control
var _result_overlay: Control
var _result_title_label: Label
var _result_body_label: Label
var _result_record_label: Label
var _result_star_icons: Array[Control] = []
var _result_next_btn: Button


class HudIcon extends Control:
	var icon_type: String = "crystal"
	var active: bool = true
	var tint_color: Color = Color.WHITE

	func _init(p_type: String, p_size: Vector2 = Vector2(22, 22), p_active: bool = true, p_tint: Color = Color.WHITE) -> void:
		icon_type = p_type
		active = p_active
		tint_color = p_tint
		custom_minimum_size = p_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_active(v: bool) -> void:
		if active != v:
			active = v
			queue_redraw()

	func set_tint(c: Color) -> void:
		if tint_color != c:
			tint_color = c
			queue_redraw()

	func set_icon_type(v: String) -> void:
		if icon_type != v:
			icon_type = v
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var c := Vector2(w * 0.5, h * 0.5)
		var r := minf(w, h) * 0.42
		match icon_type:
			"hourglass":
				var frame_col := Color("#7C5E3C")
				var sand_col := Color("#E6B34B")
				draw_line(Vector2(c.x - r * 0.7, c.y - r), Vector2(c.x + r * 0.7, c.y - r), frame_col, 2.2)
				draw_line(Vector2(c.x - r * 0.7, c.y + r), Vector2(c.x + r * 0.7, c.y + r), frame_col, 2.2)
				draw_colored_polygon(PackedVector2Array([
					Vector2(c.x - r * 0.58, c.y - r * 0.85),
					Vector2(c.x + r * 0.58, c.y - r * 0.85),
					Vector2(c.x, c.y),
				]), sand_col)
				draw_colored_polygon(PackedVector2Array([
					Vector2(c.x, c.y),
					Vector2(c.x - r * 0.58, c.y + r * 0.85),
					Vector2(c.x + r * 0.58, c.y + r * 0.85),
				]), sand_col.lightened(0.15))
			"crystal":
				draw_colored_polygon(PackedVector2Array([
					Vector2(c.x, c.y - r),
					Vector2(c.x + r * 0.68, c.y - r * 0.15),
					Vector2(c.x + r * 0.42, c.y + r * 0.9),
					Vector2(c.x - r * 0.42, c.y + r * 0.9),
					Vector2(c.x - r * 0.68, c.y - r * 0.15),
				]), Color("#FFD166"))
				draw_colored_polygon(PackedVector2Array([
					Vector2(c.x, c.y - r),
					Vector2(c.x + r * 0.68, c.y - r * 0.15),
					Vector2(c.x, c.y + r * 0.35),
				]), Color("#FFEA9F"))
			"lotus":
				draw_colored_polygon(PackedVector2Array([
					Vector2(c.x - r, c.y + r * 0.3),
					Vector2(c.x, c.y + r * 0.85),
					Vector2(c.x + r, c.y + r * 0.3),
					Vector2(c.x, c.y + r * 0.1),
				]), Color("#2ECC71"))
				draw_colored_polygon(PackedVector2Array([
					Vector2(c.x, c.y - r),
					Vector2(c.x + r * 0.48, c.y + r * 0.1),
					Vector2(c.x, c.y + r * 0.55),
					Vector2(c.x - r * 0.48, c.y + r * 0.1),
				]), Color("#E056FD"))
				draw_colored_polygon(PackedVector2Array([
					Vector2(c.x - r * 0.85, c.y - r * 0.3),
					Vector2(c.x - r * 0.15, c.y + r * 0.45),
					Vector2(c.x - r * 0.48, c.y + r * 0.1),
				]), Color("#FF6EC7"))
				draw_colored_polygon(PackedVector2Array([
					Vector2(c.x + r * 0.85, c.y - r * 0.3),
					Vector2(c.x + r * 0.48, c.y + r * 0.1),
					Vector2(c.x + r * 0.15, c.y + r * 0.45),
				]), Color("#FF6EC7"))
			"sun":
				var active_col := tint_color if tint_color != Color.WHITE else Color("#F5B82E")
				var col := active_col if active else Color("#A59C91")
				var core := active_col.lightened(0.35) if active else Color("#BEB6AB")
				draw_circle(c, r * 0.52, col)
				draw_circle(c, r * 0.32, core)
				for i in range(8):
					var a := float(i) * TAU / 8.0
					var p1 := c + Vector2(cos(a), sin(a)) * (r * 0.65)
					var p2 := c + Vector2(cos(a), sin(a)) * (r * 0.96)
					draw_line(p1, p2, col, 2.0)
			"drop":
				var col := Color("#2EC4B6") if active else Color("#A59C91")
				var hi := Color("#8CECE3") if active else Color("#C9C2B8")
				draw_colored_polygon(PackedVector2Array([
					Vector2(c.x, c.y - r * 0.95),
					Vector2(c.x + r * 0.64, c.y + r * 0.15),
					Vector2(c.x + r * 0.45, c.y + r * 0.72),
					Vector2(c.x, c.y + r * 0.92),
					Vector2(c.x - r * 0.45, c.y + r * 0.72),
					Vector2(c.x - r * 0.64, c.y + r * 0.15),
				]), col)
				draw_circle(Vector2(c.x - r * 0.16, c.y + r * 0.28), r * 0.18, hi)
			"star":
				var pts := PackedVector2Array()
				for i in range(10):
					var ang := -PI * 0.5 + float(i) * PI / 5.0
					var rad := r * (1.02 if i % 2 == 0 else 0.46)
					pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
				var fill_col := Color("#F7B731") if active else Color("#C9BDA9")
				var outline_col := Color("#B87D14") if active else Color("#9A8E7A")
				draw_colored_polygon(pts, fill_col)
				pts.append(pts[0])
				draw_polyline(pts, outline_col, 1.6, true)
			"speaker", "speaker_muted":
				var col := Color("#3D2E1E")
				draw_colored_polygon(PackedVector2Array([
					Vector2(c.x - r * 0.8, c.y - r * 0.3),
					Vector2(c.x - r * 0.35, c.y - r * 0.3),
					Vector2(c.x + r * 0.15, c.y - r * 0.72),
					Vector2(c.x + r * 0.15, c.y + r * 0.72),
					Vector2(c.x - r * 0.35, c.y + r * 0.3),
					Vector2(c.x - r * 0.8, c.y + r * 0.3),
				]), col)
				if icon_type == "speaker":
					draw_arc(Vector2(c.x + r * 0.15, c.y), r * 0.42, -0.7, 0.7, 10, col, 1.9)
					draw_arc(Vector2(c.x + r * 0.15, c.y), r * 0.72, -0.7, 0.7, 12, col, 1.9)
				else:
					draw_line(Vector2(c.x + r * 0.35, c.y - r * 0.35), Vector2(c.x + r * 0.85, c.y + r * 0.35), Color("#C94A4A"), 2.2)
					draw_line(Vector2(c.x + r * 0.85, c.y - r * 0.35), Vector2(c.x + r * 0.35, c.y + r * 0.35), Color("#C94A4A"), 2.2)
			"restart":
				var col := Color("#3D2E1E")
				draw_arc(c, r * 0.68, -0.35, PI * 1.45, 18, col, 2.4)
				var tip := c + Vector2(cos(-0.35), sin(-0.35)) * (r * 0.68)
				draw_colored_polygon(PackedVector2Array([
					tip + Vector2(3, 5),
					tip + Vector2(6, -5),
					tip + Vector2(-5, -2),
				]), col)


func _ready() -> void:
	save_manager = SaveManager.new()
	_setup_camera()
	_build_hud()
	load_level(0, GameState.TITLE)

	if "--capture-screenshots" in OS.get_cmdline_user_args():
		is_screenshot_mode = true
		call_deferred("_run_screenshot_capture")


func _setup_camera() -> void:
	if camera == null:
		return
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 22.8
	camera.position = _camera_base_pos
	camera.look_at(_camera_look_target, Vector3.UP)


func _make_mat(col: Color, roughness: float = 0.85, metallic: float = 0.0, emission_col: Color = Color.BLACK, emission_energy: float = 0.0, alpha: float = 1.0, unshaded: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = roughness
	m.metallic = metallic
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission_col
		m.emission_energy_multiplier = emission_energy
	if alpha < 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = sz
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func _add_cyl(parent: Node3D, radius_top: float, radius_bottom: float, height: float, pos: Vector3, mat: Material, radial_segments: int = 10) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius_top
	mesh.bottom_radius = radius_bottom
	mesh.height = height
	mesh.radial_segments = clampi(radial_segments, 6, 12)
	mesh.rings = 1
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _add_sphere(parent: Node3D, radius: float, pos: Vector3, mat: Material, scale_v: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 10
	mesh.rings = 6
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scale_v
	parent.add_child(mi)
	return mi


func _beam_colors(color_key: String) -> Dictionary:
	match color_key:
		"cyan":
			return {"core": COL_CYAN_CORE, "glow": COL_CYAN_GLOW}
		"magenta":
			return {"core": COL_MAG_CORE, "glow": COL_MAG_GLOW}
		_:
			return {"core": COL_SUN_CORE, "glow": COL_SUN_GLOW}


func load_level(level_index: int, target_state: GameState = GameState.PLAYING) -> void:
	current_level_index = clampi(level_index, 0, LevelData.get_level_count() - 1)
	current_level_cfg = LevelData.get_level(current_level_index)
	_build_world_for_level(current_level_cfg)
	_reset_level_runtime(target_state)


func _build_world_for_level(cfg: Dictionary) -> void:
	for ch in world_root.get_children():
		ch.queue_free()
	_solid_colliders.clear()
	_mirrors.clear()
	_flowers.clear()
	_sluices.clear()
	_clouds.clear()
	_prisms.clear()
	_pickups.clear()
	_particles.clear()
	_water_mats.clear()
	_last_beam_signature = ""

	# Terrace slab and outer sandstone trim (no shadow casting on ground tiles for WebGL perf)
	var base_mat := _make_mat(COL_TERRACE_BASE, 0.9)
	var rim_mat := _make_mat(COL_TERRACE_RIM, 0.88)
	var slab := _add_box(world_root, Vector3(20.6, 0.72, 20.6), Vector3(0.0, -0.44, 0.0), base_mat)
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rim := _add_box(world_root, Vector3(20.2, 0.16, 20.2), Vector3(0.0, -0.06, 0.0), rim_mat)
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 10x10 sculpted warm sandstone tiles
	var tile_mats := [
		_make_mat(COL_TILE_A, 0.92),
		_make_mat(COL_TILE_B, 0.92),
		_make_mat(COL_TILE_C, 0.92),
	]
	for ix in range(10):
		for iz in range(10):
			var px := -9.0 + float(ix) * 2.0
			var pz := -9.0 + float(iz) * 2.0
			var idx := (ix * 3 + iz * 5) % 3
			var tile := _add_box(world_root, Vector3(1.91, 0.09, 1.91), Vector3(px, 0.0, pz), tile_mats[idx])
			tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var stone_med := _make_mat(COL_STONE_MED, 0.86)
	var stone_light := _make_mat(COL_STONE_LIGHT, 0.85)
	var stone_dark := _make_mat(COL_STONE_DARK, 0.88)

	# Sun Pillar
	var sun_origin: Vector2 = cfg["sun_origin"]
	var sun_node := Node3D.new()
	sun_node.position = Vector3(sun_origin.x, 0.0, sun_origin.y)
	world_root.add_child(sun_node)
	_add_box(sun_node, Vector3(1.4, 0.24, 1.4), Vector3(0.0, 0.14, 0.0), stone_med)
	_add_cyl(sun_node, 0.42, 0.52, 0.42, Vector3(0.0, 0.45, 0.0), stone_med, 12)
	_add_cyl(sun_node, 0.34, 0.40, 1.75, Vector3(0.0, 1.50, 0.0), stone_light, 12)
	_add_box(sun_node, Vector3(1.05, 0.26, 1.05), Vector3(0.0, 2.48, 0.0), stone_med)
	_add_box(sun_node, Vector3(0.75, 0.22, 0.75), Vector3(0.0, 2.70, 0.0), stone_light)
	var sun_orb_mat := _make_mat(COL_SUN_CORE, 0.25, 0.0, COL_SUN_GLOW, 1.35)
	_add_sphere(sun_node, 0.38, Vector3(0.0, 1.0, 0.0), sun_orb_mat)
	_add_sphere(sun_node, 0.24, Vector3(0.0, 2.90, 0.0), sun_orb_mat)
	_solid_colliders.append({"pos": sun_origin, "radius": 0.78})

	# Central Spring Fountain
	var fountain_pos: Vector2 = cfg["fountain_pos"]
	var fountain := Node3D.new()
	fountain.position = Vector3(fountain_pos.x, 0.0, fountain_pos.y)
	world_root.add_child(fountain)
	_add_cyl(fountain, 1.56, 1.66, 0.18, Vector3(0.0, 0.09, 0.0), stone_med, 24)
	_add_cyl(fountain, 1.32, 1.32, 0.14, Vector3(0.0, 0.14, 0.0), stone_dark, 24)
	var rim_ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.24
	torus.outer_radius = 1.58
	torus.rings = 12
	torus.ring_segments = 6
	rim_ring.mesh = torus
	rim_ring.material_override = stone_med
	rim_ring.position = Vector3(0.0, 0.24, 0.0)
	rim_ring.scale = Vector3(1.0, 0.65, 1.0)
	fountain.add_child(rim_ring)
	var fountain_water_mat := _make_mat(COL_WATER, 0.2, 0.0, COL_WATER_BRIGHT, 0.55)
	_water_mats.append(fountain_water_mat)
	var fw := _add_cyl(fountain, 1.30, 1.30, 0.10, Vector3(0.0, 0.22, 0.0), fountain_water_mat, 24)
	fw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_solid_colliders.append({"pos": fountain_pos, "radius": 1.45})

	_build_channels_and_sluices(cfg)
	_build_flowers(cfg)
	_build_mirrors(cfg)
	_build_prisms(cfg)
	_build_clouds(cfg)
	_build_pickups(cfg)
	_build_spirit(cfg)

	_beam_root = Node3D.new()
	_beam_root.name = "BeamRoot"
	world_root.add_child(_beam_root)

	_particle_root = Node3D.new()
	_particle_root.name = "ParticleRoot"
	world_root.add_child(_particle_root)

	var ring_mat := _make_mat(COL_SUN_GLOW, 0.3, 0.0, COL_SUN_GLOW, 0.9, 0.55, true)
	_interact_ring = _add_cyl(world_root, 1.15, 1.15, 0.03, Vector3(0, 0.07, 0), ring_mat, 24)
	_interact_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_interact_ring.visible = false

	var beacon_mat := _make_mat(COL_SUN_CORE, 0.2, 0.0, COL_SUN_GLOW, 1.3, 0.45, true)
	_hint_beacon = _add_cyl(world_root, 0.22, 0.72, 3.6, Vector3(0, 1.85, 0), beacon_mat, 18)
	_hint_beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hint_beacon.visible = false


func _add_channel_segment(parent: Node3D, a: Vector2, b: Vector2, wet_mat: Material, dry_mat: Material, is_downstream: bool) -> MeshInstance3D:
	var mid := (a + b) * 0.5
	var diff := b - a
	var length := diff.length() + 0.56
	var along_x := absf(diff.x) >= absf(diff.y)
	var curb_mat := _make_mat(COL_STONE_MED, 0.88)

	if along_x:
		_add_box(parent, Vector3(length, 0.16, 0.14), Vector3(mid.x, 0.09, mid.y - 0.34), curb_mat)
		_add_box(parent, Vector3(length, 0.16, 0.14), Vector3(mid.x, 0.09, mid.y + 0.34), curb_mat)
		_add_box(parent, Vector3(length, 0.05, 0.54), Vector3(mid.x, 0.05, mid.y), dry_mat)
		var water := _add_box(parent, Vector3(length, 0.07, 0.50), Vector3(mid.x, 0.10, mid.y), wet_mat)
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		water.visible = not is_downstream
		return water
	else:
		_add_box(parent, Vector3(0.14, 0.16, length), Vector3(mid.x - 0.34, 0.09, mid.y), curb_mat)
		_add_box(parent, Vector3(0.14, 0.16, length), Vector3(mid.x + 0.34, 0.09, mid.y), curb_mat)
		_add_box(parent, Vector3(0.54, 0.05, length), Vector3(mid.x, 0.05, mid.y), dry_mat)
		var water := _add_box(parent, Vector3(0.50, 0.07, length), Vector3(mid.x, 0.10, mid.y), wet_mat)
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		water.visible = not is_downstream
		return water


func _build_channels_and_sluices(cfg: Dictionary) -> void:
	var dry_mat := _make_mat(COL_STONE_DARK, 0.92)
	var wet_mat := _make_mat(COL_WATER, 0.22, 0.05, COL_WATER_BRIGHT, 0.42)
	_water_mats.append(wet_mat)
	var stone_dark := _make_mat(COL_STONE_DARK, 0.88)
	var wood_mat := _make_mat(COL_GATE_WOOD, 0.85)

	var branches: Array = cfg["branches"]
	var sluice_cfgs: Array = cfg["sluices"]
	for i in range(sluice_cfgs.size()):
		var branch: Dictionary = branches[i]
		for seg in branch["up"]:
			_add_channel_segment(world_root, seg[0], seg[1], wet_mat, dry_mat, false)

		var down_meshes: Array[MeshInstance3D] = []
		for seg in branch["down"]:
			down_meshes.append(_add_channel_segment(world_root, seg[0], seg[1], wet_mat, dry_mat, true))

		var scfg: Dictionary = sluice_cfgs[i]
		var pos: Vector2 = scfg["pos"]
		var axis: String = scfg["axis"]
		var gate_node := Node3D.new()
		gate_node.position = Vector3(pos.x, 0.0, pos.y)
		if axis == "x":
			gate_node.rotation_degrees.y = 90.0
		world_root.add_child(gate_node)

		_add_box(gate_node, Vector3(0.22, 0.65, 0.22), Vector3(-0.42, 0.34, 0.0), stone_dark)
		_add_box(gate_node, Vector3(0.22, 0.65, 0.22), Vector3(0.42, 0.34, 0.0), stone_dark)
		_add_box(gate_node, Vector3(1.02, 0.14, 0.24), Vector3(0.0, 0.68, 0.0), stone_dark)

		var slab := _add_box(gate_node, Vector3(0.66, 0.44, 0.12), Vector3(0.0, 0.25, 0.0), wood_mat)
		var ind_mat := _make_mat(Color("#E67E22"), 0.3, 0.0, Color("#E67E22"), 0.7)
		_add_sphere(gate_node, 0.10, Vector3(0.0, 0.82, 0.0), ind_mat)

		_sluices.append({
			"index": i,
			"pos": pos,
			"is_open": false,
			"node": gate_node,
			"slab": slab,
			"ind_mat": ind_mat,
			"down_meshes": down_meshes,
		})


func _build_flowers(cfg: Dictionary) -> void:
	var stone_med := _make_mat(COL_STONE_MED, 0.88)
	var dry_mat := _make_mat(COL_STONE_DARK, 0.92)
	var wet_mat := _make_mat(COL_WATER, 0.22, 0.05, COL_WATER_BRIGHT, 0.45)
	_water_mats.append(wet_mat)

	var flower_cfgs: Array = cfg["flowers"]
	for i in range(flower_cfgs.size()):
		var fcfg: Dictionary = flower_cfgs[i]
		var pos: Vector2 = fcfg["pos"]
		var req_color: String = fcfg.get("req_color", "gold")
		var f_root := Node3D.new()
		f_root.position = Vector3(pos.x, 0.0, pos.y)
		world_root.add_child(f_root)

		var f_rim := TorusMesh.new()
		f_rim.inner_radius = 0.84
		f_rim.outer_radius = 1.08
		f_rim.rings = 12
		f_rim.ring_segments = 6
		var f_rim_mi := MeshInstance3D.new()
		f_rim_mi.mesh = f_rim
		f_rim_mi.material_override = stone_med
		f_rim_mi.position = Vector3(0.0, 0.16, 0.0)
		f_rim_mi.scale = Vector3(1.0, 0.65, 1.0)
		f_rim_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f_root.add_child(f_rim_mi)

		# Subtle color-coded crystal collar for prism levels
		if req_color != "gold":
			var req_cols := _beam_colors(req_color)
			var collar_mat := _make_mat(req_cols["glow"], 0.25, 0.0, req_cols["glow"], 0.75)
			var c_ring := TorusMesh.new()
			c_ring.inner_radius = 1.04
			c_ring.outer_radius = 1.16
			c_ring.rings = 12
			c_ring.ring_segments = 6
			var c_mi := MeshInstance3D.new()
			c_mi.mesh = c_ring
			c_mi.material_override = collar_mat
			c_mi.position = Vector3(0.0, 0.11, 0.0)
			c_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			f_root.add_child(c_mi)

		_add_cyl(f_root, 0.92, 0.92, 0.08, Vector3(0.0, 0.08, 0.0), dry_mat, 20)
		var basin_water := _add_cyl(f_root, 0.88, 0.88, 0.08, Vector3(0.0, 0.14, 0.0), wet_mat, 20)
		basin_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		basin_water.visible = false

		# Withered violet crystal bud
		var withered_group := Node3D.new()
		f_root.add_child(withered_group)
		var w_stem_mat := _make_mat(COL_WITHERED_STEM, 0.85)
		var w_bud_mat := _make_mat(COL_WITHERED, 0.72)
		_add_cyl(withered_group, 0.09, 0.13, 0.34, Vector3(0.0, 0.35, 0.0), w_stem_mat, 8)
		_add_cyl(withered_group, 0.06, 0.30, 0.42, Vector3(0.0, 0.90, 0.0), w_bud_mat, 6)
		_add_cyl(withered_group, 0.30, 0.18, 0.36, Vector3(0.0, 0.54, 0.0), w_bud_mat, 6)

		# Bloomed emerald + magenta crystal lotus
		var bloomed_group := Node3D.new()
		bloomed_group.visible = false
		bloomed_group.scale = Vector3.ONE * 0.1
		f_root.add_child(bloomed_group)

		var leaf_mat := _make_mat(COL_BLOOM_LEAF, 0.55, 0.0, COL_BLOOM_LEAF, 0.18)
		var petal_a_mat := _make_mat(COL_BLOOM_PETAL_A, 0.22, 0.05, COL_BLOOM_PETAL_A, 0.68)
		var petal_b_mat := _make_mat(COL_BLOOM_PETAL_B, 0.20, 0.05, COL_BLOOM_PETAL_B, 0.82)
		var core_mat := _make_mat(Color("#FFF0FA"), 0.15, 0.0, Color("#FF9FF3"), 1.25)

		for k in range(6):
			var ang := float(k) * TAU / 6.0
			var leaf_pivot := Node3D.new()
			leaf_pivot.rotation.y = ang
			bloomed_group.add_child(leaf_pivot)
			var leaf_mi := _add_box(leaf_pivot, Vector3(0.32, 0.07, 0.66), Vector3(0.0, 0.32, 0.48), leaf_mat, Vector3(-10.0, 0.0, 0.0))
			leaf_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		for k in range(8):
			var ang := float(k) * TAU / 8.0
			var p_pivot := Node3D.new()
			p_pivot.rotation.y = ang
			bloomed_group.add_child(p_pivot)
			var pa := _add_cyl(p_pivot, 0.03, 0.22, 0.64, Vector3(0.0, 0.58, 0.30), petal_a_mat, 6)
			pa.rotation_degrees.x = 34.0
			pa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		for k in range(6):
			var ang := float(k) * TAU / 6.0 + 0.25
			var p_pivot := Node3D.new()
			p_pivot.rotation.y = ang
			bloomed_group.add_child(p_pivot)
			var pb := _add_cyl(p_pivot, 0.02, 0.18, 0.56, Vector3(0.0, 0.68, 0.16), petal_b_mat, 6)
			pb.rotation_degrees.x = 18.0
			pb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var core_mi := _add_sphere(bloomed_group, 0.22, Vector3(0.0, 0.70, 0.0), core_mat)
		core_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		_solid_colliders.append({"pos": pos, "radius": 0.82})
		_flowers.append({
			"index": i,
			"pos": pos,
			"req_color": req_color,
			"terminal": bool(fcfg.get("terminal", false)),
			"has_light": false,
			"has_water": false,
			"is_bloomed": false,
			"reward_claimed": false,
			"node": f_root,
			"basin_water": basin_water,
			"withered_group": withered_group,
			"bloomed_group": bloomed_group,
		})


func _build_mirrors(cfg: Dictionary) -> void:
	var stone_med := _make_mat(COL_STONE_MED, 0.88)
	var stone_dark := _make_mat(COL_STONE_DARK, 0.88)

	var mirror_cfgs: Array = cfg["mirrors"]
	for i in range(mirror_cfgs.size()):
		var mcfg: Dictionary = mirror_cfgs[i]
		var pos: Vector2 = mcfg["pos"]
		var pedestal := Node3D.new()
		pedestal.position = Vector3(pos.x, 0.0, pos.y)
		world_root.add_child(pedestal)

		_add_box(pedestal, Vector3(1.36, 0.24, 1.36), Vector3(0.0, 0.14, 0.0), stone_med)
		_add_cyl(pedestal, 0.54, 0.62, 0.24, Vector3(0.0, 0.34, 0.0), stone_dark, 16)

		var rotor := Node3D.new()
		rotor.position = Vector3(0.0, 0.45, 0.0)
		pedestal.add_child(rotor)

		var mirror_face := Node3D.new()
		mirror_face.rotation_degrees.y = -45.0
		rotor.add_child(mirror_face)

		_add_box(mirror_face, Vector3(1.16, 1.18, 0.20), Vector3(0.0, 0.59, -0.09), stone_med)
		_add_box(mirror_face, Vector3(1.24, 0.12, 0.28), Vector3(0.0, 1.20, -0.05), stone_dark)
		_add_box(mirror_face, Vector3(1.24, 0.12, 0.28), Vector3(0.0, 0.04, -0.05), stone_dark)

		var glass_mat := _make_mat(COL_MIRROR_GLASS, 0.14, 0.25, COL_MIRROR_GLASS, 0.12)
		_add_box(mirror_face, Vector3(0.96, 0.98, 0.07), Vector3(0.0, 0.59, 0.04), glass_mat)

		_solid_colliders.append({"pos": pos, "radius": 0.80})
		_mirrors.append({
			"index": i,
			"pos": pos,
			"init_rot": int(mcfg["init_rot"]),
			"solved_rot": int(mcfg["solved_rot"]),
			"rot_idx": int(mcfg["init_rot"]),
			"is_animating": false,
			"node": pedestal,
			"rotor": rotor,
			"glass_mat": glass_mat,
		})


func _build_prisms(cfg: Dictionary) -> void:
	var stone_dark := _make_mat(COL_STONE_DARK, 0.86)
	var prism_cfgs: Array = cfg.get("prisms", [])
	for i in range(prism_cfgs.size()):
		var pcfg: Dictionary = prism_cfgs[i]
		var pos: Vector2 = pcfg["pos"]
		var out_color: String = pcfg["out_color"]
		var cols := _beam_colors(out_color)

		var p_node := Node3D.new()
		p_node.position = Vector3(pos.x, 0.0, pos.y)
		if String(pcfg.get("axis", "z")) == "x":
			p_node.rotation_degrees.y = 90.0
		world_root.add_child(p_node)

		_add_box(p_node, Vector3(1.4, 0.18, 0.55), Vector3(0.0, 0.10, 0.0), stone_dark)
		_add_box(p_node, Vector3(0.22, 1.55, 0.26), Vector3(-0.56, 0.88, 0.0), stone_dark)
		_add_box(p_node, Vector3(0.22, 1.55, 0.26), Vector3(0.56, 0.88, 0.0), stone_dark)
		_add_box(p_node, Vector3(1.38, 0.18, 0.28), Vector3(0.0, 1.66, 0.0), stone_dark)

		var crystal_mat := _make_mat(cols["glow"], 0.12, 0.1, cols["glow"], 0.95, 0.62, true)
		var pane := _add_box(p_node, Vector3(0.88, 1.26, 0.16), Vector3(0.0, 0.95, 0.0), crystal_mat)
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var gem := _add_cyl(p_node, 0.02, 0.24, 0.42, Vector3(0.0, 1.96, 0.0), _make_mat(cols["core"], 0.15, 0.0, cols["glow"], 1.2))
		gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		_prisms.append({
			"index": i,
			"pos": pos,
			"out_color": out_color,
			"crystal_mat": crystal_mat,
			"node": p_node,
		})


func _build_clouds(cfg: Dictionary) -> void:
	var cloud_cfgs: Array = cfg.get("clouds", [])
	var puff_mat := _make_mat(Color("#D8DEE9"), 0.92, 0.0, Color("#B0BCCB"), 0.08, 0.94)
	var shadow_mat := _make_mat(Color("#4E4237"), 1.0, 0.0, Color.BLACK, 0.0, 0.42, true)

	for i in range(cloud_cfgs.size()):
		var ccfg: Dictionary = cloud_cfgs[i]
		var start_p: Vector2 = ccfg["start"]
		var end_p: Vector2 = ccfg["end"]
		var rad: float = float(ccfg["radius"])

		var c_node := Node3D.new()
		c_node.position = Vector3(start_p.x, 0.0, start_p.y)
		world_root.add_child(c_node)

		var body := Node3D.new()
		body.position = Vector3(0.0, 2.75, 0.0)
		c_node.add_child(body)
		var puff1 := _add_sphere(body, 0.92, Vector3(0.0, 0.15, 0.0), puff_mat, Vector3(1.25, 0.72, 1.0))
		puff1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var puff2 := _add_sphere(body, 0.70, Vector3(-0.78, -0.02, 0.15), puff_mat, Vector3(1.0, 0.72, 0.95))
		puff2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var puff3 := _add_sphere(body, 0.72, Vector3(0.76, 0.0, -0.10), puff_mat, Vector3(1.05, 0.72, 0.95))
		puff3.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var sh := _add_cyl(c_node, rad, rad, 0.03, Vector3(0.0, 0.09, 0.0), shadow_mat, 24)
		sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		_clouds.append({
			"index": i,
			"start": start_p,
			"end": end_p,
			"pos": start_p,
			"radius": rad,
			"speed": float(ccfg["speed"]),
			"phase": float(ccfg.get("phase", 0.0)),
			"node": c_node,
		})


func _build_pickups(cfg: Dictionary) -> void:
	var pickup_cfgs: Array = cfg.get("pickups", [])
	for i in range(pickup_cfgs.size()):
		var pcfg: Dictionary = pickup_cfgs[i]
		var pos: Vector2 = pcfg["pos"]

		var p_node := Node3D.new()
		p_node.position = Vector3(pos.x, 0.0, pos.y)
		world_root.add_child(p_node)

		var orb_mat := _make_mat(COL_SUN_CORE, 0.15, 0.1, COL_SUN_GLOW, 1.35)
		var ring_mat := _make_mat(COL_WATER_BRIGHT, 0.2, 0.0, COL_WATER_BRIGHT, 0.95, 0.65, true)
		var orb := _add_cyl(p_node, 0.02, 0.34, 0.56, Vector3(0.0, 1.05, 0.0), orb_mat, 6)
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var orb_b := _add_cyl(p_node, 0.34, 0.02, 0.32, Vector3(0.0, 0.62, 0.0), orb_mat, 6)
		orb_b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var base_ring := _add_cyl(p_node, 0.58, 0.58, 0.03, Vector3(0.0, 0.08, 0.0), ring_mat, 20)
		base_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		_pickups.append({
			"index": i,
			"pos": pos,
			"collected": false,
			"bonus_time": float(pcfg.get("bonus_time", 15.0)),
			"speed_boost": float(pcfg.get("speed_boost", 8.0)),
			"bonus_score": int(pcfg.get("bonus_score", 50)),
			"node": p_node,
		})


func _build_spirit(cfg: Dictionary) -> void:
	var start_xz: Vector2 = cfg["spirit_start"]
	_spirit_node = Node3D.new()
	_spirit_node.position = Vector3(start_xz.x, SPIRIT_Y, start_xz.y)
	world_root.add_child(_spirit_node)

	var body_mat := _make_mat(COL_SPIRIT_CORE, 0.18, 0.0, COL_SPIRIT_GLOW, 0.95, 0.92)
	var halo_mat := _make_mat(COL_SPIRIT_GLOW, 0.2, 0.0, COL_SPIRIT_GLOW, 0.75, 0.34, true)
	var ground_mat := _make_mat(COL_SPIRIT_GLOW, 0.3, 0.0, COL_SPIRIT_GLOW, 0.85, 0.42, true)

	_add_cyl(_spirit_node, 0.30, 0.12, 0.66, Vector3(0.0, 0.18, 0.0), body_mat, 16)
	_add_sphere(_spirit_node, 0.31, Vector3(0.0, 0.50, 0.0), body_mat)
	_add_sphere(_spirit_node, 0.14, Vector3(0.0, 0.82, -0.06), body_mat)
	var halo := _add_sphere(_spirit_node, 0.48, Vector3(0.0, 0.36, 0.0), halo_mat)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_spirit_aura = _add_cyl(_spirit_node, 0.78, 0.78, 0.02, Vector3(0.0, -SPIRIT_Y + 0.07, 0.0), ground_mat, 20)
	_spirit_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _make_pill_style(bg: Color = COL_HUD_BG, border: Color = COL_HUD_BORDER, radius: int = 16) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	sb.shadow_color = Color(0.24, 0.18, 0.12, 0.15)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 2)
	return sb


func _make_pill_button(text: String, icon_type: String, min_w: float = 132.0) -> Dictionary:
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(min_w, 42)
	btn.add_theme_stylebox_override("normal", _make_pill_style(COL_HUD_BG, COL_HUD_BORDER, 16))
	btn.add_theme_stylebox_override("hover", _make_pill_style(COL_HUD_BG.lightened(0.04), COL_HUD_BORDER.darkened(0.15), 16))
	btn.add_theme_stylebox_override("pressed", _make_pill_style(COL_TILE_B, COL_HUD_BORDER.darkened(0.25), 16))

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 6)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn.add_child(hbox)

	var icon := HudIcon.new(icon_type, Vector2(20, 20))
	hbox.add_child(icon)

	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", COL_HUD_TEXT)
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(lbl)

	return {"button": btn, "icon": icon, "label": lbl}


func _make_action_button(text: String, bg: Color, border: Color, callback: Callable, min_w: float = 172.0) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(min_w, 44)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_stylebox_override("normal", _make_pill_style(bg, border, 14))
	btn.add_theme_stylebox_override("hover", _make_pill_style(bg.lightened(0.08), border, 14))
	btn.add_theme_stylebox_override("pressed", _make_pill_style(bg.darkened(0.10), border, 14))
	btn.pressed.connect(callback)
	return btn


func _build_hud() -> void:
	for ch in hud_layer.get_children():
		ch.queue_free()
	_flower_indicators.clear()
	_floating_texts.clear()

	_hud_root = Control.new()
	_hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(_hud_root)

	_float_layer = Control.new()
	_float_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_float_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_float_layer)

	# Top-Left Stats + Flower Indicators
	var top_left := VBoxContainer.new()
	top_left.position = Vector2(20, 14)
	top_left.add_theme_constant_override("separation", 7)
	_hud_root.add_child(top_left)

	var stats_row := HBoxContainer.new()
	stats_row.add_theme_constant_override("separation", 8)
	top_left.add_child(stats_row)

	var timer_res := _make_stat_pill("hourglass", "Süre: 90 sn")
	_timer_panel = timer_res["panel"]
	_timer_label = timer_res["label"]
	stats_row.add_child(_timer_panel)

	var score_res := _make_stat_pill("crystal", "Puan: 0")
	_score_label = score_res["label"]
	stats_row.add_child(score_res["panel"])

	var bloom_res := _make_stat_pill("lotus", "Çiçek: 0/3")
	_bloom_label = bloom_res["label"]
	stats_row.add_child(bloom_res["panel"])

	var moves_panel := PanelContainer.new()
	moves_panel.add_theme_stylebox_override("panel", _make_pill_style(COL_HUD_BG, COL_HUD_BORDER, 16))
	_moves_label = Label.new()
	_moves_label.text = "Hamle: 0"
	_moves_label.add_theme_color_override("font_color", COL_HUD_TEXT)
	_moves_label.add_theme_font_size_override("font_size", 15)
	moves_panel.add_child(_moves_label)
	stats_row.add_child(moves_panel)

	var ind_row := HBoxContainer.new()
	ind_row.add_theme_constant_override("separation", 7)
	top_left.add_child(ind_row)

	for i in range(3):
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_pill_style(COL_HUD_BG, COL_HUD_BORDER, 12))
		ind_row.add_child(card)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		card.add_child(vb)

		var title := Label.new()
		title.text = "Çiçek %d" % (i + 1)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_color_override("font_color", COL_HUD_TEXT)
		title.add_theme_font_size_override("font_size", 12)
		vb.add_child(title)

		var hb := HBoxContainer.new()
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 4)
		vb.add_child(hb)

		var sun_ic := HudIcon.new("sun", Vector2(19, 19), false)
		var plus := Label.new()
		plus.text = "+"
		plus.add_theme_color_override("font_color", COL_HUD_SUBTEXT)
		plus.add_theme_font_size_override("font_size", 13)
		var drop_ic := HudIcon.new("drop", Vector2(19, 19), false)

		hb.add_child(sun_ic)
		hb.add_child(plus)
		hb.add_child(drop_ic)

		_flower_indicators.append({"sun": sun_ic, "drop": drop_ic})

	# Level badge + active combo / boost pills under indicators
	var badge_row := HBoxContainer.new()
	badge_row.add_theme_constant_override("separation", 8)
	top_left.add_child(badge_row)

	var lvl_panel := PanelContainer.new()
	lvl_panel.add_theme_stylebox_override("panel", _make_pill_style(Color("#EFE2C6"), COL_HUD_BORDER, 11))
	_level_badge_label = Label.new()
	_level_badge_label.text = "Bölüm 1: Güneş Terası"
	_level_badge_label.add_theme_color_override("font_color", COL_HUD_TEXT)
	_level_badge_label.add_theme_font_size_override("font_size", 13)
	lvl_panel.add_child(_level_badge_label)
	badge_row.add_child(lvl_panel)

	_combo_badge = PanelContainer.new()
	_combo_badge.add_theme_stylebox_override("panel", _make_pill_style(Color("#FFE8A3"), Color("#C98A1A"), 11))
	_combo_label = Label.new()
	_combo_label.text = "KOMBO x2"
	_combo_label.add_theme_color_override("font_color", Color("#7A4B00"))
	_combo_label.add_theme_font_size_override("font_size", 13)
	_combo_badge.add_child(_combo_label)
	_combo_badge.visible = false
	badge_row.add_child(_combo_badge)

	_boost_badge = PanelContainer.new()
	_boost_badge.add_theme_stylebox_override("panel", _make_pill_style(Color("#CCF8F4"), Color("#1F9489"), 11))
	var boost_lbl := Label.new()
	boost_lbl.text = "HIZ ARTIŞI!"
	boost_lbl.add_theme_color_override("font_color", Color("#0E5D56"))
	boost_lbl.add_theme_font_size_override("font_size", 13)
	_boost_badge.add_child(boost_lbl)
	_boost_badge.visible = false
	badge_row.add_child(_boost_badge)

	# Top-Right Controls
	var top_right := HBoxContainer.new()
	top_right.anchor_left = 1.0
	top_right.anchor_right = 1.0
	top_right.offset_left = -520
	top_right.offset_right = -20
	top_right.offset_top = 14
	top_right.offset_bottom = 62
	top_right.alignment = BoxContainer.ALIGNMENT_END
	top_right.add_theme_constant_override("separation", 8)
	_hud_root.add_child(top_right)

	var sound_res := _make_pill_button("Ses Açık", "speaker", 122.0)
	var sound_btn: Button = sound_res["button"]
	_sound_btn_icon = sound_res["icon"]
	_sound_btn_label = sound_res["label"]
	sound_btn.pressed.connect(_on_toggle_mute_pressed)
	top_right.add_child(sound_btn)

	var vol_panel := PanelContainer.new()
	vol_panel.custom_minimum_size = Vector2(146, 42)
	vol_panel.add_theme_stylebox_override("panel", _make_pill_style(COL_HUD_BG, COL_HUD_BORDER, 16))
	top_right.add_child(vol_panel)

	var vol_vb := VBoxContainer.new()
	vol_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vol_vb.add_theme_constant_override("separation", 2)
	vol_panel.add_child(vol_vb)

	var vol_lbl := Label.new()
	vol_lbl.text = "Ses Düzeyi"
	vol_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vol_lbl.add_theme_color_override("font_color", COL_HUD_TEXT)
	vol_lbl.add_theme_font_size_override("font_size", 11)
	vol_vb.add_child(vol_lbl)

	_volume_slider = HSlider.new()
	_volume_slider.min_value = 0.0
	_volume_slider.max_value = 100.0
	_volume_slider.step = 1.0
	_volume_slider.value = AudioManager.get_volume_percent()
	_volume_slider.custom_minimum_size = Vector2(118, 16)
	_volume_slider.focus_mode = Control.FOCUS_NONE
	var slider_bg := StyleBoxFlat.new()
	slider_bg.bg_color = Color("#D8C5A5")
	slider_bg.border_color = COL_HUD_BORDER
	slider_bg.set_border_width_all(1)
	slider_bg.set_corner_radius_all(5)
	slider_bg.content_margin_top = 4
	slider_bg.content_margin_bottom = 4
	var slider_fill := StyleBoxFlat.new()
	slider_fill.bg_color = COL_WATER
	slider_fill.set_corner_radius_all(5)
	slider_fill.content_margin_top = 4
	slider_fill.content_margin_bottom = 4
	_volume_slider.add_theme_stylebox_override("slider", slider_bg)
	_volume_slider.add_theme_stylebox_override("grabber_area", slider_fill)
	_volume_slider.add_theme_stylebox_override("grabber_area_highlight", slider_fill)
	_volume_slider.value_changed.connect(_on_volume_changed)
	vol_vb.add_child(_volume_slider)

	var restart_res := _make_pill_button("Sıfırla (R)", "restart", 128.0)
	var restart_btn: Button = restart_res["button"]
	restart_btn.pressed.connect(_on_restart_pressed)
	top_right.add_child(restart_btn)

	var pause_btn := Button.new()
	pause_btn.text = "Duraklat"
	pause_btn.focus_mode = Control.FOCUS_NONE
	pause_btn.custom_minimum_size = Vector2(86, 42)
	pause_btn.add_theme_color_override("font_color", COL_HUD_TEXT)
	pause_btn.add_theme_color_override("font_hover_color", COL_HUD_TEXT)
	pause_btn.add_theme_font_size_override("font_size", 14)
	pause_btn.add_theme_stylebox_override("normal", _make_pill_style(COL_HUD_BG, COL_HUD_BORDER, 16))
	pause_btn.add_theme_stylebox_override("hover", _make_pill_style(COL_HUD_BG.lightened(0.04), COL_HUD_BORDER.darkened(0.15), 16))
	pause_btn.pressed.connect(_on_pause_pressed)
	top_right.add_child(pause_btn)

	# Level 1 Tutorial Banner (bottom-left above hints, never overlapping terrace)
	_tutorial_panel = PanelContainer.new()
	_tutorial_panel.anchor_left = 0.5
	_tutorial_panel.anchor_right = 0.5
	_tutorial_panel.anchor_top = 1.0
	_tutorial_panel.anchor_bottom = 1.0
	_tutorial_panel.offset_left = -250
	_tutorial_panel.offset_right = 250
	_tutorial_panel.offset_top = -98
	_tutorial_panel.offset_bottom = -60
	_tutorial_panel.add_theme_stylebox_override("panel", _make_pill_style(Color("#F2FAFF"), Color("#3B9EB0"), 14))
	_tutorial_label = Label.new()
	_tutorial_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tutorial_label.add_theme_color_override("font_color", Color("#1D5663"))
	_tutorial_label.add_theme_font_size_override("font_size", 14)
	_tutorial_panel.add_child(_tutorial_label)
	_tutorial_panel.visible = false
	_hud_root.add_child(_tutorial_panel)

	# Bottom Key Hints
	var bottom_hints := HBoxContainer.new()
	bottom_hints.anchor_left = 0.5
	bottom_hints.anchor_right = 0.5
	bottom_hints.anchor_top = 1.0
	bottom_hints.anchor_bottom = 1.0
	bottom_hints.offset_left = -460
	bottom_hints.offset_right = 460
	bottom_hints.offset_top = -50
	bottom_hints.offset_bottom = -12
	bottom_hints.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_hints.add_theme_constant_override("separation", 10)
	_hud_root.add_child(bottom_hints)

	for hint_text in ["WASD / Ok: Hareket", "E: Ayna", "Space: Savak", "H: İpucu", "R: Sıfırla", "Esc/P: Duraklat"]:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", _make_pill_style(COL_HUD_BG, COL_HUD_BORDER, 12))
		bottom_hints.add_child(p)
		var l := Label.new()
		l.text = hint_text
		l.add_theme_color_override("font_color", COL_HUD_TEXT)
		l.add_theme_font_size_override("font_size", 13)
		p.add_child(l)

	# Warning Toast
	_warning_panel = PanelContainer.new()
	_warning_panel.anchor_left = 0.5
	_warning_panel.anchor_right = 0.5
	_warning_panel.anchor_top = 1.0
	_warning_panel.anchor_bottom = 1.0
	_warning_panel.offset_left = -195
	_warning_panel.offset_right = 195
	_warning_panel.offset_top = -142
	_warning_panel.offset_bottom = -104
	_warning_panel.add_theme_stylebox_override("panel", _make_pill_style(Color("#FFF2DE"), Color("#C96B4A"), 14))
	_warning_panel.visible = false
	_hud_root.add_child(_warning_panel)

	_warning_label = Label.new()
	_warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warning_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_warning_label.add_theme_color_override("font_color", Color("#8C2E1B"))
	_warning_label.add_theme_font_size_override("font_size", 14)
	_warning_panel.add_child(_warning_label)

	_build_title_overlay()
	_build_pause_overlay()
	_build_result_overlay()


func _build_title_overlay() -> void:
	_title_overlay = ColorRect.new()
	_title_overlay.color = Color(0.18, 0.14, 0.10, 0.42)
	_title_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_root.add_child(_title_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(760, 440)
	card.add_theme_stylebox_override("panel", _make_pill_style(COL_HUD_BG, COL_HUD_BORDER, 24))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var title := Label.new()
	title.text = "Lumen Garden — Işık Bahçesi"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", COL_HUD_TEXT)
	title.add_theme_font_size_override("font_size", 28)
	vb.add_child(title)

	var sub := Label.new()
	sub.text = "Aynaları (E) döndür, su savaklarını (Space) aç, çiy kürelerini topla ve 3 kristal çiçeği aynı anda canlandır!"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_color_override("font_color", COL_HUD_SUBTEXT)
	sub.add_theme_font_size_override("font_size", 15)
	vb.add_child(sub)

	_level_cards_box = HBoxContainer.new()
	_level_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_level_cards_box.add_theme_constant_override("separation", 14)
	vb.add_child(_level_cards_box)

	_refresh_level_cards()

	var exit_lbl := "Çıkış (Portal)" if OS.has_feature("web") else "Çıkış"
	vb.add_child(_make_action_button(exit_lbl, Color("#C96B5E"), Color("#99463B"), _on_quit_pressed, 220.0))


func _refresh_level_cards() -> void:
	if _level_cards_box == null:
		return
	for ch in _level_cards_box.get_children():
		ch.queue_free()

	for i in range(LevelData.get_level_count()):
		var lcfg := LevelData.get_level(i)
		var unlocked := save_manager.is_level_unlocked(i)
		var stars := save_manager.best_stars[i]
		var best_sc := save_manager.best_scores[i]

		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(224, 210)
		var bg := Color("#FFF8EA") if unlocked else Color("#E5DBC8")
		var border := Color("#2EC4B6") if (unlocked and i == current_level_index) else COL_HUD_BORDER
		card.add_theme_stylebox_override("panel", _make_pill_style(bg, border, 16))
		_level_cards_box.add_child(card)

		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 8)
		card.add_child(vb)

		var name_lbl := Label.new()
		name_lbl.text = String(lcfg["name"])
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.add_theme_color_override("font_color", COL_HUD_TEXT if unlocked else COL_HUD_SUBTEXT)
		name_lbl.add_theme_font_size_override("font_size", 15)
		vb.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = String(lcfg["subtitle"])
		desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_color_override("font_color", COL_HUD_SUBTEXT)
		desc_lbl.add_theme_font_size_override("font_size", 12)
		vb.add_child(desc_lbl)

		var star_row := HBoxContainer.new()
		star_row.alignment = BoxContainer.ALIGNMENT_CENTER
		star_row.add_theme_constant_override("separation", 6)
		vb.add_child(star_row)
		for s in range(3):
			star_row.add_child(HudIcon.new("star", Vector2(22, 22), s < stars))

		var rec_lbl := Label.new()
		rec_lbl.text = ("En İyi: %d puan" % best_sc) if unlocked else "Önceki bölümde ≥1 yıldız"
		rec_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rec_lbl.add_theme_color_override("font_color", COL_HUD_SUBTEXT)
		rec_lbl.add_theme_font_size_override("font_size", 12)
		vb.add_child(rec_lbl)

		var idx := i
		var btn_txt := "Başla" if unlocked else "Kilitli"
		var btn_col := Color("#2EC4B6") if unlocked else Color("#A59884")
		var btn_bdr := Color("#1E8E83") if unlocked else Color("#807462")
		var play_btn := _make_action_button(btn_txt, btn_col, btn_bdr, func() -> void: _on_select_level_pressed(idx), 150.0)
		play_btn.disabled = not unlocked
		vb.add_child(play_btn)


func _build_pause_overlay() -> void:
	_pause_overlay = ColorRect.new()
	_pause_overlay.color = Color(0.18, 0.14, 0.10, 0.42)
	_pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.visible = false
	_hud_root.add_child(_pause_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(420, 315)
	card.add_theme_stylebox_override("panel", _make_pill_style(COL_HUD_BG, COL_HUD_BORDER, 22))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var title := Label.new()
	title.text = "Duraklatıldı"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", COL_HUD_TEXT)
	title.add_theme_font_size_override("font_size", 26)
	vb.add_child(title)

	vb.add_child(_make_action_button("Devam Et (Esc)", Color("#2EC4B6"), Color("#1E8E83"), _on_resume_pressed, 240.0))
	vb.add_child(_make_action_button("Bölümü Sıfırla (R)", Color("#E6A23C"), Color("#B87D14"), _on_restart_pressed, 240.0))
	vb.add_child(_make_action_button("Ana Menü", Color("#8E7B64"), Color("#6B5A47"), _on_main_menu_pressed, 240.0))
	var exit_lbl := "Çıkış (Portal)" if OS.has_feature("web") else "Çıkış"
	vb.add_child(_make_action_button(exit_lbl, Color("#C96B5E"), Color("#99463B"), _on_quit_pressed, 240.0))


func _build_result_overlay() -> void:
	_result_overlay = ColorRect.new()
	_result_overlay.color = Color(0.18, 0.14, 0.10, 0.42)
	_result_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_overlay.visible = false
	_hud_root.add_child(_result_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(560, 320)
	card.add_theme_stylebox_override("panel", _make_pill_style(COL_HUD_BG, COL_HUD_BORDER, 24))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	_result_title_label = Label.new()
	_result_title_label.text = "Sonuç"
	_result_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_title_label.add_theme_color_override("font_color", COL_HUD_TEXT)
	_result_title_label.add_theme_font_size_override("font_size", 26)
	vb.add_child(_result_title_label)

	var star_row := HBoxContainer.new()
	star_row.alignment = BoxContainer.ALIGNMENT_CENTER
	star_row.add_theme_constant_override("separation", 12)
	vb.add_child(star_row)
	_result_star_icons.clear()
	for _s in range(3):
		var si := HudIcon.new("star", Vector2(44, 44), false)
		star_row.add_child(si)
		_result_star_icons.append(si)

	_result_record_label = Label.new()
	_result_record_label.text = ""
	_result_record_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_record_label.add_theme_color_override("font_color", Color("#C97D0E"))
	_result_record_label.add_theme_font_size_override("font_size", 15)
	vb.add_child(_result_record_label)

	_result_body_label = Label.new()
	_result_body_label.text = ""
	_result_body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_body_label.add_theme_color_override("font_color", COL_HUD_SUBTEXT)
	_result_body_label.add_theme_font_size_override("font_size", 15)
	vb.add_child(_result_body_label)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	vb.add_child(btn_row)

	_result_next_btn = _make_action_button("Sonraki Bölüm", Color("#2EC4B6"), Color("#1E8E83"), _on_next_level_pressed, 165.0)
	btn_row.add_child(_result_next_btn)
	btn_row.add_child(_make_action_button("Tekrar", Color("#E6A23C"), Color("#B87D14"), _on_restart_pressed, 130.0))
	btn_row.add_child(_make_action_button("Menü", Color("#8E7B64"), Color("#6B5A47"), _on_main_menu_pressed, 120.0))


func _make_stat_pill(icon_type: String, initial_text: String) -> Dictionary:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _make_pill_style(COL_HUD_BG, COL_HUD_BORDER, 16))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	panel.add_child(hb)
	hb.add_child(HudIcon.new(icon_type, Vector2(20, 20)))
	var lbl := Label.new()
	lbl.text = initial_text
	lbl.add_theme_color_override("font_color", COL_HUD_TEXT)
	lbl.add_theme_font_size_override("font_size", 15)
	hb.add_child(lbl)
	return {"panel": panel, "label": lbl}


func _on_select_level_pressed(level_idx: int) -> void:
	if not save_manager.is_level_unlocked(level_idx):
		return
	AudioManager.play_ui_click()
	start_level(level_idx)


func _on_next_level_pressed() -> void:
	AudioManager.play_ui_click()
	var next_idx := mini(LevelData.get_level_count() - 1, current_level_index + 1)
	start_level(next_idx)


func _on_restart_pressed() -> void:
	AudioManager.play_ui_click()
	restart_game()


func _on_pause_pressed() -> void:
	if game_state == GameState.PLAYING:
		AudioManager.play_ui_click()
		pause_game()
	elif game_state == GameState.PAUSED:
		AudioManager.play_ui_click()
		resume_game()


func _on_resume_pressed() -> void:
	AudioManager.play_ui_click()
	resume_game()


const GITHUB_REPO_URL := "https://mertincircioglu.github.io/godot-3d-arcade/"


func _on_main_menu_pressed() -> void:
	AudioManager.play_ui_click()
	AudioManager.stop_all_on_restart()
	_refresh_level_cards()
	load_level(current_level_index, GameState.TITLE)


func _on_quit_pressed() -> void:
	AudioManager.play_ui_click()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.location.href = '%s';" % GITHUB_REPO_URL)
	else:
		get_tree().quit(0)


func _on_toggle_mute_pressed() -> void:
	AudioManager.set_muted(not AudioManager.is_muted())
	AudioManager.play_ui_click()
	_refresh_sound_button()


func _on_volume_changed(val: float) -> void:
	AudioManager.set_volume_percent(val)


func _refresh_sound_button() -> void:
	var muted := AudioManager.is_muted()
	if _sound_btn_icon is HudIcon:
		(_sound_btn_icon as HudIcon).set_icon_type("speaker_muted" if muted else "speaker")
	if _sound_btn_label != null:
		_sound_btn_label.text = "Ses Kapalı" if muted else "Ses Açık"


func start_game() -> void:
	start_level(current_level_index)


func start_level(level_idx: int) -> void:
	AudioManager.stop_all_on_restart()
	load_level(level_idx, GameState.PLAYING)
	AudioManager.start_glide_loop()


func restart_game() -> void:
	AudioManager.stop_all_on_restart()
	_reset_level_runtime(GameState.PLAYING)
	AudioManager.start_glide_loop()


func pause_game() -> void:
	if game_state != GameState.PLAYING:
		return
	game_state = GameState.PAUSED
	AudioManager.stop_glide_loop()
	_pause_overlay.visible = true


func resume_game() -> void:
	if game_state != GameState.PAUSED:
		return
	game_state = GameState.PLAYING
	_pause_overlay.visible = false
	AudioManager.start_glide_loop()


func _reset_level_runtime(target_state: GameState) -> void:
	game_state = target_state
	time_remaining = float(current_level_cfg["duration"])
	score = 0
	time_bonus_awarded = 0
	move_count = 0
	hint_used = false
	earned_stars = 0
	is_new_record_run = false
	combo_count = 0
	combo_timer = 0.0
	speed_boost_timer = 0.0
	shake_timer = 0.0
	_was_cloud_blocking = false
	_lit_prism_count = 0
	_tutorial_rotated_once = false
	_tutorial_sluiced_once = false

	spirit_xz = current_level_cfg["spirit_start"]
	is_moving_now = false
	_warning_timer = 0.0
	if _warning_panel != null:
		_warning_panel.visible = false
	if _hint_beacon != null:
		_hint_beacon.visible = false

	for ft in _floating_texts:
		var lbl: Control = ft["node"]
		if is_instance_valid(lbl):
			lbl.queue_free()
	_floating_texts.clear()

	for m in _mirrors:
		m["rot_idx"] = int(m["init_rot"])
		m["is_animating"] = false
		(m["rotor"] as Node3D).rotation_degrees.y = -90.0 * float(m["rot_idx"])

	for s in _sluices:
		s["is_open"] = false
		(s["slab"] as Node3D).position.y = 0.25
		var im: StandardMaterial3D = s["ind_mat"]
		im.albedo_color = Color("#E67E22")
		im.emission = Color("#E67E22")
		for mesh_i in s["down_meshes"]:
			(mesh_i as MeshInstance3D).visible = false

	for f in _flowers:
		f["has_light"] = false
		f["has_water"] = false
		f["is_bloomed"] = false
		f["reward_claimed"] = false
		(f["basin_water"] as MeshInstance3D).visible = false
		(f["withered_group"] as Node3D).visible = true
		(f["bloomed_group"] as Node3D).visible = false
		(f["bloomed_group"] as Node3D).scale = Vector3.ONE * 0.1

	for p in _pickups:
		p["collected"] = false
		(p["node"] as Node3D).visible = true

	for c in _clouds:
		c["phase"] = 0.0
		var sp: Vector2 = c["start"]
		c["pos"] = sp
		(c["node"] as Node3D).position = Vector3(sp.x, 0.0, sp.y)

	_spirit_node.position = Vector3(spirit_xz.x, SPIRIT_Y, spirit_xz.y)
	_title_overlay.visible = (game_state == GameState.TITLE)
	_pause_overlay.visible = (game_state == GameState.PAUSED)
	_result_overlay.visible = false

	_recompute_puzzle_and_visuals(false)
	_update_hud()


func _process(delta: float) -> void:
	if is_screenshot_mode:
		return

	bob_time += delta
	_animate_ambience(delta)
	_update_particles(delta)
	_update_floating_texts(delta)
	_update_camera_shake(delta)

	if _warning_timer > 0.0:
		_warning_timer -= delta
		if _warning_timer <= 0.0 and _warning_panel != null:
			_warning_panel.visible = false

	if Input.is_action_just_pressed("pause_game"):
		if game_state == GameState.PLAYING:
			AudioManager.play_ui_click()
			pause_game()
			return
		elif game_state == GameState.PAUSED:
			AudioManager.play_ui_click()
			resume_game()
			return

	if game_state != GameState.PLAYING:
		return

	if Input.is_action_just_pressed("quick_restart"):
		AudioManager.play_ui_click()
		restart_game()
		return

	if Input.is_action_just_pressed("use_hint"):
		use_hint()

	var input_vec := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	)
	var rotate_pressed := Input.is_action_just_pressed("rotate_mirror")
	var sluice_pressed := Input.is_action_just_pressed("toggle_sluice")

	step_gameplay(delta, input_vec, rotate_pressed, sluice_pressed)


func step_gameplay(delta: float, move_input: Vector2, rotate_pressed: bool = false, sluice_pressed: bool = false) -> void:
	if game_state != GameState.PLAYING:
		return

	time_remaining = maxf(0.0, time_remaining - delta)

	if combo_timer > 0.0:
		combo_timer = maxf(0.0, combo_timer - delta)
		if combo_timer <= 0.0:
			combo_count = 0

	if speed_boost_timer > 0.0:
		speed_boost_timer = maxf(0.0, speed_boost_timer - delta)

	# Update moving clouds (Level 2)
	if not _clouds.is_empty():
		var cloud_moved := false
		for c in _clouds:
			c["phase"] = float(c["phase"]) + delta * float(c["speed"])
			var t := 0.5 - 0.5 * cos(float(c["phase"]))
			var new_pos: Vector2 = (c["start"] as Vector2).lerp(c["end"] as Vector2, t)
			c["pos"] = new_pos
			(c["node"] as Node3D).position = Vector3(new_pos.x, 0.0, new_pos.y)
			cloud_moved = true
		if cloud_moved:
			_recompute_puzzle_and_visuals(true)

	# Spirit movement
	var speed := SPIRIT_BASE_SPEED * (SPIRIT_BOOST_MULT if speed_boost_timer > 0.0 else 1.0)
	if move_input.length_squared() > 0.001:
		var screen_dir := move_input.normalized()
		var cam_forward := -camera.global_transform.basis.z
		var fwd_xz := Vector2(cam_forward.x, cam_forward.z).normalized()
		var right_xz := Vector2(-fwd_xz.y, fwd_xz.x).normalized()
		var world_dir := (right_xz * screen_dir.x + (-fwd_xz) * screen_dir.y).normalized()
		spirit_xz += world_dir * speed * delta
		spirit_xz = _resolve_spirit_collision(spirit_xz)
		spirit_facing_angle = atan2(world_dir.x, world_dir.y)
		is_moving_now = true
	else:
		is_moving_now = false

	_spirit_node.position.x = spirit_xz.x
	_spirit_node.position.z = spirit_xz.y
	_spirit_node.rotation.y = spirit_facing_angle
	AudioManager.update_glide_movement(is_moving_now, delta, time_remaining <= 10.0)
	_update_interact_ring()
	_check_pickups()

	if rotate_pressed:
		try_rotate_nearest_mirror()
	if sluice_pressed:
		try_toggle_nearest_sluice()

	_check_end_conditions()
	_update_hud()


func _check_pickups() -> void:
	for p in _pickups:
		if bool(p["collected"]):
			continue
		var p_pos: Vector2 = p["pos"]
		if spirit_xz.distance_to(p_pos) <= PICKUP_RANGE:
			p["collected"] = true
			(p["node"] as Node3D).visible = false
			var b_time: float = float(p["bonus_time"])
			var b_score: int = int(p["bonus_score"])
			time_remaining += b_time
			speed_boost_timer = maxf(speed_boost_timer, float(p["speed_boost"]))
			score += b_score
			AudioManager.play_pickup_bonus()
			_trigger_shake(0.10, 0.16)
			_spawn_burst(Vector3(p_pos.x, 1.0, p_pos.y), COL_SUN_GLOW, 10)
			_spawn_floating_text(Vector3(p_pos.x, 1.4, p_pos.y), "+%d sn & HIZ! (+%d)" % [int(b_time), b_score], Color("#167E75"))


func use_hint() -> String:
	if game_state != GameState.PLAYING:
		return ""
	hint_used = true
	AudioManager.play_hint_chime()

	# Find first misaligned mirror
	for m in _mirrors:
		if int(m["rot_idx"]) != int(m["solved_rot"]):
			var mp: Vector2 = m["pos"]
			_hint_beacon.position = Vector3(mp.x, 1.85, mp.y)
			_hint_beacon.visible = true
			var msg := "İpucu: Ayna %d'i döndür (E)" % (int(m["index"]) + 1)
			_show_warning(msg)
			return msg

	# Otherwise find first closed sluice
	for s in _sluices:
		if not bool(s["is_open"]):
			var sp: Vector2 = s["pos"]
			_hint_beacon.position = Vector3(sp.x, 1.85, sp.y)
			_hint_beacon.visible = true
			var msg := "İpucu: Savak %d'i aç (Space)" % (int(s["index"]) + 1)
			_show_warning(msg)
			return msg

	var done_msg := "Tüm aynalar ve savaklar hazır!"
	_show_warning(done_msg)
	return done_msg


func _resolve_spirit_collision(pos: Vector2) -> Vector2:
	var p := Vector2(clampf(pos.x, -SPIRIT_CLAMP, SPIRIT_CLAMP), clampf(pos.y, -SPIRIT_CLAMP, SPIRIT_CLAMP))
	for _pass in range(4):
		var pushed := false
		for col in _solid_colliders:
			var center: Vector2 = col["pos"]
			var min_dist: float = float(col["radius"]) + SPIRIT_RADIUS
			var diff := p - center
			var dist := diff.length()
			if dist < min_dist:
				if dist < 0.0001:
					diff = Vector2(0.0, 1.0)
					dist = 1.0
				p = center + (diff / dist) * min_dist
				p.x = clampf(p.x, -SPIRIT_CLAMP, SPIRIT_CLAMP)
				p.y = clampf(p.y, -SPIRIT_CLAMP, SPIRIT_CLAMP)
				pushed = true
		if not pushed:
			break
	return p


func _update_interact_ring() -> void:
	if _interact_ring == null:
		return
	var m := _find_nearest_in_range(_mirrors)
	if not m.is_empty():
		var p: Vector2 = m["pos"]
		_interact_ring.position = Vector3(p.x, 0.07, p.y)
		_interact_ring.visible = true
		return
	var s := _find_nearest_in_range(_sluices)
	if not s.is_empty():
		var p: Vector2 = s["pos"]
		_interact_ring.position = Vector3(p.x, 0.07, p.y)
		_interact_ring.visible = true
		return
	_interact_ring.visible = false


func _find_nearest_in_range(items: Array[Dictionary]) -> Dictionary:
	var best: Dictionary = {}
	var best_dist := INTERACT_RANGE + 0.0001
	for item in items:
		var d := spirit_xz.distance_to(item["pos"])
		if d <= INTERACT_RANGE and d < best_dist:
			best_dist = d
			best = item
	return best


func try_rotate_nearest_mirror(instant: bool = false) -> bool:
	if game_state != GameState.PLAYING:
		return false
	var target := _find_nearest_in_range(_mirrors)
	if target.is_empty():
		_show_warning("Yakında ayna yok!")
		AudioManager.play_invalid_warning()
		return false
	if target["is_animating"] and not instant:
		return false

	target["rot_idx"] = (int(target["rot_idx"]) + 1) % 4
	move_count += 1
	_tutorial_rotated_once = true
	if _hint_beacon != null:
		_hint_beacon.visible = false
	var rotor: Node3D = target["rotor"]
	var target_deg := -90.0 * float(target["rot_idx"])
	AudioManager.play_mirror_rotate()

	if instant or not is_inside_tree():
		rotor.rotation_degrees.y = target_deg
		target["is_animating"] = false
	else:
		target["is_animating"] = true
		var start_deg := rotor.rotation_degrees.y
		var tw := create_tween()
		tw.tween_method(func(v: float) -> void: rotor.rotation_degrees.y = v, start_deg, start_deg - 90.0, MIRROR_TURN_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func() -> void:
			rotor.rotation_degrees.y = target_deg
			target["is_animating"] = false
		)

	_recompute_puzzle_and_visuals(true)
	return true


func try_toggle_nearest_sluice(instant: bool = false) -> bool:
	if game_state != GameState.PLAYING:
		return false
	var target := _find_nearest_in_range(_sluices)
	if target.is_empty():
		_show_warning("Yakında su savağı yok!")
		AudioManager.play_invalid_warning()
		return false

	var new_open := not bool(target["is_open"])
	target["is_open"] = new_open
	move_count += 1
	_tutorial_sluiced_once = true
	if _hint_beacon != null:
		_hint_beacon.visible = false
	AudioManager.play_sluice_toggle(new_open)

	var slab: Node3D = target["slab"]
	var target_y := 0.56 if new_open else 0.25
	if instant or not is_inside_tree():
		slab.position.y = target_y
	else:
		var tw := create_tween()
		tw.tween_property(slab, "position:y", target_y, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var im: StandardMaterial3D = target["ind_mat"]
	var col := COL_WATER_BRIGHT if new_open else Color("#E67E22")
	im.albedo_color = col
	im.emission = col

	for mesh_i in target["down_meshes"]:
		(mesh_i as MeshInstance3D).visible = new_open

	_recompute_puzzle_and_visuals(true)
	return true


func _mirror_normal(rot_idx: int) -> Vector2:
	var n := Vector2(-1.0, 1.0).normalized()
	match rot_idx % 4:
		1:
			n = Vector2(-1.0, -1.0).normalized()
		2:
			n = Vector2(1.0, -1.0).normalized()
		3:
			n = Vector2(1.0, 1.0).normalized()
	return n


func _recompute_puzzle_and_visuals(play_sfx: bool) -> void:
	for f in _flowers:
		f["has_light"] = false
	for m in _mirrors:
		(m["glass_mat"] as StandardMaterial3D).emission_energy_multiplier = 0.12

	_beam_segments.clear()

	var cur_pos: Vector2 = current_level_cfg["sun_origin"]
	var cur_dir: Vector2 = (current_level_cfg["sun_dir"] as Vector2).normalized()
	var cur_color: String = "gold"
	var hit_mirror_indices: Array[int] = []
	var cloud_blocked_now := false
	var lit_prisms_now := 0

	for _bounce in range(10):
		var best_t := INF
		var hit_mirror_idx := -1

		for m in _mirrors:
			var m_pos: Vector2 = m["pos"]
			var to_m := m_pos - cur_pos
			var proj := to_m.dot(cur_dir)
			if proj <= 0.25:
				continue
			var perp := absf(to_m.x * (-cur_dir.y) + to_m.y * cur_dir.x)
			if perp <= 0.35 and proj < best_t:
				best_t = proj
				hit_mirror_idx = int(m["index"])

		var end_pos: Vector2
		var hit_terminal_flower := false
		if hit_mirror_idx >= 0:
			end_pos = _mirrors[hit_mirror_idx]["pos"]
		else:
			var term_t := INF
			var term_pos := Vector2.ZERO
			for f in _flowers:
				if not bool(f["terminal"]):
					continue
				var fp: Vector2 = f["pos"]
				var to_f := fp - cur_pos
				var proj_f := to_f.dot(cur_dir)
				var perp_f := absf(to_f.x * (-cur_dir.y) + to_f.y * cur_dir.x)
				if proj_f > 0.25 and perp_f <= 0.45 and proj_f < term_t:
					term_t = proj_f
					term_pos = fp
					hit_terminal_flower = true
			if hit_terminal_flower:
				end_pos = term_pos
			else:
				var tx := INF
				var ty := INF
				if absf(cur_dir.x) > 0.01:
					tx = ((9.8 if cur_dir.x > 0.0 else -9.8) - cur_pos.x) / cur_dir.x
				if absf(cur_dir.y) > 0.01:
					ty = ((9.8 if cur_dir.y > 0.0 else -9.8) - cur_pos.y) / cur_dir.y
				var edge_t := minf(tx, ty)
				end_pos = cur_pos + cur_dir * maxf(0.1, edge_t)

		var seg_len := cur_pos.distance_to(end_pos)

		# Check moving cloud shadow intersection (Level 2)
		var blocked_by_cloud := false
		for c in _clouds:
			var c_pos: Vector2 = c["pos"]
			var c_rad: float = float(c["radius"])
			var to_c := c_pos - cur_pos
			var proj := to_c.dot(cur_dir)
			var perp := absf(to_c.x * (-cur_dir.y) + to_c.y * cur_dir.x)
			if perp < c_rad:
				var half_chord := sqrt(maxf(0.0, c_rad * c_rad - perp * perp))
				var hit_t := proj - half_chord
				if hit_t > 0.15 and hit_t < seg_len:
					seg_len = hit_t
					end_pos = cur_pos + cur_dir * seg_len
					blocked_by_cloud = true
					cloud_blocked_now = true

		# Check prisms along this segment (Level 3)
		var prisms_on_seg: Array[Dictionary] = []
		for pr in _prisms:
			var pr_pos: Vector2 = pr["pos"]
			var to_p := pr_pos - cur_pos
			var proj := to_p.dot(cur_dir)
			var perp := absf(to_p.x * (-cur_dir.y) + to_p.y * cur_dir.x)
			if proj > 0.15 and proj < seg_len - 0.15 and perp <= 0.48:
				prisms_on_seg.append({"proj": proj, "pos": pr_pos, "out_color": String(pr["out_color"])})
		prisms_on_seg.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["proj"]) < float(b["proj"]))

		# Emit sub-segments split by any prisms
		var sub_start := cur_pos
		var sub_color := cur_color
		var sub_segments: Array[Dictionary] = []
		for pr_hit in prisms_on_seg:
			var pr_pos: Vector2 = pr_hit["pos"]
			sub_segments.append({"from": sub_start, "to": pr_pos, "color": sub_color})
			sub_start = pr_pos
			sub_color = String(pr_hit["out_color"])
			lit_prisms_now += 1
		sub_segments.append({"from": sub_start, "to": end_pos, "color": sub_color})

		for sseg in sub_segments:
			_beam_segments.append(sseg)
			var sa: Vector2 = sseg["from"]
			var sb: Vector2 = sseg["to"]
			var scol: String = sseg["color"]
			var slen := sa.distance_to(sb)
			for f in _flowers:
				var fp: Vector2 = f["pos"]
				var to_f := fp - sa
				var proj := to_f.dot(cur_dir)
				if proj >= -0.05 and proj <= slen + 0.12:
					var perp := absf(to_f.x * (-cur_dir.y) + to_f.y * cur_dir.x)
					if perp <= 0.45 and scol == String(f["req_color"]):
						f["has_light"] = true

		cur_color = sub_color

		if blocked_by_cloud or hit_terminal_flower or hit_mirror_idx < 0 or hit_mirror_idx in hit_mirror_indices:
			break

		hit_mirror_indices.append(hit_mirror_idx)
		var mirror: Dictionary = _mirrors[hit_mirror_idx]
		var normal := _mirror_normal(int(mirror["rot_idx"]))
		if cur_dir.dot(normal) < -0.1:
			(mirror["glass_mat"] as StandardMaterial3D).emission_energy_multiplier = 0.65
			cur_pos = mirror["pos"]
			cur_dir = (cur_dir - 2.0 * cur_dir.dot(normal) * normal).normalized()
		else:
			break

	if play_sfx:
		if cloud_blocked_now and not _was_cloud_blocking:
			AudioManager.play_cloud_block()
		if lit_prisms_now > _lit_prism_count:
			AudioManager.play_prism_filter()
	_was_cloud_blocking = cloud_blocked_now
	_lit_prism_count = lit_prisms_now

	_rebuild_beam_meshes()

	# Water connectivity & flower bloom evaluation
	var any_new_bloom := false
	var triggered_combo := false
	for i in range(_flowers.size()):
		var s_open: bool = bool(_sluices[i]["is_open"])
		var f: Dictionary = _flowers[i]
		f["has_water"] = s_open
		(f["basin_water"] as MeshInstance3D).visible = s_open

		var should_bloom: bool = bool(f["has_light"]) and bool(f["has_water"])
		var was_bloomed: bool = bool(f["is_bloomed"])
		f["is_bloomed"] = should_bloom

		var w_grp: Node3D = f["withered_group"]
		var b_grp: Node3D = f["bloomed_group"]
		w_grp.visible = not should_bloom
		b_grp.visible = should_bloom

		if should_bloom and not was_bloomed:
			any_new_bloom = true
			var fpos: Vector2 = f["pos"]
			if not bool(f["reward_claimed"]):
				f["reward_claimed"] = true
				combo_count = (combo_count + 1) if combo_timer > 0.0 else 1
				combo_timer = COMBO_WINDOW
				var pts := 100 * combo_count
				score += pts
				if combo_count >= 2:
					triggered_combo = true
					_spawn_floating_text(Vector3(fpos.x, 1.55, fpos.y), "+%d  KOMBO x%d!" % [pts, combo_count], Color("#B85A00"))
				else:
					_spawn_floating_text(Vector3(fpos.x, 1.45, fpos.y), "+%d" % pts, Color("#8E24AA"))
			_trigger_shake(0.11, 0.18)
			_spawn_burst(Vector3(fpos.x, 0.9, fpos.y), COL_BLOOM_PETAL_A, 12)
			if is_inside_tree() and not is_screenshot_mode:
				b_grp.scale = Vector3.ONE * 0.25
				var tw := create_tween()
				tw.tween_property(b_grp, "scale", Vector3.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			else:
				b_grp.scale = Vector3.ONE
		elif should_bloom:
			b_grp.scale = Vector3.ONE

	if any_new_bloom and play_sfx:
		if triggered_combo:
			AudioManager.play_combo_chime()
		else:
			AudioManager.play_flower_bloom()


func _beam_signature(segs: Array[Dictionary]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for seg in segs:
		var a: Vector2 = seg["from"]
		var b: Vector2 = seg["to"]
		parts.append("%d,%d->%d,%d:%s" % [roundi(a.x * 50.0), roundi(a.y * 50.0), roundi(b.x * 50.0), roundi(b.y * 50.0), String(seg.get("color", "gold"))])
	return "|".join(parts)


func _get_cached_beam_mats(color_key: String) -> Array[StandardMaterial3D]:
	if _shared_beam_mats.has(color_key):
		return _shared_beam_mats[color_key]
	var cols := _beam_colors(color_key)
	var core_mat := _make_mat(cols["core"], 0.1, 0.0, cols["core"], 1.5, 1.0, true)
	var halo_mat := _make_mat(cols["glow"], 0.1, 0.0, cols["glow"], 1.0, 0.62, true)
	var pair: Array[StandardMaterial3D] = [core_mat, halo_mat]
	_shared_beam_mats[color_key] = pair
	_beam_materials.append(core_mat)
	_beam_materials.append(halo_mat)
	return pair


func _rebuild_beam_meshes() -> void:
	var sig := _beam_signature(_beam_segments)
	if sig == _last_beam_signature and _beam_root.get_child_count() > 0:
		return
	_last_beam_signature = sig

	for ch in _beam_root.get_children():
		ch.queue_free()

	for seg in _beam_segments:
		var a: Vector2 = seg["from"]
		var b: Vector2 = seg["to"]
		var mid := (a + b) * 0.5
		var diff := b - a
		var length := diff.length()
		if length < 0.05:
			continue
		var angle := atan2(diff.x, diff.y)
		var pair := _get_cached_beam_mats(String(seg.get("color", "gold")))

		var seg_root := Node3D.new()
		seg_root.position = Vector3(mid.x, 1.0, mid.y)
		seg_root.rotation.y = angle
		_beam_root.add_child(seg_root)

		var b_core := _add_box(seg_root, Vector3(0.18, 0.16, length), Vector3.ZERO, pair[0])
		b_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var b_halo := _add_box(seg_root, Vector3(0.42, 0.28, length), Vector3.ZERO, pair[1])
		b_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _calculate_stars() -> int:
	var par_moves: int = int(current_level_cfg["par_moves"])
	var star3_time: float = float(current_level_cfg["star3_time"])
	var star2_time: float = float(current_level_cfg["star2_time"])

	var stars := 1
	if time_remaining >= star2_time or move_count <= par_moves + 6:
		stars = 2
	if time_remaining >= star3_time and move_count <= par_moves and not hint_used:
		stars = 3
	if hint_used and stars > 2:
		stars = 2
	return stars


func _check_end_conditions() -> void:
	if game_state != GameState.PLAYING:
		return

	var bloomed := get_bloomed_count()

	# Loss / tie rule checked FIRST: if timer <= 0 even on same frame as 3rd bloom -> LOST
	if time_remaining <= 0.0:
		time_remaining = 0.0
		game_state = GameState.LOST
		earned_stars = 0
		is_moving_now = false
		_interact_ring.visible = false
		AudioManager.play_loss()
		_show_result_modal(false)
		return

	if bloomed == _flowers.size():
		time_bonus_awarded = int(time_remaining) * 5
		score += time_bonus_awarded
		earned_stars = _calculate_stars()
		is_new_record_run = save_manager.record_level_win(current_level_index, earned_stars, score)
		game_state = GameState.WON
		is_moving_now = false
		_interact_ring.visible = false
		_trigger_shake(0.16, 0.25)
		AudioManager.play_win()
		if earned_stars >= 1:
			AudioManager.play_star_earn()
		_show_result_modal(true)


func _show_result_modal(won: bool) -> void:
	for i in range(_result_star_icons.size()):
		(_result_star_icons[i] as HudIcon).set_active(won and i < earned_stars)

	var best_sc := save_manager.best_scores[current_level_index]
	if won:
		_result_title_label.text = "%s Tamamlandı!" % String(current_level_cfg["name"])
		_result_record_label.text = "YENİ REKOR! (%d puan)" % score if is_new_record_run else ("En İyi Skor: %d puan" % best_sc)
		var hint_note := " (İpucu kullanıldı: maks 2★)" if hint_used else ""
		_result_body_label.text = "3/3 kristal çiçek aynı anda açtı!\nHamle: %d  |  Süre Bonusu: +%d  |  Toplam: %d puan%s" % [move_count, time_bonus_awarded, score, hint_note]
		_result_next_btn.visible = (current_level_index + 1 < LevelData.get_level_count())
	else:
		_result_title_label.text = "Alacakaranlık Çöktü! Kaybettin"
		_result_record_label.text = "En İyi Skor: %d puan" % best_sc
		_result_body_label.text = "Süre doldu (Canlanan Çiçek: %d/3, Hamle: %d).\nToplam Puan: %d" % [get_bloomed_count(), move_count, score]
		_result_next_btn.visible = false

	_result_overlay.visible = true


func _show_warning(msg: String) -> void:
	_last_warning_text = msg
	_warning_timer = 1.8
	if _warning_label != null and _warning_panel != null:
		_warning_label.text = msg
		_warning_panel.visible = true


func _trigger_shake(strength: float, duration: float) -> void:
	if is_screenshot_mode:
		return
	shake_strength = maxf(shake_strength, strength)
	shake_timer = maxf(shake_timer, duration)


func _update_camera_shake(delta: float) -> void:
	if camera == null:
		return
	if shake_timer > 0.0:
		shake_timer = maxf(0.0, shake_timer - delta)
		var offset := Vector3(
			randf_range(-shake_strength, shake_strength),
			randf_range(-shake_strength, shake_strength),
			0.0
		)
		camera.position = _camera_base_pos + offset
	else:
		camera.position = _camera_base_pos


func _spawn_burst(origin: Vector3, col: Color, count: int) -> void:
	if _particle_root == null:
		return
	if _shared_particle_mesh == null:
		_shared_particle_mesh = BoxMesh.new()
		_shared_particle_mesh.size = Vector3(0.16, 0.16, 0.16)
	var col_key := col.to_html(false)
	var mat: StandardMaterial3D
	if _shared_particle_mats.has(col_key):
		mat = _shared_particle_mats[col_key]
	else:
		mat = _make_mat(col, 0.2, 0.0, col, 1.3, 0.95, true)
		_shared_particle_mats[col_key] = mat
	for i in range(count):
		var ang := float(i) * TAU / float(count) + randf_range(-0.2, 0.2)
		var spd := randf_range(1.6, 3.2)
		var mi := MeshInstance3D.new()
		mi.mesh = _shared_particle_mesh
		mi.material_override = mat
		mi.position = origin
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_particle_root.add_child(mi)
		_particles.append({
			"node": mi,
			"vel": Vector3(cos(ang) * spd, randf_range(2.2, 3.8), sin(ang) * spd),
			"life": 0.55,
			"max_life": 0.55,
		})


func _update_particles(delta: float) -> void:
	var idx := _particles.size() - 1
	while idx >= 0:
		var p: Dictionary = _particles[idx]
		p["life"] = float(p["life"]) - delta
		var mi: MeshInstance3D = p["node"]
		if float(p["life"]) <= 0.0 or not is_instance_valid(mi):
			if is_instance_valid(mi):
				mi.queue_free()
			_particles.remove_at(idx)
		else:
			var vel: Vector3 = p["vel"]
			vel.y -= 6.5 * delta
			p["vel"] = vel
			mi.position += vel * delta
			mi.rotation_degrees += Vector3(180.0, 240.0, 120.0) * delta
			var ratio := clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
			mi.scale = Vector3.ONE * ratio
		idx -= 1


func _spawn_floating_text(world_pos: Vector3, text: String, col: Color, sticky: bool = false) -> void:
	if _float_layer == null or camera == null:
		return
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", _make_pill_style(Color("#FFF7DF"), col, 12))
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_font_size_override("font_size", 16)
	pill.add_child(lbl)
	_float_layer.add_child(pill)

	var screen_pos := camera.unproject_position(world_pos)
	pill.position = screen_pos - Vector2(60, 20)

	_floating_texts.append({
		"node": pill,
		"life": 1.35,
		"max_life": 1.35,
		"sticky": sticky,
	})


func _update_floating_texts(delta: float) -> void:
	var idx := _floating_texts.size() - 1
	while idx >= 0:
		var ft: Dictionary = _floating_texts[idx]
		if bool(ft["sticky"]):
			idx -= 1
			continue
		ft["life"] = float(ft["life"]) - delta
		var ctrl: Control = ft["node"]
		if float(ft["life"]) <= 0.0 or not is_instance_valid(ctrl):
			if is_instance_valid(ctrl):
				ctrl.queue_free()
			_floating_texts.remove_at(idx)
		else:
			ctrl.position.y -= 36.0 * delta
			ctrl.modulate.a = clampf(float(ft["life"]) / 0.5, 0.0, 1.0)
		idx -= 1


func _animate_ambience(delta: float) -> void:
	if _spirit_node != null:
		_spirit_node.position.y = SPIRIT_Y + sin(bob_time * 3.1) * 0.07
		if _spirit_aura != null:
			_spirit_aura.position.y = -_spirit_node.position.y + 0.07

	for p in _pickups:
		if not bool(p["collected"]):
			var pn: Node3D = p["node"]
			pn.rotation.y += delta * 1.8

	var pulse := 1.0 + 0.14 * sin(bob_time * 5.0)
	for i in range(0, _beam_materials.size(), 2):
		_beam_materials[i].emission_energy_multiplier = 1.45 * pulse
		if i + 1 < _beam_materials.size():
			_beam_materials[i + 1].emission_energy_multiplier = 0.95 * pulse

	for wm in _water_mats:
		wm.emission_energy_multiplier = 0.38 + 0.10 * sin(bob_time * 3.5)

	if _hint_beacon != null and _hint_beacon.visible:
		var s := 0.9 + 0.18 * sin(bob_time * 6.0)
		_hint_beacon.scale = Vector3(s, 1.0, s)

	# Last 10s urgent timer pulse
	if _timer_panel != null and game_state == GameState.PLAYING and time_remaining <= 10.0:
		_timer_panel.add_theme_stylebox_override("panel", _make_pill_style(COL_URGENT_BG, COL_URGENT_BORDER, 16))
		var sc := 1.0 + 0.06 * absf(sin(bob_time * 7.0))
		_timer_panel.scale = Vector2(sc, sc)
	elif _timer_panel != null:
		_timer_panel.add_theme_stylebox_override("panel", _make_pill_style(COL_HUD_BG, COL_HUD_BORDER, 16))
		_timer_panel.scale = Vector2.ONE


func _update_hud() -> void:
	if _timer_label != null:
		_timer_label.text = "Süre: %d sn" % ceili(time_remaining)
	if _score_label != null:
		_score_label.text = "Puan: %d" % score
	if _bloom_label != null:
		_bloom_label.text = "Çiçek: %d/%d" % [get_bloomed_count(), _flowers.size()]
	if _moves_label != null:
		_moves_label.text = "Hamle: %d" % move_count
	if _level_badge_label != null and current_level_cfg.has("name"):
		_level_badge_label.text = String(current_level_cfg["name"])

	if _combo_badge != null:
		_combo_badge.visible = (combo_count >= 2 and combo_timer > 0.0)
		if _combo_badge.visible:
			_combo_label.text = "KOMBO x%d" % combo_count

	if _boost_badge != null:
		_boost_badge.visible = (speed_boost_timer > 0.0)

	# Level 1 contextual tutorial hint
	if _tutorial_panel != null:
		if game_state == GameState.PLAYING and current_level_index == 0 and not is_screenshot_mode:
			_tutorial_panel.visible = true
			if not _tutorial_rotated_once:
				_tutorial_label.text = "Öğretici (1/3): Parlayan aynaya yaklaş ve E tuşuyla döndür"
			elif not _tutorial_sluiced_once:
				_tutorial_label.text = "Öğretici (2/3): Su savağına yaklaş ve Space ile suyu aç"
			else:
				_tutorial_label.text = "Öğretici (3/3): Altın çiy küresini topla (+15 sn) ve 3 çiçeği canlandır!"
		else:
			_tutorial_panel.visible = false

	for i in range(_flowers.size()):
		if i < _flower_indicators.size():
			var ind: Dictionary = _flower_indicators[i]
			var f: Dictionary = _flowers[i]
			var req_cols := _beam_colors(String(f.get("req_color", "gold")))
			var sun_ic: HudIcon = ind["sun"]
			sun_ic.set_tint(req_cols["glow"])
			sun_ic.set_active(bool(f["has_light"]))
			(ind["drop"] as HudIcon).set_active(bool(f["has_water"]))


func _run_screenshot_capture() -> void:
	var dir_path := ProjectSettings.globalize_path("res://screenshots")
	DirAccess.make_dir_recursive_absolute(dir_path)

	# Temporarily seed showcase progress for title.png (without overwriting user save)
	var real_save := save_manager
	save_manager = SaveManager.new("user://screenshot_preview_ignore.cfg")
	save_manager.unlocked_level = 2
	save_manager.best_stars = [3, 0, 0]
	save_manager.best_scores = [690, 0, 0]

	# 1. Title screen with 3-level selection cards
	_refresh_level_cards()
	load_level(0, GameState.TITLE)
	await _wait_frames(4)
	get_viewport().get_texture().get_image().save_png(dir_path.path_join("title.png"))

	# 2. Gameplay screenshot on Level 3 (Prizma Mabedi): gold -> cyan prism beam, Flower 1 & 2 bloomed, KOMBO x2 visible, Dewdrop power-up visible
	load_level(2, GameState.PLAYING)
	time_remaining = 78.0
	move_count = 6
	_mirrors[0]["rot_idx"] = 0
	(_mirrors[0]["rotor"] as Node3D).rotation_degrees.y = 0.0
	_mirrors[1]["rot_idx"] = 2
	(_mirrors[1]["rotor"] as Node3D).rotation_degrees.y = -180.0
	_sluices[0]["is_open"] = true
	(_sluices[0]["slab"] as Node3D).position.y = 0.56
	(_sluices[0]["ind_mat"] as StandardMaterial3D).albedo_color = COL_WATER_BRIGHT
	(_sluices[0]["ind_mat"] as StandardMaterial3D).emission = COL_WATER_BRIGHT
	for mesh_i in _sluices[0]["down_meshes"]:
		(mesh_i as MeshInstance3D).visible = true
	_recompute_puzzle_and_visuals(false)

	_sluices[1]["is_open"] = true
	(_sluices[1]["slab"] as Node3D).position.y = 0.56
	(_sluices[1]["ind_mat"] as StandardMaterial3D).albedo_color = COL_WATER_BRIGHT
	(_sluices[1]["ind_mat"] as StandardMaterial3D).emission = COL_WATER_BRIGHT
	for mesh_i in _sluices[1]["down_meshes"]:
		(mesh_i as MeshInstance3D).visible = true
	combo_count = 1
	combo_timer = COMBO_WINDOW
	_recompute_puzzle_and_visuals(false)

	# Keep a clean sticky floating combo popup & sparkle burst on Flower 2
	for ft in _floating_texts:
		if is_instance_valid(ft["node"]):
			(ft["node"] as Control).queue_free()
	_floating_texts.clear()
	var f2_pos: Vector2 = _flowers[1]["pos"]
	_spawn_floating_text(Vector3(f2_pos.x, 1.85, f2_pos.y), "+200  KOMBO x2!", Color("#B85A00"), true)
	_spawn_burst(Vector3(f2_pos.x, 1.1, f2_pos.y), COL_BLOOM_PETAL_A, 10)
	spirit_xz = Vector2(-3.2, 2.8)
	_spirit_node.position = Vector3(spirit_xz.x, SPIRIT_Y, spirit_xz.y)
	_update_hud()
	await _wait_frames(4)
	get_viewport().get_texture().get_image().save_png(dir_path.path_join("gameplay.png"))

	# 3. Result screen (3 stars + new record + Next Level button)
	load_level(0, GameState.PLAYING)
	for m in _mirrors:
		m["rot_idx"] = int(m["solved_rot"])
		(m["rotor"] as Node3D).rotation_degrees.y = -90.0 * float(m["rot_idx"])
	for s in _sluices:
		s["is_open"] = true
		(s["slab"] as Node3D).position.y = 0.56
		for mesh_i in s["down_meshes"]:
			(mesh_i as MeshInstance3D).visible = true
	move_count = 9
	time_remaining = 54.0
	_recompute_puzzle_and_visuals(false)
	_check_end_conditions()
	_update_hud()
	await _wait_frames(4)
	get_viewport().get_texture().get_image().save_png(dir_path.path_join("result.png"))

	save_manager = real_save
	get_tree().quit(0)


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await get_tree().process_frame


# Public inspection & test helpers
func get_bloomed_count() -> int:
	var c := 0
	for f in _flowers:
		if bool(f["is_bloomed"]):
			c += 1
	return c


func get_score() -> int:
	return score


func get_time_remaining() -> float:
	return time_remaining


func get_move_count() -> int:
	return move_count


func get_combo_count() -> int:
	return combo_count


func get_earned_stars() -> int:
	return earned_stars


func get_speed_boost_timer() -> float:
	return speed_boost_timer


func get_state() -> int:
	return int(game_state)


func set_spirit_xz(xz: Vector2) -> void:
	spirit_xz = _resolve_spirit_collision(xz)
	_spirit_node.position = Vector3(spirit_xz.x, SPIRIT_Y, spirit_xz.y)


func get_spirit_position() -> Vector3:
	return _spirit_node.position


func get_mirror_rotations() -> Array[int]:
	var out: Array[int] = []
	for m in _mirrors:
		out.append(int(m["rot_idx"]))
	return out


func get_sluice_states() -> Array[bool]:
	var out: Array[bool] = []
	for s in _sluices:
		out.append(bool(s["is_open"]))
	return out


func get_flower_states() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for f in _flowers:
		out.append({
			"has_light": bool(f["has_light"]),
			"has_water": bool(f["has_water"]),
			"is_bloomed": bool(f["is_bloomed"]),
			"reward_claimed": bool(f["reward_claimed"]),
			"req_color": String(f["req_color"]),
		})
	return out


func get_beam_segments() -> Array[Dictionary]:
	return _beam_segments.duplicate(true)


func get_last_warning_text() -> String:
	return _last_warning_text
