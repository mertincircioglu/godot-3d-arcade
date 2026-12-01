class_name SkySkiff
extends Node3D

signal moved_state_changed(is_moving: bool)

var velocity := Vector3.ZERO
var is_moving := false
var speed_multiplier: float = 1.0
var obstacle_colliders: Array[Dictionary] = []

var _visual_root: Node3D
var _cargo_slot: Node3D
var _carried_parcel_node: Node3D = null
var _wake_puffs: Array[Dictionary] = []
var _wake_spawn_accum: float = 0.0
var _bob_time: float = 0.0
var _wake_mat: StandardMaterial3D
var _boost_mat: StandardMaterial3D
var _wake_mesh: SphereMesh


func _ready() -> void:
	position = Vector3(1.4, GameConstants.SKIFF_HOVER_Y, 4.7)
	rotation = Vector3(0.0, deg_to_rad(-28.0), 0.0)
	var built := MeshFactory.build_skiff_visuals()
	_visual_root = built["root"]
	_cargo_slot = built["cargo_slot"]
	add_child(_visual_root)

	_wake_mesh = SphereMesh.new()
	_wake_mesh.radius = 0.24
	_wake_mesh.height = 0.36
	_wake_mesh.radial_segments = 8
	_wake_mesh.rings = 5

	_wake_mat = MeshFactory.make_matte_material(Color("#E6FAFF"))
	_wake_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_wake_mat.albedo_color = Color(0.92, 0.99, 1.0, 0.85)

	_boost_mat = MeshFactory.make_matte_material(GameConstants.COL_GOLD, GameConstants.COL_GOLD, 0.5)
	_boost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_boost_mat.albedo_color = Color(1.0, 0.86, 0.42, 0.9)


func reset_to_start() -> void:
	position = Vector3(1.4, GameConstants.SKIFF_HOVER_Y, 4.7)
	rotation = Vector3(0.0, deg_to_rad(-28.0), 0.0)
	velocity = Vector3.ZERO
	speed_multiplier = 1.0
	_set_moving(false)
	clear_carried_parcel()
	clear_wake_puffs()


func set_carried_parcel(parcel_id: String) -> void:
	clear_carried_parcel()
	if parcel_id.is_empty():
		return
	_carried_parcel_node = MeshFactory.build_parcel_node(parcel_id, 0.72)
	_cargo_slot.add_child(_carried_parcel_node)
	_carried_parcel_node.scale = Vector3.ONE * 0.2
	var tw := create_tween()
	tw.tween_property(_carried_parcel_node, "scale", Vector3.ONE * 0.72, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func set_carried_parcel_immediate(parcel_id: String) -> void:
	clear_carried_parcel()
	if parcel_id.is_empty():
		return
	_carried_parcel_node = MeshFactory.build_parcel_node(parcel_id, 0.72)
	_cargo_slot.add_child(_carried_parcel_node)


func clear_carried_parcel() -> void:
	if _carried_parcel_node != null and is_instance_valid(_carried_parcel_node):
		_carried_parcel_node.queue_free()
	_carried_parcel_node = null


func step_movement(delta: float, can_move: bool, external_wind: Vector3 = Vector3.ZERO) -> void:
	_bob_time += delta
	if _visual_root != null:
		_visual_root.position.y = sin(_bob_time * 2.8) * 0.04

	_update_wake_puffs(delta)

	if not can_move:
		velocity = Vector3.ZERO
		_set_moving(false)
		return

	var input_vec := Vector2.ZERO
	if Input.is_action_pressed("move_right"):
		input_vec.x += 1.0
	if Input.is_action_pressed("move_left"):
		input_vec.x -= 1.0
	if Input.is_action_pressed("move_up"):
		input_vec.y += 1.0
	if Input.is_action_pressed("move_down"):
		input_vec.y -= 1.0

	var move_vel := Vector3.ZERO
	var has_player_input := input_vec.length_squared() > 0.001
	if has_player_input:
		input_vec = input_vec.normalized()
		var screen_right := Vector3(1.0, 0.0, -1.0).normalized()
		var screen_up := Vector3(-1.0, 0.0, -1.0).normalized()
		var world_dir := (screen_right * input_vec.x + screen_up * input_vec.y).normalized()
		move_vel = world_dir * (GameConstants.SKIFF_SPEED * speed_multiplier)

		var target_yaw := atan2(-world_dir.x, -world_dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 12.0))

	var total_vel := move_vel + external_wind
	if total_vel.length_squared() > 0.0004:
		velocity = total_vel
		var next_pos := position + velocity * delta
		next_pos.y = GameConstants.SKIFF_HOVER_Y
		next_pos = _resolve_collisions_and_bounds(next_pos)
		position = next_pos
		_set_moving(true)

		_wake_spawn_accum += delta
		var interval := 0.055 if speed_multiplier > 1.05 else 0.08
		if _wake_spawn_accum >= interval:
			_wake_spawn_accum = 0.0
			_spawn_wake_puff()
	else:
		velocity = Vector3.ZERO
		_set_moving(false)


func _set_moving(moving_now: bool) -> void:
	if is_moving != moving_now:
		is_moving = moving_now
		moved_state_changed.emit(is_moving)


func _resolve_collisions_and_bounds(candidate: Vector3) -> Vector3:
	var p := candidate
	p.x = clampf(p.x, -GameConstants.ARENA_HALF_EXTENT, GameConstants.ARENA_HALF_EXTENT)
	p.z = clampf(p.z, -GameConstants.ARENA_HALF_EXTENT, GameConstants.ARENA_HALF_EXTENT)

	for col: Dictionary in obstacle_colliders:
		var c_pos: Vector3 = col["pos"]
		var c_rad: float = col["radius"]
		var min_dist := GameConstants.SKIFF_RADIUS + c_rad
		var delta_xz := Vector2(p.x - c_pos.x, p.z - c_pos.z)
		var dist := delta_xz.length()
		if dist < min_dist:
			var push_dir := Vector2(1.0, 0.0) if dist < 0.0001 else delta_xz / dist
			p.x = c_pos.x + push_dir.x * min_dist
			p.z = c_pos.z + push_dir.y * min_dist

	p.x = clampf(p.x, -GameConstants.ARENA_HALF_EXTENT, GameConstants.ARENA_HALF_EXTENT)
	p.z = clampf(p.z, -GameConstants.ARENA_HALF_EXTENT, GameConstants.ARENA_HALF_EXTENT)
	p.y = GameConstants.SKIFF_HOVER_Y
	return p


func _spawn_wake_puff(custom_pos: Vector3 = Vector3.INF, custom_scale: float = 0.24) -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return
	var puff := MeshInstance3D.new()
	puff.mesh = _wake_mesh
	puff.material_override = _boost_mat if speed_multiplier > 1.05 else _wake_mat
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var stern_offset := (global_transform.basis.z).normalized() * 1.15
	var lateral := (global_transform.basis.x).normalized() * randf_range(-0.18, 0.18)
	var spawn_pos := custom_pos if custom_pos != Vector3.INF else (global_position + stern_offset + lateral)
	spawn_pos.y = 0.25
	parent_node.add_child(puff)
	puff.global_position = spawn_pos
	puff.scale = Vector3.ONE * custom_scale
	_wake_puffs.append({"node": puff, "life": 0.55, "max_life": 0.55})


func spawn_static_screenshot_wake() -> void:
	clear_wake_puffs()
	var back := (global_transform.basis.z).normalized()
	var side := (global_transform.basis.x).normalized()
	for i: int in range(6):
		var dist := 1.15 + float(i) * 0.42
		var off := side * (0.22 if i % 2 == 0 else -0.22) * (1.0 + float(i) * 0.12)
		var pos := global_position + back * dist + off
		_spawn_wake_puff(pos, lerpf(1.0, 0.38, float(i) / 5.0))


func _update_wake_puffs(delta: float) -> void:
	for i: int in range(_wake_puffs.size() - 1, -1, -1):
		var entry: Dictionary = _wake_puffs[i]
		entry["life"] = float(entry["life"]) - delta
		var node: Node3D = entry["node"]
		if float(entry["life"]) <= 0.0 or not is_instance_valid(node):
			if is_instance_valid(node):
				node.queue_free()
			_wake_puffs.remove_at(i)
		else:
			var t := float(entry["life"]) / float(entry["max_life"])
			node.scale = Vector3.ONE * (0.25 + 0.75 * t)


func clear_wake_puffs() -> void:
	for entry: Dictionary in _wake_puffs:
		var node: Node3D = entry["node"]
		if is_instance_valid(node):
			node.queue_free()
	_wake_puffs.clear()
