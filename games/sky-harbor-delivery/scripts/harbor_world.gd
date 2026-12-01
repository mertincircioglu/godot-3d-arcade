class_name HarborWorld
extends Node3D

var skiff: SkySkiff
var camera: Camera3D

var waiting_parcel_nodes: Dictionary = {}
var delivered_parcel_nodes: Dictionary = {}

var _world_env: WorldEnvironment
var _sun: DirectionalLight3D
var _sea_mat: StandardMaterial3D
var _recharge_progress_ring: MeshInstance3D
var _recharge_ring_mat: StandardMaterial3D
var _obstacle_colliders: Array[Dictionary] = []

# Camera shake state
var _cam_base_pos := Vector3(22.0, 21.5, 22.0)
var _shake_time: float = 0.0
var _shake_duration: float = 0.0
var _shake_intensity: float = 0.0

# Wind lanes (Levels 2 & 3)
var _wind_root: Node3D
var _active_wind_lanes: Array[Dictionary] = []
var _wind_chevrons: Array[Dictionary] = []

# Power-up visual
var _powerup_node: Node3D = null
var _powerup_bob_time: float = 0.0

# Storm lightning hazard (Level 3)
var _lightning_root: Node3D
var _lightning_warning_ring: MeshInstance3D
var _lightning_warning_mat: StandardMaterial3D
var _lightning_bolt: MeshInstance3D
var _lightning_bolt_timer: float = 0.0

# 3D burst particles (confetti / sparks) — shared mesh & cached materials
var _burst_particles: Array[Dictionary] = []
var _burst_mesh: SphereMesh
var _burst_mats: Dictionary = {}


func _ready() -> void:
	_burst_mesh = SphereMesh.new()
	_burst_mesh.radius = 0.16
	_burst_mesh.height = 0.32
	_burst_mesh.radial_segments = 8
	_burst_mesh.rings = 5

	_build_environment_and_camera()
	_build_sky_sea()
	_build_central_pier()
	_build_delivery_docks()
	_build_buoys_and_clouds()
	_build_dynamic_layers()
	_build_skiff()
	reset_parcels()


func _build_environment_and_camera() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = GameConstants.COL_SKY_SEA
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9FD8F2")
	env.ambient_light_energy = 0.38

	_world_env = WorldEnvironment.new()
	_world_env.name = "WorldEnvironment"
	_world_env.environment = env
	add_child(_world_env)

	_sun = DirectionalLight3D.new()
	_sun.name = "SunLight"
	_sun.light_color = Color("#FFF4DE")
	_sun.light_energy = 0.88
	_sun.rotation_degrees = Vector3(-48.0, 28.0, 0.0)
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 65.0
	_sun.shadow_bias = 0.03
	add_child(_sun)

	camera = Camera3D.new()
	camera.name = "IsoCamera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 17.4
	camera.near = 0.1
	camera.far = 120.0
	camera.position = _cam_base_pos
	add_child(camera)
	camera.look_at(Vector3(0.0, 0.15, 0.0), Vector3.UP)


func _build_sky_sea() -> void:
	var sea := MeshInstance3D.new()
	sea.name = "SkySeaPlane"
	var pm := PlaneMesh.new()
	pm.size = Vector2(64.0, 64.0)
	sea.mesh = pm
	_sea_mat = MeshFactory.make_matte_material(GameConstants.COL_SKY_SEA)
	sea.material_override = _sea_mat
	sea.position = Vector3(0.0, 0.0, 0.0)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)


func _build_central_pier() -> void:
	var pier := Node3D.new()
	pier.name = "CentralPier"
	add_child(pier)

	var wood_dark := MeshFactory.make_matte_material(GameConstants.COL_WOOD_DARK)
	var wood_light := MeshFactory.make_matte_material(GameConstants.COL_WOOD_LIGHT)

	var base := MeshInstance3D.new()
	var oct_mesh := CylinderMesh.new()
	oct_mesh.radial_segments = 8
	oct_mesh.top_radius = 4.45
	oct_mesh.bottom_radius = 4.55
	oct_mesh.height = 0.56
	base.mesh = oct_mesh
	base.material_override = wood_light
	base.rotation_degrees = Vector3(0.0, 22.5, 0.0)
	base.position = Vector3(0.0, 0.04, 0.0)
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pier.add_child(base)

	for i: int in range(8):
		var angle := deg_to_rad(22.5 + float(i) * 45.0)
		var next_angle := deg_to_rad(22.5 + float(i + 1) * 45.0)
		var p0 := Vector3(cos(angle) * 4.32, 0.34, sin(angle) * 4.32)
		var p1 := Vector3(cos(next_angle) * 4.32, 0.34, sin(next_angle) * 4.32)
		var mid := (p0 + p1) * 0.5
		var edge_len := p0.distance_to(p1) + 0.16

		var rim := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(edge_len, 0.14, 0.24)
		rim.mesh = rm
		rim.material_override = wood_dark
		rim.position = mid
		rim.rotation.y = -atan2(p1.z - p0.z, p1.x - p0.x)
		pier.add_child(rim)

		var piling := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.22
		pm.bottom_radius = 0.24
		pm.height = 0.70
		pm.radial_segments = 8
		piling.mesh = pm
		piling.material_override = wood_dark
		piling.position = Vector3(cos(angle) * 4.28, -0.04, sin(angle) * 4.28)
		piling.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pier.add_child(piling)

	var outer_ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.04
	torus.outer_radius = 1.44
	torus.rings = 16
	torus.ring_segments = 8
	outer_ring.mesh = torus
	outer_ring.material_override = MeshFactory.make_matte_material(Color("#F0B83A"), Color("#F0B83A"), 0.15)
	outer_ring.scale = Vector3(1.0, 0.45, 1.0)
	outer_ring.position = Vector3(0.0, 0.38, 0.0)
	outer_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pier.add_child(outer_ring)

	var inner_disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 1.12
	dm.bottom_radius = 1.12
	dm.height = 0.06
	dm.radial_segments = 12
	inner_disc.mesh = dm
	inner_disc.material_override = MeshFactory.make_matte_material(GameConstants.COL_RECHARGE_CYAN, GameConstants.COL_RECHARGE_CYAN, 0.25)
	inner_disc.position = Vector3(0.0, 0.35, 0.0)
	inner_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pier.add_child(inner_disc)

	var inner_core := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.68
	cm.bottom_radius = 0.68
	cm.height = 0.08
	cm.radial_segments = 12
	inner_core.mesh = cm
	inner_core.material_override = wood_light
	inner_core.position = Vector3(0.0, 0.36, 0.0)
	inner_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pier.add_child(inner_core)

	_recharge_ring_mat = MeshFactory.make_matte_material(GameConstants.COL_RECHARGE_CYAN, GameConstants.COL_RECHARGE_CYAN, 0.9)
	_recharge_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_recharge_ring_mat.albedo_color.a = 0.0
	_recharge_progress_ring = MeshInstance3D.new()
	var prog_torus := TorusMesh.new()
	prog_torus.inner_radius = 1.44
	prog_torus.outer_radius = 1.66
	prog_torus.rings = 16
	prog_torus.ring_segments = 8
	_recharge_progress_ring.mesh = prog_torus
	_recharge_progress_ring.material_override = _recharge_ring_mat
	_recharge_progress_ring.scale = Vector3(1.0, 0.3, 1.0)
	_recharge_progress_ring.position = Vector3(0.0, 0.36, 0.0)
	_recharge_progress_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pier.add_child(_recharge_progress_ring)

	for parcel_id: String in GameConstants.PARCEL_IDS:
		var info: Dictionary = GameConstants.PARCEL_INFO[parcel_id]
		var pad_pos: Vector3 = info["pad_pos"]
		var pad := MeshInstance3D.new()
		pad.name = "PickupPad_" + parcel_id
		var pm := BoxMesh.new()
		pm.size = Vector3(1.30, 0.10, 1.30)
		pad.mesh = pm
		pad.material_override = MeshFactory.make_matte_material(info["color"])
		pad.position = Vector3(pad_pos.x, 0.33, pad_pos.z)
		pier.add_child(pad)


func _build_delivery_docks() -> void:
	var wood_dark := MeshFactory.make_matte_material(GameConstants.COL_WOOD_DARK)
	var wood_light := MeshFactory.make_matte_material(GameConstants.COL_WOOD_LIGHT)
	var lantern_mat := MeshFactory.make_matte_material(GameConstants.COL_GOLD, GameConstants.COL_GOLD, 1.0)

	for parcel_id: String in GameConstants.PARCEL_IDS:
		var info: Dictionary = GameConstants.PARCEL_INFO[parcel_id]
		var dock_pos: Vector3 = info["dock_pos"]

		var dock := Node3D.new()
		dock.name = "DeliveryDock_" + parcel_id
		dock.position = dock_pos
		add_child(dock)

		var base := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(3.80, 0.52, 3.80)
		base.mesh = bm
		base.material_override = wood_dark
		base.position = Vector3(0.0, 0.04, 0.0)
		base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		dock.add_child(base)

		var top_frame := MeshInstance3D.new()
		var tfm := BoxMesh.new()
		tfm.size = Vector3(3.92, 0.12, 3.92)
		top_frame.mesh = tfm
		top_frame.material_override = wood_light
		top_frame.position = Vector3(0.0, 0.28, 0.0)
		dock.add_child(top_frame)

		var deck := MeshInstance3D.new()
		var dm := BoxMesh.new()
		dm.size = Vector3(3.26, 0.12, 3.26)
		deck.mesh = dm
		deck.material_override = MeshFactory.make_matte_material(info["color"])
		deck.position = Vector3(0.0, 0.31, 0.0)
		dock.add_child(deck)

		var corners := [
			Vector2(-1.74, -1.74),
			Vector2(1.74, -1.74),
			Vector2(-1.74, 1.74),
			Vector2(1.74, 1.74),
		]
		for c_idx: int in range(corners.size()):
			var c: Vector2 = corners[c_idx]
			var post := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.20
			pm.bottom_radius = 0.22
			pm.height = 0.85
			pm.radial_segments = 8
			post.mesh = pm
			post.material_override = wood_dark
			post.position = Vector3(c.x, 0.38, c.y)
			post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			dock.add_child(post)

			var cap := MeshInstance3D.new()
			var cm := SphereMesh.new()
			cm.radius = 0.22
			cm.height = 0.32
			cm.radial_segments = 8
			cm.rings = 5
			cap.mesh = cm
			cap.material_override = wood_light
			cap.position = Vector3(c.x, 0.80, c.y)
			cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			dock.add_child(cap)

			_obstacle_colliders.append({
				"pos": Vector3(dock_pos.x + c.x, 0.0, dock_pos.z + c.y),
				"radius": 0.26,
			})

		var lantern := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.28, 0.34, 0.28)
		lantern.mesh = lm
		lantern.material_override = lantern_mat
		lantern.position = Vector3(1.52, 0.62, 1.52)
		lantern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dock.add_child(lantern)


func _build_buoys_and_clouds() -> void:
	var wood_dark := MeshFactory.make_matte_material(GameConstants.COL_WOOD_DARK)
	var foam_mat := MeshFactory.make_matte_material(GameConstants.COL_CLOUD)

	var buoy_positions := [
		Vector3(-2.4, 0.0, -7.2),
		Vector3(2.8, 0.0, 8.8),
		Vector3(-7.6, 0.0, 5.2),
		Vector3(7.6, 0.0, -5.0),
	]
	for b_pos: Vector3 in buoy_positions:
		var buoy := Node3D.new()
		buoy.position = b_pos
		add_child(buoy)

		var foam := MeshInstance3D.new()
		var fm := CylinderMesh.new()
		fm.top_radius = 0.36
		fm.bottom_radius = 0.40
		fm.height = 0.06
		fm.radial_segments = 10
		foam.mesh = fm
		foam.material_override = foam_mat
		foam.position = Vector3(0, 0.02, 0)
		foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		buoy.add_child(foam)

		var body := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.18
		bm.bottom_radius = 0.28
		bm.height = 0.34
		bm.radial_segments = 10
		body.mesh = bm
		body.material_override = wood_dark
		body.position = Vector3(0, 0.18, 0)
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		buoy.add_child(body)

		var knob := MeshInstance3D.new()
		var km := SphereMesh.new()
		km.radius = 0.12
		km.height = 0.18
		km.radial_segments = 8
		km.rings = 5
		knob.mesh = km
		knob.material_override = wood_dark
		knob.position = Vector3(0, 0.38, 0)
		knob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		buoy.add_child(knob)

	var cloud_mat := MeshFactory.make_matte_material(GameConstants.COL_CLOUD)
	var cloud_banks := [
		[Vector3(-12.2, 0.35, -6.2), 2.3], [Vector3(-10.0, 0.3, -8.5), 2.1], [Vector3(-13.4, 0.45, -8.8), 2.7],
		[Vector3(6.2, 0.35, -12.2), 2.3], [Vector3(8.5, 0.3, -10.0), 2.1], [Vector3(9.0, 0.45, -13.4), 2.7],
		[Vector3(-9.0, 0.35, 11.4), 2.4], [Vector3(-6.4, 0.3, 12.6), 2.2], [Vector3(-11.6, 0.45, 12.4), 2.8],
		[Vector3(11.4, 0.35, 9.0), 2.4], [Vector3(12.6, 0.3, 6.4), 2.2], [Vector3(12.4, 0.45, 11.6), 2.8],
		[Vector3(-7.4, 0.2, 7.4), 1.35], [Vector3(-8.4, 0.35, 6.9), 1.0],
		[Vector3(7.4, 0.2, -7.4), 1.35], [Vector3(8.4, 0.35, -6.9), 1.0],
	]
	for idx: int in range(cloud_banks.size()):
		var c_info: Array = cloud_banks[idx]
		var c_pos: Vector3 = c_info[0]
		var c_rad: float = c_info[1]
		var puff := MeshInstance3D.new()
		puff.name = "CloudPuff_" + str(idx)
		var sm := SphereMesh.new()
		sm.radius = c_rad
		sm.height = c_rad * 1.45
		sm.radial_segments = 10
		sm.rings = 6
		puff.mesh = sm
		puff.material_override = cloud_mat
		puff.position = c_pos
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(puff)


func _build_dynamic_layers() -> void:
	_wind_root = Node3D.new()
	_wind_root.name = "WindLanes"
	add_child(_wind_root)

	_lightning_root = Node3D.new()
	_lightning_root.name = "LightningHazard"
	add_child(_lightning_root)

	_lightning_warning_mat = MeshFactory.make_matte_material(Color("#5C2D91"), Color("#E84A5F"), 0.5)
	_lightning_warning_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_lightning_warning_mat.albedo_color = Color(0.36, 0.16, 0.56, 0.55)

	_lightning_warning_ring = MeshInstance3D.new()
	var w_cyl := CylinderMesh.new()
	w_cyl.top_radius = GameConstants.LIGHTNING_RADIUS
	w_cyl.bottom_radius = GameConstants.LIGHTNING_RADIUS
	w_cyl.height = 0.08
	w_cyl.radial_segments = 12
	_lightning_warning_ring.mesh = w_cyl
	_lightning_warning_ring.material_override = _lightning_warning_mat
	_lightning_warning_ring.visible = false
	_lightning_warning_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lightning_root.add_child(_lightning_warning_ring)

	_lightning_bolt = MeshInstance3D.new()
	var b_cyl := CylinderMesh.new()
	b_cyl.top_radius = 0.28
	b_cyl.bottom_radius = 0.12
	b_cyl.height = 9.0
	b_cyl.radial_segments = 8
	_lightning_bolt.mesh = b_cyl
	_lightning_bolt.material_override = MeshFactory.make_matte_material(Color("#FFF6A8"), Color("#FFE066"), 2.0)
	_lightning_bolt.visible = false
	_lightning_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lightning_root.add_child(_lightning_bolt)


func _build_skiff() -> void:
	skiff = SkySkiff.new()
	skiff.name = "SkySkiff"
	skiff.obstacle_colliders = _obstacle_colliders
	add_child(skiff)


func configure_level_visuals(level_cfg: Dictionary) -> void:
	var sky_col: Color = level_cfg["sky_color"]
	if _world_env != null and _world_env.environment != null:
		_world_env.environment.background_color = sky_col
	if _sea_mat != null:
		_sea_mat.albedo_color = sky_col
	if _sun != null:
		_sun.light_energy = float(level_cfg["sun_energy"])

	# Rebuild wind lanes
	for child: Node in _wind_root.get_children():
		child.queue_free()
	_active_wind_lanes.clear()
	_wind_chevrons.clear()

	var lane_mat := MeshFactory.make_matte_material(Color("#D9FAFF"), Color("#7EE8F5"), 0.35)
	lane_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lane_mat.albedo_color = Color(0.85, 0.99, 1.0, 0.32)

	var arrow_mat := MeshFactory.make_matte_material(Color("#FFFFFF"), Color("#A8F5FF"), 0.55)
	arrow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	arrow_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.85)

	var lanes: Array = level_cfg.get("wind_lanes", [])
	for lane: Dictionary in lanes:
		_active_wind_lanes.append(lane)
		var center: Vector3 = lane["center"]
		var half_sz: Vector2 = lane["half_size"]
		var dir: Vector3 = (lane["dir"] as Vector3).normalized()
		var yaw := atan2(dir.x, dir.z)

		var lane_holder := Node3D.new()
		lane_holder.position = center
		lane_holder.rotation.y = yaw
		_wind_root.add_child(lane_holder)

		var strip := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(half_sz.y * 2.0, 0.05, half_sz.x * 2.0)
		strip.mesh = sm
		strip.material_override = lane_mat
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lane_holder.add_child(strip)

		for idx: int in range(3):
			var chev := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(1.15, 0.72, 0.14)
			chev.mesh = pm
			chev.material_override = arrow_mat
			chev.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			var offset_z := lerpf(-half_sz.x + 0.7, half_sz.x - 0.7, float(idx) / 2.0)
			chev.position = Vector3(0.0, 0.12, offset_z)
			chev.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lane_holder.add_child(chev)
			_wind_chevrons.append({"node": chev, "half_len": half_sz.x - 0.5, "phase": offset_z})

	hide_lightning_warning()
	clear_powerup()
	clear_burst_particles()


func get_wind_force_at(world_pos: Vector3) -> Vector3:
	# Keep central recharge zone + buffer strictly wind-free so player can always recharge cleanly
	if Vector2(world_pos.x, world_pos.z).length() <= GameConstants.RECHARGE_RANGE + 1.2:
		return Vector3.ZERO
	for lane: Dictionary in _active_wind_lanes:
		var center: Vector3 = lane["center"]
		var half_sz: Vector2 = lane["half_size"]
		var dir: Vector3 = (lane["dir"] as Vector3).normalized()
		var right := Vector3(dir.z, 0.0, -dir.x)
		var rel := Vector3(world_pos.x - center.x, 0.0, world_pos.z - center.z)
		var along := rel.dot(dir)
		var across := rel.dot(right)
		if absf(along) <= half_sz.x and absf(across) <= half_sz.y:
			return dir * GameConstants.WIND_PUSH_SPEED
	return Vector3.ZERO


func step_visual_effects(delta: float) -> void:
	# Animate wind chevrons
	for entry: Dictionary in _wind_chevrons:
		var node: Node3D = entry["node"]
		if is_instance_valid(node):
			var half_len: float = entry["half_len"]
			var z_pos := node.position.z + delta * 3.8
			if z_pos > half_len:
				z_pos = -half_len
			node.position.z = z_pos

	# Animate powerup bob/spin
	if _powerup_node != null and is_instance_valid(_powerup_node):
		_powerup_bob_time += delta
		_powerup_node.rotation.y += delta * 2.2
		_powerup_node.position.y = 0.68 + sin(_powerup_bob_time * 3.6) * 0.12

	# Lightning bolt flash decay
	if _lightning_bolt_timer > 0.0:
		_lightning_bolt_timer -= delta
		if _lightning_bolt_timer <= 0.0:
			_lightning_bolt.visible = false

	# Burst particles
	for i: int in range(_burst_particles.size() - 1, -1, -1):
		var p: Dictionary = _burst_particles[i]
		p["life"] = float(p["life"]) - delta
		var node: Node3D = p["node"]
		if float(p["life"]) <= 0.0 or not is_instance_valid(node):
			if is_instance_valid(node):
				node.queue_free()
			_burst_particles.remove_at(i)
		else:
			var vel: Vector3 = p["vel"]
			vel.y -= 9.5 * delta
			p["vel"] = vel
			node.position += vel * delta
			var t := float(p["life"]) / float(p["max_life"])
			node.scale = Vector3.ONE * maxf(0.05, t)

	# Camera shake
	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - delta)
		var ratio := _shake_time / maxf(0.001, _shake_duration)
		var mag := _shake_intensity * ratio
		var right := camera.global_transform.basis.x
		var up := camera.global_transform.basis.y
		camera.position = _cam_base_pos + right * randf_range(-mag, mag) + up * randf_range(-mag, mag)
		if _shake_time <= 0.0:
			camera.position = _cam_base_pos


func trigger_camera_shake(intensity: float, duration: float) -> void:
	_shake_intensity = maxf(_shake_intensity, intensity)
	_shake_duration = duration
	_shake_time = duration


func spawn_burst_particles(world_pos: Vector3, color: Color, count: int = 12) -> void:
	var key := color.to_html()
	if not _burst_mats.has(key):
		_burst_mats[key] = MeshFactory.make_matte_material(color, color, 0.45)
	var mat: StandardMaterial3D = _burst_mats[key]
	for i: int in range(count):
		var orb := MeshInstance3D.new()
		orb.mesh = _burst_mesh
		orb.material_override = mat
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		orb.position = world_pos + Vector3(0.0, 0.5, 0.0)
		add_child(orb)
		var angle := (TAU * float(i) / float(count)) + randf_range(-0.2, 0.2)
		var speed := randf_range(2.2, 4.4)
		var vel := Vector3(cos(angle) * speed, randf_range(3.2, 5.4), sin(angle) * speed)
		_burst_particles.append({"node": orb, "vel": vel, "life": 0.55, "max_life": 0.55})


func clear_burst_particles() -> void:
	for p: Dictionary in _burst_particles:
		var node: Node3D = p["node"]
		if is_instance_valid(node):
			node.queue_free()
	_burst_particles.clear()


func spawn_powerup_visual(kind: String, world_pos: Vector3) -> void:
	clear_powerup()
	_powerup_bob_time = 0.0
	var root := Node3D.new()
	root.name = "Powerup_" + kind
	root.position = Vector3(world_pos.x, 0.68, world_pos.z)

	var main_col := GameConstants.COL_GOLD if kind == "star" else GameConstants.COL_RECHARGE_CYAN
	var mat := MeshFactory.make_matte_material(main_col, main_col, 0.6)

	var core := MeshInstance3D.new()
	var oct := BoxMesh.new()
	oct.size = Vector3(0.62, 0.62, 0.62)
	core.mesh = oct
	core.rotation_degrees = Vector3(45.0, 45.0, 0.0)
	core.material_override = mat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(core)

	var halo := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.56
	tm.outer_radius = 0.72
	tm.rings = 16
	tm.ring_segments = 8
	halo.mesh = tm
	halo.material_override = MeshFactory.make_matte_material(Color("#FFF8D0"), main_col, 0.4)
	halo.scale = Vector3(1.0, 0.35, 1.0)
	halo.position = Vector3(0.0, -0.45, 0.0)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(halo)

	add_child(root)
	_powerup_node = root


func clear_powerup() -> void:
	if _powerup_node != null and is_instance_valid(_powerup_node):
		_powerup_node.queue_free()
	_powerup_node = null


func show_lightning_warning(world_pos: Vector3, progress: float) -> void:
	_lightning_warning_ring.visible = true
	_lightning_warning_ring.position = Vector3(world_pos.x, 0.09, world_pos.z)
	var pulse := 0.85 + 0.15 * sin(progress * 18.0)
	var s := lerpf(0.55, 1.0, progress) * pulse
	_lightning_warning_ring.scale = Vector3(s, 1.0, s)
	_lightning_warning_mat.albedo_color = Color(0.45 + 0.45 * progress, 0.12, 0.45 * (1.0 - progress) + 0.25, 0.42 + 0.38 * progress)


func trigger_lightning_strike_visual(world_pos: Vector3) -> void:
	_lightning_warning_ring.visible = false
	_lightning_bolt.visible = true
	_lightning_bolt.position = Vector3(world_pos.x, 4.5, world_pos.z)
	_lightning_bolt_timer = 0.24
	spawn_burst_particles(world_pos, Color("#FFE066"), 14)
	trigger_camera_shake(0.32, 0.28)


func hide_lightning_warning() -> void:
	if _lightning_warning_ring != null:
		_lightning_warning_ring.visible = false
	if _lightning_bolt != null:
		_lightning_bolt.visible = false
	_lightning_bolt_timer = 0.0


func project_to_screen(world_pos: Vector3) -> Vector2:
	if camera == null:
		return Vector2(640, 360)
	return camera.unproject_position(world_pos)


func reset_parcels() -> void:
	for k: String in waiting_parcel_nodes.keys():
		var n: Node3D = waiting_parcel_nodes[k]
		if is_instance_valid(n):
			n.queue_free()
	waiting_parcel_nodes.clear()

	for k: String in delivered_parcel_nodes.keys():
		var n: Node3D = delivered_parcel_nodes[k]
		if is_instance_valid(n):
			n.queue_free()
	delivered_parcel_nodes.clear()

	for parcel_id: String in GameConstants.PARCEL_IDS:
		spawn_waiting_parcel(parcel_id, false)


func spawn_waiting_parcel(parcel_id: String, animate: bool = true) -> void:
	if waiting_parcel_nodes.has(parcel_id):
		return
	var info: Dictionary = GameConstants.PARCEL_INFO[parcel_id]
	var parcel := MeshFactory.build_parcel_node(parcel_id, 0.92)
	parcel.position = info["pad_pos"] + Vector3(0.0, 0.03, 0.0)
	add_child(parcel)
	waiting_parcel_nodes[parcel_id] = parcel
	if animate:
		parcel.scale = Vector3.ONE * 0.2
		var tw := create_tween()
		tw.tween_property(parcel, "scale", Vector3.ONE * 0.92, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func remove_waiting_parcel(parcel_id: String) -> void:
	if waiting_parcel_nodes.has(parcel_id):
		var n: Node3D = waiting_parcel_nodes[parcel_id]
		if is_instance_valid(n):
			n.queue_free()
		waiting_parcel_nodes.erase(parcel_id)


func spawn_delivered_parcel(parcel_id: String, animate: bool = true) -> void:
	if delivered_parcel_nodes.has(parcel_id):
		var prev: Node3D = delivered_parcel_nodes[parcel_id]
		if is_instance_valid(prev):
			prev.queue_free()
		delivered_parcel_nodes.erase(parcel_id)
	var info: Dictionary = GameConstants.PARCEL_INFO[parcel_id]
	var dock_pos: Vector3 = info["dock_pos"]
	var parcel := MeshFactory.build_parcel_node(parcel_id, 0.96)
	parcel.position = dock_pos + Vector3(0.0, 0.37, 0.0)
	add_child(parcel)
	delivered_parcel_nodes[parcel_id] = parcel
	if animate:
		parcel.scale = Vector3.ONE * 0.2
		var tw := create_tween()
		tw.tween_property(parcel, "scale", Vector3.ONE * 0.96, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func clear_delivered_parcel(parcel_id: String) -> void:
	if delivered_parcel_nodes.has(parcel_id):
		var n: Node3D = delivered_parcel_nodes[parcel_id]
		if is_instance_valid(n):
			n.queue_free()
		delivered_parcel_nodes.erase(parcel_id)


func set_recharge_progress(progress: float, active: bool) -> void:
	if _recharge_ring_mat == null or _recharge_progress_ring == null:
		return
	if not active or progress <= 0.001:
		_recharge_ring_mat.albedo_color.a = 0.0
		_recharge_progress_ring.scale = Vector3(1.0, 0.3, 1.0)
	else:
		_recharge_ring_mat.albedo_color.a = 0.45 + 0.55 * progress
		var s := lerpf(0.85, 1.12, progress)
		_recharge_progress_ring.scale = Vector3(s, 0.3, s)
