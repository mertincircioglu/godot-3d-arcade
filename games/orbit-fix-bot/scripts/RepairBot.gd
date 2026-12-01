class_name RepairBot
extends Node3D
## Compact magnetic repair bot moving at fixed hover height within orbital deck bounds.

const HOVER_HEIGHT := 1.42
const MOVE_SPEED := 8.2
const DECK_HALF_LIMIT := 8.35

var velocity_xz: Vector2 = Vector2.ZERO
var is_moving: bool = false
var speed_multiplier: float = 1.0

var _visual_root: Node3D
var _hover_ring_mat: StandardMaterial3D
var _bob_time: float = 0.0
var _start_pos: Vector3 = Vector3(0.0, HOVER_HEIGHT, 0.0)


func _ready() -> void:
	position = _start_pos
	_build_geometry()


func _build_geometry() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "BotVisual"
	add_child(_visual_root)

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color("#E2F8FF")
	body_mat.roughness = 0.35
	body_mat.metallic = 0.25

	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color("#64748B")
	trim_mat.roughness = 0.45
	trim_mat.metallic = 0.4

	var cyan_glow_mat := StandardMaterial3D.new()
	cyan_glow_mat.albedo_color = Color("#22D3EE")
	cyan_glow_mat.emission_enabled = true
	cyan_glow_mat.emission = Color("#22D3EE")
	cyan_glow_mat.emission_energy_multiplier = 2.1
	cyan_glow_mat.roughness = 0.2
	_hover_ring_mat = cyan_glow_mat

	# Main rounded dome/capsule torso
	var torso := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.72
	sphere.height = 1.42
	sphere.radial_segments = 12
	sphere.rings = 8
	torso.mesh = sphere
	torso.position = Vector3(0.0, 0.28, 0.0)
	torso.material_override = body_mat
	torso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_visual_root.add_child(torso)

	# Upper seam cap ring
	var cap_ring := MeshInstance3D.new()
	var cap_torus := TorusMesh.new()
	cap_torus.inner_radius = 0.48
	cap_torus.outer_radius = 0.54
	cap_torus.rings = 16
	cap_torus.ring_segments = 8
	cap_ring.mesh = cap_torus
	cap_ring.position = Vector3(0.0, 0.65, 0.0)
	cap_ring.material_override = trim_mat
	cap_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual_root.add_child(cap_ring)

	# Glowing cyan front visor
	var visor := MeshInstance3D.new()
	var visor_box := BoxMesh.new()
	visor_box.size = Vector3(0.82, 0.28, 0.26)
	visor.mesh = visor_box
	visor.position = Vector3(0.0, 0.32, 0.62)
	visor.material_override = cyan_glow_mat
	visor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual_root.add_child(visor)

	var visor_bezel := MeshInstance3D.new()
	var bezel_box := BoxMesh.new()
	bezel_box.size = Vector3(0.92, 0.36, 0.22)
	visor_bezel.mesh = bezel_box
	visor_bezel.position = Vector3(0.0, 0.32, 0.59)
	visor_bezel.material_override = trim_mat
	visor_bezel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual_root.add_child(visor_bezel)

	# Left and right floating stabilizer pods
	for side_x in [-0.88, 0.88]:
		var fin := MeshInstance3D.new()
		var fin_cap := CapsuleMesh.new()
		fin_cap.radius = 0.16
		fin_cap.height = 0.68
		fin_cap.radial_segments = 8
		fin_cap.rings = 4
		fin.mesh = fin_cap
		fin.position = Vector3(side_x, 0.18, -0.05)
		fin.rotation_degrees = Vector3(20.0, 0.0, 12.0 if side_x < 0.0 else -12.0)
		fin.material_override = body_mat
		fin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_visual_root.add_child(fin)

	# Front-right coolant/welder nozzle arm
	var arm_pivot := Node3D.new()
	arm_pivot.position = Vector3(0.56, 0.08, 0.45)
	arm_pivot.rotation_degrees = Vector3(16.0, 18.0, 0.0)
	_visual_root.add_child(arm_pivot)

	var barrel := MeshInstance3D.new()
	var barrel_cyl := CylinderMesh.new()
	barrel_cyl.top_radius = 0.08
	barrel_cyl.bottom_radius = 0.11
	barrel_cyl.height = 0.56
	barrel_cyl.radial_segments = 8
	barrel.mesh = barrel_cyl
	barrel.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	barrel.position = Vector3(0.0, 0.0, 0.28)
	barrel.material_override = trim_mat
	barrel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arm_pivot.add_child(barrel)

	var tip := MeshInstance3D.new()
	var tip_cyl := CylinderMesh.new()
	tip_cyl.top_radius = 0.06
	tip_cyl.bottom_radius = 0.09
	tip_cyl.height = 0.18
	tip_cyl.radial_segments = 8
	tip.mesh = tip_cyl
	tip.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	tip.position = Vector3(0.0, 0.0, 0.6)
	tip.material_override = cyan_glow_mat
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arm_pivot.add_child(tip)

	# Lower magnetic levitation collar + glowing ring
	var base_collar := MeshInstance3D.new()
	var collar_cyl := CylinderMesh.new()
	collar_cyl.top_radius = 0.48
	collar_cyl.bottom_radius = 0.34
	collar_cyl.height = 0.22
	collar_cyl.radial_segments = 10
	base_collar.mesh = collar_cyl
	base_collar.position = Vector3(0.0, -0.35, 0.0)
	base_collar.material_override = trim_mat
	base_collar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual_root.add_child(base_collar)

	var mag_ring := MeshInstance3D.new()
	var ring_torus := TorusMesh.new()
	ring_torus.inner_radius = 0.42
	ring_torus.outer_radius = 0.56
	ring_torus.rings = 16
	ring_torus.ring_segments = 8
	mag_ring.mesh = ring_torus
	mag_ring.position = Vector3(0.0, -0.52, 0.0)
	mag_ring.material_override = cyan_glow_mat
	mag_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual_root.add_child(mag_ring)


func reset_bot() -> void:
	position = _start_pos
	velocity_xz = Vector2.ZERO
	is_moving = false
	speed_multiplier = 1.0
	rotation.y = 0.0
	set_aura_color(Color("#22D3EE"))
	if _visual_root != null:
		_visual_root.position.y = 0.0


func set_aura_color(col: Color) -> void:
	if _hover_ring_mat != null:
		_hover_ring_mat.albedo_color = col
		_hover_ring_mat.emission = col


func move_step(input_dir: Vector2, delta: float) -> void:
	var dir := input_dir
	if dir.length_squared() > 0.0001:
		dir = dir.normalized()
		velocity_xz = dir * MOVE_SPEED * speed_multiplier
		is_moving = true
	else:
		velocity_xz = Vector2.ZERO
		is_moving = false

	position.x = clampf(position.x + velocity_xz.x * delta, -DECK_HALF_LIMIT, DECK_HALF_LIMIT)
	position.z = clampf(position.z + velocity_xz.y * delta, -DECK_HALF_LIMIT, DECK_HALF_LIMIT)
	position.y = HOVER_HEIGHT

	if is_moving:
		var target_yaw := atan2(velocity_xz.x, velocity_xz.y)
		rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 12.0))


func _process(delta: float) -> void:
	_bob_time += delta
	if _visual_root != null:
		_visual_root.position.y = sin(_bob_time * 3.4) * 0.06
