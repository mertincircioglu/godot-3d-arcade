class_name OrbitStationArena
extends Node3D
## Builds the real 3D orbital station deck, Earth-rim backdrop, starfield, cryo-pads, cables, panels, power-ups, and meteors.

const LEVEL_PANEL_LAYOUTS := {
	1: [
		{"pos": Vector3(-5.0, 0.0, -4.3), "yaw": 24.0},
		{"pos": Vector3(-4.8, 0.0, 4.2), "yaw": 26.0},
		{"pos": Vector3(5.0, 0.0, -4.0), "yaw": -24.0},
	],
	2: [
		{"pos": Vector3(-5.2, 0.0, -4.4), "yaw": 24.0},
		{"pos": Vector3(-5.0, 0.0, 4.3), "yaw": 26.0},
		{"pos": Vector3(5.2, 0.0, -4.2), "yaw": -24.0},
		{"pos": Vector3(5.0, 0.0, 4.3), "yaw": -26.0},
	],
	3: [
		{"pos": Vector3(-5.8, 0.0, -4.6), "yaw": 24.0},
		{"pos": Vector3(-5.4, 0.0, 4.6), "yaw": 26.0},
		{"pos": Vector3(5.8, 0.0, -4.6), "yaw": -24.0},
		{"pos": Vector3(5.4, 0.0, 4.6), "yaw": -26.0},
		{"pos": Vector3(0.0, 0.0, -5.8), "yaw": 0.0},
	],
}

const LEVEL_CRYO_LAYOUTS := {
	1: [Vector3(0.0, 0.0, 0.0)],
	2: [Vector3(0.0, 0.0, 0.0)],
	3: [Vector3(-2.85, 0.0, 0.55), Vector3(2.85, 0.0, 0.55)],
}

var panels: Array[SolarPanelUnit] = []
var camera: Camera3D
var powerup: PowerUpPickup
var meteor: MeteorHazard

var _panels_container: Node3D
var _cryo_container: Node3D
var _cryo_positions: Array[Vector2] = []
var _cryo_progress_mats: Array[ShaderMaterial] = []
var _cryo_disc_mats: Array[StandardMaterial3D] = []
var _shake_strength: float = 0.0
var _shake_rng := RandomNumberGenerator.new()


func _ready() -> void:
	_shake_rng.seed = 9001
	_build_environment_and_light()
	_build_camera()
	_build_space_backdrop()
	_build_station_deck()
	_build_cables_and_pipes()

	_cryo_container = Node3D.new()
	_cryo_container.name = "CryoPads"
	add_child(_cryo_container)

	_panels_container = Node3D.new()
	_panels_container.name = "Panels"
	add_child(_panels_container)

	powerup = PowerUpPickup.new()
	powerup.name = "PowerUpPickup"
	add_child(powerup)

	meteor = MeteorHazard.new()
	meteor.name = "MeteorHazard"
	add_child(meteor)

	configure_level(1)


func _process(delta: float) -> void:
	if camera == null:
		return
	if _shake_strength > 0.001:
		camera.h_offset = _shake_rng.randf_range(-_shake_strength, _shake_strength)
		camera.v_offset = _shake_rng.randf_range(-_shake_strength, _shake_strength)
		_shake_strength = maxf(0.0, _shake_strength - delta * 2.4)
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0


func add_camera_shake(amount: float) -> void:
	_shake_strength = minf(0.45, maxf(_shake_strength, amount))


func configure_level(level_num: int) -> void:
	var clamped_lvl := clampi(level_num, 1, 3)

	# Rebuild cryo pads for this wave
	for child in _cryo_container.get_children():
		child.queue_free()
	_cryo_positions.clear()
	_cryo_progress_mats.clear()
	_cryo_disc_mats.clear()

	var pad_coords: Array = LEVEL_CRYO_LAYOUTS[clamped_lvl]
	var pad_scale := 0.84 if pad_coords.size() > 1 else 1.0
	for i in pad_coords.size():
		var pad_pos: Vector3 = pad_coords[i]
		_build_single_cryo_pad(pad_pos, pad_scale, i)
		_cryo_positions.append(Vector2(pad_pos.x, pad_pos.z))

	# Rebuild solar panels for this wave
	for child in _panels_container.get_children():
		child.queue_free()
	panels.clear()

	var panel_defs: Array = LEVEL_PANEL_LAYOUTS[clamped_lvl]
	for i in panel_defs.size():
		var def: Dictionary = panel_defs[i]
		var panel := SolarPanelUnit.new()
		panel.name = "SolarPanel_%d" % i
		panel.panel_index = i
		panel.position = def["pos"]
		panel.rotation_degrees = Vector3(0.0, float(def["yaw"]), 0.0)
		_panels_container.add_child(panel)
		panels.append(panel)

	powerup.despawn()
	meteor.cancel()


func get_cryo_pad_positions() -> Array[Vector2]:
	return _cryo_positions


func set_cryo_progress(progress: float, charging: bool, active_pad_index: int = 0) -> void:
	for i in _cryo_progress_mats.size():
		var is_this := charging and (i == active_pad_index)
		_cryo_progress_mats[i].set_shader_parameter("progress", clampf(progress, 0.0, 1.0) if is_this else 0.0)
		_cryo_progress_mats[i].set_shader_parameter("is_charging", is_this)
		_cryo_disc_mats[i].emission_energy_multiplier = 0.85 if is_this else 0.55


func _build_environment_and_light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#060A14")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#24334A")
	env.ambient_light_energy = 0.55

	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.name = "StationLight"
	sun.light_color = Color("#FFFDF7")
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.shadow_blur = 2.4
	sun.shadow_opacity = 0.62
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.rotation_degrees = Vector3(-52.0, 34.0, 0.0)
	add_child(sun)


func _build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "FixedOrthoCamera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 19.6
	camera.near = 0.5
	camera.far = 220.0
	camera.position = Vector3(0.0, 16.5, 19.2)
	add_child(camera)
	camera.look_at(Vector3(0.0, 0.25, -0.35), Vector3.UP)
	camera.current = true


func _build_space_backdrop() -> void:
	var target := Vector3(0.0, 0.25, -0.35)
	var cam_pos := Vector3(0.0, 16.5, 19.2)
	var view_fwd := (target - cam_pos).normalized()
	var view_right := view_fwd.cross(Vector3.UP).normalized()
	var view_up := view_right.cross(view_fwd).normalized()

	var star_mesh := SphereMesh.new()
	star_mesh.radius = 0.048
	star_mesh.height = 0.096
	star_mesh.radial_segments = 6
	star_mesh.rings = 4
	var star_mat := StandardMaterial3D.new()
	star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star_mat.albedo_color = Color("#CBDDF7")
	star_mesh.material = star_mat

	var rng := RandomNumberGenerator.new()
	rng.seed = 42069
	var star_count := 210
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = star_mesh
	mm.instance_count = star_count

	for i in star_count:
		var sx := rng.randf_range(-20.0, 20.0)
		var sy := rng.randf_range(-11.0, 11.5)
		var depth := rng.randf_range(105.0, 125.0)
		var pos := target + view_fwd * depth + view_right * sx + view_up * sy
		var s := rng.randf_range(0.45, 1.2)
		var xform := Transform3D(Basis.from_scale(Vector3(s, s, s)), pos)
		mm.set_instance_transform(i, xform)

	var stars := MultiMeshInstance3D.new()
	stars.name = "Starfield3D"
	stars.multimesh = mm
	stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stars)

	var earth := MeshInstance3D.new()
	earth.name = "EarthHorizon3D"
	var earth_sphere := SphereMesh.new()
	earth_sphere.radius = 42.0
	earth_sphere.height = 84.0
	earth_sphere.radial_segments = 12
	earth_sphere.rings = 8
	earth.mesh = earth_sphere
	earth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	earth.position = target + view_fwd * 72.0 + view_up * (-36.5)

	var earth_shader := Shader.new()
	earth_shader.code = """
shader_type spatial;
render_mode unshaded;

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 6.2);
	vec3 deep_ocean = vec3(0.010, 0.020, 0.052);
	vec3 atmo_glow = vec3(0.14, 0.52, 0.90);
	ALBEDO = mix(deep_ocean, atmo_glow, clamp(fres * 1.15, 0.0, 1.0));
}
"""
	var earth_mat := ShaderMaterial.new()
	earth_mat.shader = earth_shader
	earth.material_override = earth_mat
	add_child(earth)


func _build_station_deck() -> void:
	var deck_root := Node3D.new()
	deck_root.name = "StationDeck"
	add_child(deck_root)

	var base_mat := _matte(Color("#1E293B"))
	var floor_mat := _matte(Color("#253247"))
	var curb_mat := _matte(Color("#324158"))
	var groove_mat := _matte(Color("#131B29"))

	var hull := MeshInstance3D.new()
	var hull_box := BoxMesh.new()
	hull_box.size = Vector3(20.0, 1.4, 20.0)
	hull.mesh = hull_box
	hull.position = Vector3(0.0, -0.7, 0.0)
	hull.material_override = base_mat
	deck_root.add_child(hull)

	var plate := MeshInstance3D.new()
	var plate_box := BoxMesh.new()
	plate_box.size = Vector3(18.4, 0.08, 18.4)
	plate.mesh = plate_box
	plate.position = Vector3(0.0, -0.02, 0.0)
	plate.material_override = floor_mat
	deck_root.add_child(plate)

	var curb_specs := [
		[Vector3(0.0, 0.24, -9.58), Vector3(20.0, 0.48, 0.84)],
		[Vector3(0.0, 0.24, 9.58), Vector3(20.0, 0.48, 0.84)],
		[Vector3(-9.58, 0.24, 0.0), Vector3(0.84, 0.48, 18.32)],
		[Vector3(9.58, 0.24, 0.0), Vector3(0.84, 0.48, 18.32)],
	]
	for spec: Array in curb_specs:
		var curb := MeshInstance3D.new()
		var cbox := BoxMesh.new()
		cbox.size = spec[1]
		curb.mesh = cbox
		curb.position = spec[0]
		curb.material_override = curb_mat
		curb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		deck_root.add_child(curb)

	for offset in [-4.5, 0.0, 4.5]:
		var line_x := MeshInstance3D.new()
		var lbox_x := BoxMesh.new()
		lbox_x.size = Vector3(18.2, 0.015, 0.05)
		line_x.mesh = lbox_x
		line_x.position = Vector3(0.0, 0.022, offset)
		line_x.material_override = groove_mat
		deck_root.add_child(line_x)

		var line_z := MeshInstance3D.new()
		var lbox_z := BoxMesh.new()
		lbox_z.size = Vector3(0.05, 0.015, 18.2)
		line_z.mesh = lbox_z
		line_z.position = Vector3(offset, 0.022, 0.0)
		line_z.material_override = groove_mat
		deck_root.add_child(line_z)


func _build_cables_and_pipes() -> void:
	var pipe_mat := _matte(Color("#64748B"))
	var cable_runs := [
		[Vector3(-6.4, 0.045, -3.2), Vector3(-6.4, 0.045, 3.6)],
		[Vector3(-4.2, 0.045, 5.7), Vector3(1.5, 0.045, 5.7)],
		[Vector3(1.5, 0.045, 5.7), Vector3(7.2, 0.045, 2.2)],
		[Vector3(7.2, 0.045, 2.2), Vector3(7.2, 0.045, -3.4)],
		[Vector3(-3.0, 0.045, -5.6), Vector3(0.5, 0.045, -7.2)],
	]
	for run: Array in cable_runs:
		_add_twin_pipe(run[0], run[1], pipe_mat)


func _add_twin_pipe(from_pos: Vector3, to_pos: Vector3, mat: Material) -> void:
	var delta := to_pos - from_pos
	var length := delta.length()
	if length < 0.05:
		return
	var dir := delta.normalized()
	var side := Vector3(-dir.z, 0.0, dir.x) * 0.14
	for sign_val in [-1.0, 1.0]:
		var pipe := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.045
		cyl.bottom_radius = 0.045
		cyl.height = length
		cyl.radial_segments = 8
		pipe.mesh = cyl
		pipe.position = (from_pos + to_pos) * 0.5 + side * sign_val
		pipe.look_at_from_position(pipe.position, to_pos + side * sign_val, Vector3.UP)
		pipe.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		pipe.material_override = mat
		pipe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pipe)


func _build_single_cryo_pad(pad_pos: Vector3, pad_scale: float, idx: int) -> void:
	var pad_root := Node3D.new()
	pad_root.name = "CryoPad_%d" % idx
	pad_root.position = pad_pos
	pad_root.scale = Vector3(pad_scale, 1.0, pad_scale)
	_cryo_container.add_child(pad_root)

	var collar := MeshInstance3D.new()
	var collar_cyl := CylinderMesh.new()
	collar_cyl.top_radius = 2.48
	collar_cyl.bottom_radius = 2.65
	collar_cyl.height = 0.16
	collar_cyl.radial_segments = 12
	collar.mesh = collar_cyl
	collar.position = Vector3(0.0, 0.08, 0.0)
	collar.material_override = _matte(Color("#2E3D54"))
	collar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pad_root.add_child(collar)

	var disc_mat := StandardMaterial3D.new()
	disc_mat.albedo_color = Color("#7DD3FC")
	disc_mat.emission_enabled = true
	disc_mat.emission = Color("#38BDF8")
	disc_mat.emission_energy_multiplier = 0.55
	disc_mat.roughness = 0.3
	_cryo_disc_mats.append(disc_mat)

	var disc := MeshInstance3D.new()
	var disc_cyl := CylinderMesh.new()
	disc_cyl.top_radius = 2.2
	disc_cyl.bottom_radius = 2.25
	disc_cyl.height = 0.18
	disc_cyl.radial_segments = 12
	disc.mesh = disc_cyl
	disc.position = Vector3(0.0, 0.1, 0.0)
	disc.material_override = disc_mat
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pad_root.add_child(disc)

	var inner_ring := MeshInstance3D.new()
	var inner_torus := TorusMesh.new()
	inner_torus.inner_radius = 1.68
	inner_torus.outer_radius = 1.78
	inner_torus.rings = 16
	inner_torus.ring_segments = 8
	inner_ring.mesh = inner_torus
	inner_ring.position = Vector3(0.0, 0.19, 0.0)
	var inner_mat := StandardMaterial3D.new()
	inner_mat.albedo_color = Color("#E0F7FF")
	inner_mat.emission_enabled = true
	inner_mat.emission = Color("#BAE6FD")
	inner_mat.emission_energy_multiplier = 0.9
	inner_ring.material_override = inner_mat
	inner_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pad_root.add_child(inner_ring)

	var progress_plane := MeshInstance3D.new()
	progress_plane.name = "CryoProgressRing"
	var quad := PlaneMesh.new()
	quad.size = Vector2(7.0, 7.0)
	progress_plane.mesh = quad
	progress_plane.position = Vector3(0.0, 0.04, 0.0)
	progress_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var ring_shader := Shader.new()
	ring_shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform bool is_charging = false;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float band = smoothstep(0.84, 0.855, r) * (1.0 - smoothstep(0.915, 0.93, r));
	float angle = atan(p.x, -p.y);
	if (angle < 0.0) {
		angle += 6.28318530718;
	}
	float norm_angle = angle / 6.28318530718;
	float active_fill = is_charging ? step(norm_angle, progress) : 0.0;
	vec3 track_col = vec3(0.07, 0.24, 0.36);
	vec3 fill_col = vec3(0.13, 0.83, 0.93);
	ALBEDO = mix(track_col, fill_col, active_fill);
	ALPHA = band * mix(0.35, 0.95, active_fill);
}
"""
	var pmat := ShaderMaterial.new()
	pmat.shader = ring_shader
	pmat.set_shader_parameter("progress", 0.0)
	pmat.set_shader_parameter("is_charging", false)
	progress_plane.material_override = pmat
	pad_root.add_child(progress_plane)
	_cryo_progress_mats.append(pmat)


func _matte(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.72
	mat.metallic = 0.14
	return mat
