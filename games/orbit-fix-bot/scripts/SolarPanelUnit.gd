class_name SolarPanelUnit
extends Node3D
## Represents one damaged orbital solar/hull panel with BURNING -> EXTINGUISHED -> REPAIRED states.

enum State { BURNING, EXTINGUISHED, REPAIRED }

const REPAIR_GRACE_DURATION := 8.0

static var _shared_particle_meshes: Dictionary = {}

@export var panel_index: int = 0

var state: State = State.BURNING
var repair_grace_timer: float = 0.0

var _visual_root: Node3D
var _frame_mat: StandardMaterial3D
var _cell_mat: StandardMaterial3D
var _beacon_mesh: MeshInstance3D
var _beacon_mat: StandardMaterial3D
var _crack_group: Node3D
var _fire_group: Node3D
var _flame_nodes: Array[Node3D] = []
var _spark_particles: CPUParticles3D
var _mist_particles: CPUParticles3D
var _repair_particles: CPUParticles3D
var _anim_time: float = 0.0
var _pop_tween: Tween


func _ready() -> void:
	_build_geometry()
	reset_panel()


func _build_geometry() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "PanelVisual"
	add_child(_visual_root)

	var base_mat := _make_matte_mat(Color("#283548"))
	var strut_mat := _make_matte_mat(Color("#334155"))
	var divider_mat := _make_matte_mat(Color("#1A2332"))

	# Mounting plinth & triangular side supports
	var plinth := MeshInstance3D.new()
	var plinth_box := BoxMesh.new()
	plinth_box.size = Vector3(3.3, 0.28, 2.3)
	plinth.mesh = plinth_box
	plinth.position = Vector3(0.0, 0.14, 0.0)
	plinth.material_override = base_mat
	plinth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_visual_root.add_child(plinth)

	for side_x in [-1.32, 1.32]:
		var strut := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.left_to_right = 0.25
		prism.size = Vector3(1.6, 0.82, 0.22)
		strut.mesh = prism
		strut.rotation_degrees = Vector3(0.0, 90.0, 0.0)
		strut.position = Vector3(side_x, 0.54, -0.15)
		strut.material_override = strut_mat
		strut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_visual_root.add_child(strut)

	# Tilted solar array assembly
	var tilt_pivot := Node3D.new()
	tilt_pivot.position = Vector3(0.0, 0.92, 0.05)
	tilt_pivot.rotation_degrees = Vector3(34.0, 0.0, 0.0)
	_visual_root.add_child(tilt_pivot)

	_frame_mat = _make_matte_mat(Color("#475569"))
	var frame := MeshInstance3D.new()
	var frame_box := BoxMesh.new()
	frame_box.size = Vector3(3.25, 0.22, 2.25)
	frame.mesh = frame_box
	frame.material_override = _frame_mat
	frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	tilt_pivot.add_child(frame)

	# Solar cells (6x4 clean grid)
	_cell_mat = _make_matte_mat(Color("#334155"))
	var cols := 6
	var rows := 4
	var cell_w := 0.43
	var cell_h := 0.42
	var start_x := -((cols - 1) * 0.48) * 0.5
	var start_z := -((rows - 1) * 0.47) * 0.5
	for c in cols:
		for r in rows:
			var cell := MeshInstance3D.new()
			var cell_box := BoxMesh.new()
			cell_box.size = Vector3(cell_w, 0.06, cell_h)
			cell.mesh = cell_box
			cell.position = Vector3(start_x + c * 0.48, 0.11, start_z + r * 0.47)
			cell.material_override = _cell_mat
			tilt_pivot.add_child(cell)

	# Recessed dark backing plate under cells
	var backing := MeshInstance3D.new()
	var backing_box := BoxMesh.new()
	backing_box.size = Vector3(2.96, 0.04, 1.98)
	backing.mesh = backing_box
	backing.position = Vector3(0.0, 0.1, 0.0)
	backing.material_override = divider_mat
	tilt_pivot.add_child(backing)

	# Scorched cracks visible when BURNING or EXTINGUISHED
	_crack_group = Node3D.new()
	_crack_group.position = Vector3(0.0, 0.145, 0.0)
	tilt_pivot.add_child(_crack_group)
	var crack_mat := _make_matte_mat(Color("#0F172A"))
	var crack_defs := [
		[Vector3(-0.55, 0.0, -0.1), Vector3(0.85, 0.03, 0.06), 28.0],
		[Vector3(-0.42, 0.0, 0.22), Vector3(0.55, 0.03, 0.05), -35.0],
		[Vector3(0.52, 0.0, 0.12), Vector3(0.95, 0.03, 0.06), -22.0],
		[Vector3(0.38, 0.0, -0.24), Vector3(0.6, 0.03, 0.05), 42.0],
	]
	for def: Array in crack_defs:
		var crack := MeshInstance3D.new()
		var cbox := BoxMesh.new()
		cbox.size = def[1]
		crack.mesh = cbox
		crack.position = def[0]
		crack.rotation_degrees = Vector3(0.0, def[2], 0.0)
		crack.material_override = crack_mat
		_crack_group.add_child(crack)

	# Red warning beacon on top-right edge for EXTINGUISHED damaged state
	_beacon_mat = StandardMaterial3D.new()
	_beacon_mat.albedo_color = Color("#DC2626")
	_beacon_mat.emission_enabled = true
	_beacon_mat.emission = Color("#EF4444")
	_beacon_mat.emission_energy_multiplier = 0.95
	_beacon_mat.roughness = 0.25

	_beacon_mesh = MeshInstance3D.new()
	var beacon_cyl := CylinderMesh.new()
	beacon_cyl.top_radius = 0.16
	beacon_cyl.bottom_radius = 0.23
	beacon_cyl.height = 0.40
	beacon_cyl.radial_segments = 8
	_beacon_mesh.mesh = beacon_cyl
	_beacon_mesh.position = Vector3(0.75, 0.28, -0.78)
	_beacon_mesh.material_override = _beacon_mat
	_beacon_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tilt_pivot.add_child(_beacon_mesh)

	# Layered low-poly electrical fire flames
	_fire_group = Node3D.new()
	_fire_group.position = Vector3(0.0, 1.05, 0.0)
	_visual_root.add_child(_fire_group)

	var outer_fire_mat := StandardMaterial3D.new()
	outer_fire_mat.albedo_color = Color("#EA580C")
	outer_fire_mat.emission_enabled = true
	outer_fire_mat.emission = Color("#FF6B1A")
	outer_fire_mat.emission_energy_multiplier = 0.95
	outer_fire_mat.roughness = 0.45

	var inner_fire_mat := StandardMaterial3D.new()
	inner_fire_mat.albedo_color = Color("#F59E0B")
	inner_fire_mat.emission_enabled = true
	inner_fire_mat.emission = Color("#FFB020")
	inner_fire_mat.emission_energy_multiplier = 1.05
	inner_fire_mat.roughness = 0.35

	var flame_specs := [
		[Vector3(0.0, 0.72, 0.0), 0.70, 2.05, outer_fire_mat],
		[Vector3(-0.75, 0.52, 0.16), 0.52, 1.55, outer_fire_mat],
		[Vector3(0.75, 0.55, -0.14), 0.54, 1.65, outer_fire_mat],
		[Vector3(-0.30, 0.60, -0.26), 0.42, 1.45, inner_fire_mat],
		[Vector3(0.32, 0.56, 0.22), 0.40, 1.38, inner_fire_mat],
		[Vector3(0.0, 0.78, 0.06), 0.38, 1.55, inner_fire_mat],
	]
	for spec: Array in flame_specs:
		var flame := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.02
		cone.bottom_radius = spec[1]
		cone.height = spec[2]
		cone.radial_segments = 6
		flame.mesh = cone
		flame.position = spec[0]
		flame.material_override = spec[3]
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_fire_group.add_child(flame)
		_flame_nodes.append(flame)

	# Rising electrical sparks
	_spark_particles = _create_burst_particles(
		Color("#FFB020"), 14, 0.9, 1.2, 3.2, 0.1, false
	)
	_spark_particles.one_shot = false
	_spark_particles.explosiveness = 0.15
	_spark_particles.direction = Vector3(0.0, 1.0, 0.0)
	_spark_particles.spread = 32.0
	_spark_particles.gravity = Vector3(0.0, -1.8, 0.0)
	_spark_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_spark_particles.emission_box_extents = Vector3(1.1, 0.2, 0.7)
	_spark_particles.position = Vector3(0.0, 1.25, 0.0)
	_visual_root.add_child(_spark_particles)

	# Coolant mist burst on extinguish
	_mist_particles = _create_burst_particles(
		Color("#BAE6FD"), 18, 0.65, 2.2, 4.4, 0.22, true
	)
	_mist_particles.position = Vector3(0.0, 1.15, 0.0)
	_visual_root.add_child(_mist_particles)

	# Lime-green repair sparkle burst
	_repair_particles = _create_burst_particles(
		Color("#4ADE80"), 16, 0.6, 2.0, 4.2, 0.16, true
	)
	_repair_particles.position = Vector3(0.0, 1.2, 0.0)
	_visual_root.add_child(_repair_particles)


func _create_burst_particles(
	color: Color,
	amount: int,
	lifetime: float,
	vel_min: float,
	vel_max: float,
	scale_val: float,
	one_shot_flag: bool
) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var cache_key := "%s_%.2f" % [color.to_html(false), scale_val]
	var sphere: SphereMesh
	if _shared_particle_meshes.has(cache_key):
		sphere = _shared_particle_meshes[cache_key]
	else:
		sphere = SphereMesh.new()
		sphere.radius = scale_val
		sphere.height = scale_val * 2.0
		sphere.radial_segments = 8
		sphere.rings = 6
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 1.8
		mat.roughness = 0.4
		sphere.material = mat
		_shared_particle_meshes[cache_key] = sphere

	p.mesh = sphere
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = one_shot_flag
	p.explosiveness = 0.85 if one_shot_flag else 0.1
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 65.0
	p.initial_velocity_min = vel_min
	p.initial_velocity_max = vel_max
	p.gravity = Vector3(0.0, -2.5, 0.0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	p.emitting = false
	return p


func _make_matte_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.72
	mat.metallic = 0.12
	return mat


func _process(delta: float) -> void:
	_anim_time += delta
	if state == State.BURNING:
		for i in _flame_nodes.size():
			var flame := _flame_nodes[i]
			var phase := _anim_time * 9.5 + float(i) * 1.4
			var sy := 0.88 + sin(phase) * 0.18
			var sxz := 0.94 + cos(phase * 0.8) * 0.08
			flame.scale = Vector3(sxz, sy, sxz)
	elif state == State.EXTINGUISHED and _beacon_mat != null:
		var pulse := 1.4 + sin(_anim_time * 6.0) * 1.1
		_beacon_mat.emission_energy_multiplier = pulse


func reset_panel() -> void:
	if _pop_tween != null and _pop_tween.is_valid():
		_pop_tween.kill()
	repair_grace_timer = 0.0
	_visual_root.scale = Vector3.ONE
	_mist_particles.emitting = false
	_repair_particles.emitting = false
	set_panel_state(State.BURNING)


func tick_grace(delta: float) -> void:
	if repair_grace_timer > 0.0:
		repair_grace_timer = maxf(0.0, repair_grace_timer - delta)


func is_protected_from_spread() -> bool:
	return state == State.REPAIRED and repair_grace_timer > 0.0


func set_panel_state(new_state: State) -> void:
	state = new_state
	match state:
		State.BURNING:
			_frame_mat.albedo_color = Color("#475569")
			_frame_mat.emission_enabled = false
			_cell_mat.albedo_color = Color("#2D3748")
			_cell_mat.emission_enabled = false
			_crack_group.visible = true
			_beacon_mesh.visible = false
			_fire_group.visible = true
			_spark_particles.visible = true
			_spark_particles.emitting = true
		State.EXTINGUISHED:
			_frame_mat.albedo_color = Color("#475569")
			_frame_mat.emission_enabled = false
			_cell_mat.albedo_color = Color("#263142")
			_cell_mat.emission_enabled = false
			_crack_group.visible = true
			_beacon_mesh.visible = true
			_fire_group.visible = false
			_spark_particles.emitting = false
			_spark_particles.visible = false
		State.REPAIRED:
			_frame_mat.albedo_color = Color("#4ADE80")
			_frame_mat.emission_enabled = true
			_frame_mat.emission = Color("#22C55E")
			_frame_mat.emission_energy_multiplier = 0.65
			_cell_mat.albedo_color = Color("#22C55E")
			_cell_mat.emission_enabled = true
			_cell_mat.emission = Color("#4ADE80")
			_cell_mat.emission_energy_multiplier = 0.45
			_crack_group.visible = false
			_beacon_mesh.visible = false
			_fire_group.visible = false
			_spark_particles.emitting = false
			_spark_particles.visible = false


func extinguish() -> bool:
	if state != State.BURNING:
		return false
	set_panel_state(State.EXTINGUISHED)
	_mist_particles.restart()
	_mist_particles.emitting = true
	return true


func repair() -> bool:
	if state != State.EXTINGUISHED:
		return false
	set_panel_state(State.REPAIRED)
	repair_grace_timer = REPAIR_GRACE_DURATION
	_repair_particles.restart()
	_repair_particles.emitting = true
	if _pop_tween != null and _pop_tween.is_valid():
		_pop_tween.kill()
	_pop_tween = create_tween()
	_pop_tween.tween_property(_visual_root, "scale", Vector3(1.14, 1.18, 1.14), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pop_tween.tween_property(_visual_root, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	return true
