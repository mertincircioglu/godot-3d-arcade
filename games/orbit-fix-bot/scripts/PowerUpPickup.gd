class_name PowerUpPickup
extends Node3D
## Collectible 3D power-up orb (Turbo Thruster or Double Coolant) on the orbital deck.

enum Kind { TURBO, DOUBLE_COOLANT }

var kind: Kind = Kind.TURBO
var active: bool = false

var _visual_root: Node3D
var _core_mat: StandardMaterial3D
var _halo_mat: StandardMaterial3D
var _anim_time: float = 0.0


func _ready() -> void:
	_build_geometry()
	visible = false


func _build_geometry() -> void:
	_visual_root = Node3D.new()
	add_child(_visual_root)

	_core_mat = StandardMaterial3D.new()
	_core_mat.albedo_color = Color("#FACC15")
	_core_mat.emission_enabled = true
	_core_mat.emission = Color("#FACC15")
	_core_mat.emission_energy_multiplier = 1.4
	_core_mat.roughness = 0.2

	var core := MeshInstance3D.new()
	var oct := PrismMesh.new()
	oct.size = Vector3(0.85, 0.95, 0.85)
	core.mesh = oct
	core.material_override = _core_mat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_visual_root.add_child(core)

	_halo_mat = StandardMaterial3D.new()
	_halo_mat.albedo_color = Color("#FEF08A")
	_halo_mat.emission_enabled = true
	_halo_mat.emission = Color("#FACC15")
	_halo_mat.emission_energy_multiplier = 1.8
	_halo_mat.roughness = 0.25

	var halo := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.62
	torus.outer_radius = 0.76
	torus.rings = 16
	torus.ring_segments = 8
	halo.mesh = torus
	halo.rotation_degrees = Vector3(32.0, 0.0, 0.0)
	halo.material_override = _halo_mat
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual_root.add_child(halo)


func spawn_at(world_pos: Vector3, pickup_kind: Kind) -> void:
	kind = pickup_kind
	position = Vector3(world_pos.x, 1.25, world_pos.z)
	active = true
	visible = true
	if kind == Kind.TURBO:
		_core_mat.albedo_color = Color("#FACC15")
		_core_mat.emission = Color("#F59E0B")
		_halo_mat.albedo_color = Color("#FEF08A")
		_halo_mat.emission = Color("#FACC15")
	else:
		_core_mat.albedo_color = Color("#22D3EE")
		_core_mat.emission = Color("#06B6D4")
		_halo_mat.albedo_color = Color("#BAE6FD")
		_halo_mat.emission = Color("#38BDF8")


func despawn() -> void:
	active = false
	visible = false


func _process(delta: float) -> void:
	if not active or _visual_root == null:
		return
	_anim_time += delta
	_visual_root.rotation.y += delta * 2.2
	_visual_root.position.y = sin(_anim_time * 4.2) * 0.14
