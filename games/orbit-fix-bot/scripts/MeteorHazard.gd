class_name MeteorHazard
extends Node3D
## Telegraph warning shadow ring and falling low-poly meteor for Wave 2 & 3.

signal impacted(target_panel_index: int)

const WARN_DURATION := 2.4

var active: bool = false
var target_panel_index: int = -1
var elapsed: float = 0.0

var _shadow_plane: MeshInstance3D
var _shadow_mat: ShaderMaterial
var _meteor_mesh: MeshInstance3D
var _impact_particles: CPUParticles3D


func _ready() -> void:
	_build_geometry()
	visible = false


func _build_geometry() -> void:
	# Pulsing red-orange danger telegraph ring on the deck around target panel
	_shadow_plane = MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2(4.8, 4.8)
	_shadow_plane.mesh = quad
	_shadow_plane.position = Vector3(0.0, 0.06, 0.0)

	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;

uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float outer_ring = smoothstep(0.84, 0.87, r) * (1.0 - smoothstep(0.94, 0.97, r));
	float inner_rad = mix(0.85, 0.18, progress);
	float fill_disc = (1.0 - smoothstep(inner_rad - 0.04, inner_rad + 0.02, r)) * 0.38;
	vec3 danger = vec3(0.98, 0.28, 0.14);
	vec3 hot = vec3(1.0, 0.68, 0.16);
	ALBEDO = mix(danger, hot, progress * 0.6);
	ALPHA = clamp(outer_ring * 0.92 + fill_disc, 0.0, 0.95);
}
"""
	_shadow_mat = ShaderMaterial.new()
	_shadow_mat.shader = shader
	_shadow_plane.material_override = _shadow_mat
	_shadow_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow_plane)

	# Falling jagged low-poly meteor rock
	_meteor_mesh = MeshInstance3D.new()
	var rock := SphereMesh.new()
	rock.radius = 0.72
	rock.height = 1.35
	rock.radial_segments = 8
	rock.rings = 6
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color("#7C2D12")
	rock_mat.emission_enabled = true
	rock_mat.emission = Color("#FF6B1A")
	rock_mat.emission_energy_multiplier = 1.4
	rock_mat.roughness = 0.6
	_meteor_mesh.mesh = rock
	_meteor_mesh.material_override = rock_mat
	_meteor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_meteor_mesh.visible = false
	add_child(_meteor_mesh)

	# Impact spark burst
	_impact_particles = CPUParticles3D.new()
	var s := SphereMesh.new()
	s.radius = 0.18
	s.height = 0.36
	s.radial_segments = 8
	s.rings = 6
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color("#FF6B1A")
	pmat.emission_enabled = true
	pmat.emission = Color("#FFB020")
	pmat.emission_energy_multiplier = 1.8
	s.material = pmat
	_impact_particles.mesh = s
	_impact_particles.amount = 16
	_impact_particles.lifetime = 0.55
	_impact_particles.one_shot = true
	_impact_particles.explosiveness = 0.9
	_impact_particles.direction = Vector3(0.0, 1.0, 0.0)
	_impact_particles.spread = 70.0
	_impact_particles.initial_velocity_min = 2.5
	_impact_particles.initial_velocity_max = 5.5
	_impact_particles.gravity = Vector3(0.0, -5.0, 0.0)
	_impact_particles.emitting = false
	_impact_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_impact_particles.position = Vector3(0.0, 1.0, 0.0)
	add_child(_impact_particles)


func launch(panel_idx: int, world_pos: Vector3) -> void:
	target_panel_index = panel_idx
	position = Vector3(world_pos.x, 0.0, world_pos.z)
	elapsed = 0.0
	active = true
	visible = true
	_shadow_plane.visible = true
	_meteor_mesh.visible = true
	_meteor_mesh.position = Vector3(0.0, 15.0, 0.0)
	_shadow_mat.set_shader_parameter("progress", 0.0)


func step(delta: float) -> void:
	if not active:
		return
	elapsed += delta
	var t := clampf(elapsed / WARN_DURATION, 0.0, 1.0)
	_shadow_mat.set_shader_parameter("progress", t)

	# Meteor descends quickly in final 35% of telegraph
	if t > 0.65:
		var fall_t := (t - 0.65) / 0.35
		_meteor_mesh.position.y = lerpf(15.0, 1.0, fall_t * fall_t)
		_meteor_mesh.rotation += Vector3(delta * 5.0, delta * 3.5, 0.0)
	else:
		_meteor_mesh.position.y = 15.0

	if elapsed >= WARN_DURATION:
		var idx := target_panel_index
		active = false
		_shadow_plane.visible = false
		_meteor_mesh.visible = false
		_impact_particles.restart()
		_impact_particles.emitting = true
		impacted.emit(idx)


func set_visual_preview(panel_idx: int, world_pos: Vector3, progress: float) -> void:
	target_panel_index = panel_idx
	position = Vector3(world_pos.x, 0.0, world_pos.z)
	elapsed = progress * WARN_DURATION
	active = true
	visible = true
	_shadow_plane.visible = true
	_shadow_mat.set_shader_parameter("progress", clampf(progress, 0.0, 1.0))
	_meteor_mesh.visible = true
	_meteor_mesh.position = Vector3(0.0, lerpf(11.0, 3.2, progress), 0.0)


func cancel() -> void:
	active = false
	target_panel_index = -1
	elapsed = 0.0
	visible = false
	_meteor_mesh.visible = false
	_shadow_plane.visible = false
