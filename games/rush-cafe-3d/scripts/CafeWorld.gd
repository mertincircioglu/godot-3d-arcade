class_name CafeWorld
extends Node3D

const PALETTE := {
	"bg_cream": Color("#F3E4D0"),
	"counter_cream": Color("#F2E4D1"),
	"oak": Color("#D1A677"),
	"oak_dark": Color("#B88B5D"),
	"tile_a": Color("#F6EAD9"),
	"tile_b": Color("#EBDAC4"),
	"grout": Color("#DECBB2"),
	"espresso": Color("#4B2E22"),
	"espresso_light": Color("#6A402E"),
	"mint": Color("#6FD6B3"),
	"mint_dark": Color("#4EB994"),
	"coral": Color("#FF7E6B"),
	"milk_white": Color("#FFFDF9"),
	"gold": Color("#F2B84B"),
	"pot_terra": Color("#D9855C"),
	"leaf_green": Color("#82A85D"),
	"cookie_base": Color("#E0AC69"),
	"skin": Color("#F2C2A2"),
	"hair_dark": Color("#4B2E22"),
	"hair_brown": Color("#8B5439"),
	"shirt_coral": Color("#E58A78"),
	"shirt_cream": Color("#FFF8EE"),
	"shirt_mint": Color("#7BC9B1"),
	"pants_dark": Color("#4B362C"),
	"pants_khaki": Color("#B8926A"),
	"tray_gray": Color("#CBC3B8"),
	"berry_red": Color("#E84E58"),
	"trash_dark": Color("#3A3F47"),
}

const CAMERA_BASE_POS := Vector3(15.2, 14.8, 15.2)
const CAMERA_LOOK_TARGET := Vector3(-0.2, 0.4, -0.5)

var _materials: Dictionary = {}

var camera: Camera3D
var _shake_timer: float = 0.0
var _shake_intensity: float = 0.0
var _rng := RandomNumberGenerator.new()

var barista_root: Node3D
var barista_body: Node3D
var turbo_aura_ring: MeshInstance3D
var held_item_anchor: Node3D
var held_models: Dictionary = {}

var pastry_station_node: Node3D
var brew_ring_segments: Array[MeshInstance3D] = []
var brew_ready_cup: Node3D
var brew_ingredient_beans: Node3D
var brew_ingredient_milk: Node3D
var steam_puffs: Array[MeshInstance3D] = []
var steam_phases: Array[float] = []

var powerup_node: Node3D
var service_star: Node3D
var customer_nodes: Array[Node3D] = []
var customer_pop_timers: Array[float] = [0.0, 0.0, 0.0]

var burst_nodes: Array[MeshInstance3D] = []
var burst_vels: Array[Vector3] = []
var burst_life: float = 0.0

var station_highlights: Dictionary = {}
var _walk_phase: float = 0.0
var _time_acc: float = 0.0


func _ready() -> void:
	_rng.randomize()
	_build_materials()
	_build_environment_and_camera()
	_build_cafe_structure()
	_build_stations_and_props()
	_build_powerup_and_particles()
	_build_customers()
	_build_barista()


func _mat(key: String, color: Color, roughness: float = 0.78, emission: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = 0.0
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = emission_energy
	_materials[key] = m
	return m


func _build_materials() -> void:
	_mat("bg_cream", PALETTE["bg_cream"], 0.92)
	_mat("counter_cream", PALETTE["counter_cream"], 0.82)
	_mat("oak", PALETTE["oak"], 0.78)
	_mat("oak_dark", PALETTE["oak_dark"], 0.82)
	_mat("tile_a", PALETTE["tile_a"], 0.88)
	_mat("tile_b", PALETTE["tile_b"], 0.88)
	_mat("grout", PALETTE["grout"], 0.90)
	_mat("espresso", PALETTE["espresso"], 0.65)
	_mat("espresso_light", PALETTE["espresso_light"], 0.68)
	_mat("mint", PALETTE["mint"], 0.62)
	_mat("mint_dark", PALETTE["mint_dark"], 0.65)
	_mat("coral", PALETTE["coral"], 0.62)
	_mat("milk_white", PALETTE["milk_white"], 0.58)
	_mat("gold", PALETTE["gold"], 0.45, PALETTE["gold"], 0.55)
	_mat("pot_terra", PALETTE["pot_terra"], 0.78)
	_mat("leaf_green", PALETTE["leaf_green"], 0.72)
	_mat("cookie_base", PALETTE["cookie_base"], 0.8)
	_mat("skin", PALETTE["skin"], 0.72)
	_mat("hair_dark", PALETTE["hair_dark"], 0.75)
	_mat("hair_brown", PALETTE["hair_brown"], 0.75)
	_mat("shirt_coral", PALETTE["shirt_coral"], 0.78)
	_mat("shirt_cream", PALETTE["shirt_cream"], 0.78)
	_mat("shirt_mint", PALETTE["shirt_mint"], 0.78)
	_mat("pants_dark", PALETTE["pants_dark"], 0.82)
	_mat("pants_khaki", PALETTE["pants_khaki"], 0.82)
	_mat("tray_gray", PALETTE["tray_gray"], 0.72)
	_mat("berry_red", PALETTE["berry_red"], 0.55)
	_mat("trash_dark", PALETTE["trash_dark"], 0.70)

	var steam_mat := StandardMaterial3D.new()
	steam_mat.albedo_color = Color(1.0, 0.99, 0.97, 0.85)
	steam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steam_mat.roughness = 0.9
	steam_mat.emission_enabled = true
	steam_mat.emission = Color("#FFFDF9")
	steam_mat.emission_energy_multiplier = 0.25
	_materials["steam"] = steam_mat


func _build_environment_and_camera() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = PALETTE["bg_cream"]
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#FFEEDB")
	env.ambient_light_energy = 0.46

	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	add_child(world_env)

	var light := DirectionalLight3D.new()
	light.name = "SunLight"
	light.light_color = Color("#FFF3DF")
	light.light_energy = 0.82
	light.shadow_enabled = true
	light.shadow_bias = 0.03
	light.shadow_blur = 2.0
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	light.directional_shadow_max_distance = 45.0
	light.position = Vector3(-12.0, 18.0, 6.0)
	light.look_at_from_position(light.position, Vector3(0.0, 0.0, 0.0), Vector3.UP)
	add_child(light)

	camera = Camera3D.new()
	camera.name = "OrthoCamera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 13.8
	camera.near = 0.5
	camera.far = 65.0
	camera.position = CAMERA_BASE_POS
	camera.look_at_from_position(camera.position, CAMERA_LOOK_TARGET, Vector3.UP)
	camera.current = true
	add_child(camera)


func _add_box(parent: Node3D, node_name: String, size: Vector3, pos: Vector3, mat_key: String, rot_deg: Vector3 = Vector3.ZERO, no_shadow: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = _materials[mat_key]
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if no_shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_cyl(parent: Node3D, node_name: String, top_r: float, bot_r: float, height: float, pos: Vector3, mat_key: String, rot_deg: Vector3 = Vector3.ZERO, no_shadow: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var cyl := CylinderMesh.new()
	cyl.top_radius = top_r
	cyl.bottom_radius = bot_r
	cyl.height = height
	cyl.radial_segments = 10
	mi.mesh = cyl
	mi.material_override = _materials[mat_key]
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if no_shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_sphere(parent: Node3D, node_name: String, radius: float, pos: Vector3, mat_key: String, scale_vec: Vector3 = Vector3.ONE, no_shadow: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var sph := SphereMesh.new()
	sph.radius = radius
	sph.height = radius * 2.0
	sph.radial_segments = 10
	sph.rings = 6
	mi.mesh = sph
	mi.material_override = _materials[mat_key]
	mi.position = pos
	mi.scale = scale_vec
	if no_shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_capsule(parent: Node3D, node_name: String, radius: float, height: float, pos: Vector3, mat_key: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var cap := CapsuleMesh.new()
	cap.radius = radius
	cap.height = height
	cap.radial_segments = 10
	cap.rings = 5
	mi.mesh = cap
	mi.material_override = _materials[mat_key]
	mi.position = pos
	parent.add_child(mi)
	return mi


func _build_cafe_structure() -> void:
	var structure := Node3D.new()
	structure.name = "CafeStructure"
	add_child(structure)

	_add_box(structure, "OuterStudioGround", Vector3(42.0, 0.2, 42.0), Vector3(0.0, -0.45, 0.0), "bg_cream", Vector3.ZERO, true)
	_add_box(structure, "CafePlatformBase", Vector3(13.8, 0.34, 13.8), Vector3(-0.2, -0.18, -0.4), "oak", Vector3.ZERO, true)
	_add_box(structure, "CafeFloorMain", Vector3(13.3, 0.08, 13.3), Vector3(-0.2, -0.02, -0.4), "grout", Vector3.ZERO, true)

	for ix in range(6):
		for iz in range(6):
			var tx := -3.5 + float(ix) * 1.32
			var tz := -3.7 + float(iz) * 1.48
			var tile_mat := "tile_a" if ((ix + iz) % 2 == 0) else "tile_b"
			_add_box(structure, "Tile_%d_%d" % [ix, iz], Vector3(1.22, 0.04, 1.38), Vector3(tx, 0.03, tz), tile_mat, Vector3.ZERO, true)

	# Walls
	_add_box(structure, "WallLeft", Vector3(0.38, 2.3, 12.2), Vector3(-6.45, 1.15, -0.6), "counter_cream")
	_add_box(structure, "WallLeftCap", Vector3(0.46, 0.16, 12.3), Vector3(-6.45, 2.35, -0.6), "oak")
	_add_box(structure, "WallRight", Vector3(12.2, 2.3, 0.38), Vector3(-0.5, 1.15, -6.55), "counter_cream")
	_add_box(structure, "WallRightCap", Vector3(12.3, 0.16, 0.46), Vector3(-0.5, 2.35, -6.55), "oak")

	# Back-left counter (ingredients)
	_add_box(structure, "CounterLeftBody", Vector3(2.0, 1.08, 9.6), Vector3(-5.15, 0.54, -0.1), "oak")
	_add_box(structure, "CounterLeftTop", Vector3(2.14, 0.14, 9.75), Vector3(-5.15, 1.12, -0.1), "counter_cream")
	for i in range(4):
		var cz := -3.4 + float(i) * 2.2
		_add_box(structure, "LeftDoor_%d" % i, Vector3(0.08, 0.72, 1.8), Vector3(-4.13, 0.52, cz), "oak_dark")
		_add_sphere(structure, "LeftKnob_%d" % i, 0.055, Vector3(-4.07, 0.62, cz - 0.5), "oak")

	# Back-right counter (coffee grinder & espresso station)
	_add_box(structure, "CounterBackBody", Vector3(10.6, 1.08, 2.0), Vector3(-0.1, 0.54, -5.2), "oak")
	_add_box(structure, "CounterBackTop", Vector3(10.75, 0.14, 2.14), Vector3(-0.1, 1.12, -5.2), "counter_cream")
	for i in range(4):
		var cx := -3.3 + float(i) * 2.15
		_add_box(structure, "BackDoor_%d" % i, Vector3(1.8, 0.72, 0.08), Vector3(cx, 0.52, -4.18), "oak_dark")
		_add_sphere(structure, "BackKnob_%d" % i, 0.055, Vector3(cx - 0.5, 0.62, -4.12), "oak")

	# Front-right Service Counter
	_add_box(structure, "CounterServiceBody", Vector3(1.85, 1.08, 8.6), Vector3(4.55, 0.54, -1.6), "oak")
	_add_box(structure, "CounterServiceTop", Vector3(2.0, 0.14, 8.75), Vector3(4.55, 1.12, -1.6), "counter_cream")
	for i in range(3):
		var sz := -3.4 + float(i) * 2.2
		_add_box(structure, "ServiceDoor_%d" % i, Vector3(0.08, 0.72, 1.8), Vector3(5.5, 0.52, sz), "oak_dark")


func _create_highlight_ring(parent: Node3D, node_name: String, pos: Vector3, radius: float = 0.95, col: Color = Color("#6FD6B3")) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.09
	torus.outer_radius = radius
	torus.rings = 14
	torus.ring_segments = 6
	mi.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 0.85
	mat.roughness = 0.4
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.visible = false
	parent.add_child(mi)
	return mi


func _build_stations_and_props() -> void:
	var stations := Node3D.new()
	stations.name = "Stations"
	add_child(stations)

	# 1. Coffee Beans Bin (-5.05, 1.2, 3.1)
	var beans_node := Node3D.new()
	beans_node.name = "BinBeans"
	beans_node.position = Vector3(-5.05, 1.2, 3.1)
	stations.add_child(beans_node)
	_add_box(beans_node, "CrateBase", Vector3(1.15, 0.35, 1.45), Vector3(0, 0.17, 0), "oak_dark", Vector3(0, 0, -10))
	_add_box(beans_node, "CrateInner", Vector3(1.0, 0.28, 1.3), Vector3(0, 0.24, 0), "espresso", Vector3(0, 0, -10))
	for row in range(3):
		for col in range(4):
			var bx := -0.32 + float(row) * 0.32
			var bz := -0.44 + float(col) * 0.29
			_add_sphere(beans_node, "Bean_%d_%d" % [row, col], 0.12, Vector3(bx, 0.37 - bx * 0.16, bz), "espresso", Vector3(1.2, 0.72, 0.85), true)
	station_highlights["bin_beans"] = _create_highlight_ring(stations, "HL_Beans", Vector3(-3.3, 0.06, 3.1), 0.72)

	# 2. Milk Pitcher Station (-5.05, 1.2, 0.9)
	var milk_node := Node3D.new()
	milk_node.name = "BinMilk"
	milk_node.position = Vector3(-5.05, 1.2, 0.9)
	stations.add_child(milk_node)
	_add_box(milk_node, "MilkCoaster", Vector3(1.0, 0.12, 1.0), Vector3(0, 0.06, 0), "tray_gray")
	_add_cyl(milk_node, "PitcherBody", 0.23, 0.33, 0.66, Vector3(0, 0.43, 0), "milk_white")
	_add_cyl(milk_node, "PitcherNeck", 0.27, 0.21, 0.2, Vector3(0, 0.8, 0), "milk_white")
	_add_box(milk_node, "PitcherHandle", Vector3(0.14, 0.34, 0.08), Vector3(0.27, 0.5, 0), "milk_white")
	station_highlights["bin_milk"] = _create_highlight_ring(stations, "HL_Milk", Vector3(-3.3, 0.06, 0.9), 0.72)

	# 3. Cookie Tray (-5.05, 1.2, -1.3)
	var cookie_node := Node3D.new()
	cookie_node.name = "BinCookie"
	cookie_node.position = Vector3(-5.05, 1.2, -1.3)
	stations.add_child(cookie_node)
	_add_box(cookie_node, "Tray", Vector3(1.2, 0.1, 1.5), Vector3(0, 0.05, 0), "tray_gray")
	for r in range(2):
		for c in range(3):
			var cx := -0.28 + float(r) * 0.56
			var cz := -0.44 + float(c) * 0.44
			_add_cyl(cookie_node, "CookieBase_%d_%d" % [r, c], 0.19, 0.21, 0.1, Vector3(cx, 0.14, cz), "cookie_base", Vector3.ZERO, true)
			_add_cyl(cookie_node, "CookieFrost_%d_%d" % [r, c], 0.16, 0.17, 0.05, Vector3(cx, 0.19, cz), "coral", Vector3.ZERO, true)
			_add_sphere(cookie_node, "ChipA_%d_%d" % [r, c], 0.03, Vector3(cx - 0.05, 0.22, cz + 0.04), "espresso", Vector3.ONE, true)
			_add_sphere(cookie_node, "ChipB_%d_%d" % [r, c], 0.03, Vector3(cx + 0.06, 0.22, cz - 0.03), "espresso", Vector3.ONE, true)
	station_highlights["bin_cookie"] = _create_highlight_ring(stations, "HL_Cookie", Vector3(-3.3, 0.06, -1.3), 0.72)

	# 4. Pastry Display Stand (-5.05, 1.2, -3.5) — active on Day 2 & Day 3
	pastry_station_node = Node3D.new()
	pastry_station_node.name = "BinPastry"
	pastry_station_node.position = Vector3(-5.05, 1.2, -3.5)
	stations.add_child(pastry_station_node)
	_add_cyl(pastry_station_node, "StandFoot", 0.2, 0.3, 0.14, Vector3(0, 0.07, 0), "tray_gray")
	_add_cyl(pastry_station_node, "StandPlate", 0.65, 0.6, 0.08, Vector3(0, 0.18, 0), "milk_white")
	for idx in range(3):
		var ang := deg_to_rad(float(idx) * 120.0 + 30.0)
		var px := cos(ang) * 0.26
		var pz := sin(ang) * 0.26
		_add_box(pastry_station_node, "CakeBase_%d" % idx, Vector3(0.32, 0.22, 0.26), Vector3(px, 0.33, pz), "cookie_base", Vector3(0, -rad_to_deg(ang), 0))
		_add_box(pastry_station_node, "CakeCream_%d" % idx, Vector3(0.33, 0.08, 0.27), Vector3(px, 0.36, pz), "milk_white", Vector3(0, -rad_to_deg(ang), 0))
		_add_box(pastry_station_node, "CakeFrost_%d" % idx, Vector3(0.33, 0.07, 0.27), Vector3(px, 0.45, pz), "coral", Vector3(0, -rad_to_deg(ang), 0))
		_add_sphere(pastry_station_node, "CakeBerry_%d" % idx, 0.065, Vector3(px, 0.53, pz), "berry_red")
	station_highlights["bin_pastry"] = _create_highlight_ring(stations, "HL_Pastry", Vector3(-3.3, 0.06, -3.5), 0.72)

	# 5. Corner Potted Plant
	var plant := Node3D.new()
	plant.name = "CornerPlant"
	plant.position = Vector3(-5.25, 1.2, -5.3)
	stations.add_child(plant)
	_add_cyl(plant, "Pot", 0.4, 0.28, 0.54, Vector3(0, 0.27, 0), "pot_terra")
	_add_cyl(plant, "Soil", 0.35, 0.35, 0.06, Vector3(0, 0.52, 0), "espresso")
	for l in range(5):
		var ang := deg_to_rad(float(l) * 72.0)
		var leaf := _add_sphere(plant, "Leaf_%d" % l, 0.21, Vector3(cos(ang) * 0.21, 0.76 + float(l % 2) * 0.12, sin(ang) * 0.21), "leaf_green", Vector3(1.2, 0.45, 0.75))
		leaf.rotation_degrees = Vector3(22, -rad_to_deg(ang), 12)

	# 6. Coffee Grinder Prop (-2.65, 1.2, -5.1)
	var grinder := Node3D.new()
	grinder.name = "CoffeeGrinder"
	grinder.position = Vector3(-2.65, 1.2, -5.1)
	stations.add_child(grinder)
	_add_box(grinder, "GrinderBase", Vector3(0.95, 0.18, 0.95), Vector3(0, 0.09, 0), "espresso")
	_add_box(grinder, "GrinderBody", Vector3(0.74, 0.92, 0.74), Vector3(0, 0.62, -0.04), "espresso_light")
	_add_cyl(grinder, "GrinderHopper", 0.42, 0.2, 0.5, Vector3(0, 1.32, -0.04), "espresso")
	_add_cyl(grinder, "GrinderCap", 0.44, 0.44, 0.08, Vector3(0, 1.6, -0.04), "espresso")

	# 7. Espresso / Brew Station (-0.2, 1.2, -5.1)
	var brew_node := Node3D.new()
	brew_node.name = "BrewStation"
	brew_node.position = Vector3(-0.2, 1.2, -5.1)
	stations.add_child(brew_node)
	_add_box(brew_node, "DripTray", Vector3(1.9, 0.14, 1.15), Vector3(0, 0.07, 0.18), "tray_gray")
	_add_box(brew_node, "MachineBack", Vector3(1.9, 1.25, 0.85), Vector3(0, 0.70, -0.15), "espresso")
	_add_box(brew_node, "MachineTop", Vector3(1.94, 0.22, 1.15), Vector3(0, 1.38, 0.0), "espresso_light")
	_add_box(brew_node, "GroupHead", Vector3(0.95, 0.28, 0.45), Vector3(0.05, 1.06, 0.40), "espresso_light")
	_add_cyl(brew_node, "Portafilter", 0.14, 0.12, 0.18, Vector3(0.05, 0.82, 0.42), "espresso")
	_add_box(brew_node, "PortafilterHandle", Vector3(0.1, 0.09, 0.45), Vector3(0.05, 0.82, 0.7), "espresso_light")
	_add_cyl(brew_node, "UnderCup", 0.15, 0.12, 0.2, Vector3(0.05, 0.24, 0.42), "milk_white")

	var ring_root := Node3D.new()
	ring_root.name = "ProgressRing"
	ring_root.position = Vector3(0.05, 1.08, 0.66)
	brew_node.add_child(ring_root)
	_add_cyl(ring_root, "RingBack", 0.36, 0.36, 0.04, Vector3(0, 0, -0.02), "counter_cream", Vector3(90, 0, 0))
	_add_cyl(ring_root, "RingInner", 0.21, 0.21, 0.05, Vector3(0, 0, -0.01), "espresso", Vector3(90, 0, 0))
	for s in range(16):
		var angle := (float(s) / 16.0) * TAU - PI * 0.5
		var seg := MeshInstance3D.new()
		seg.name = "RingSeg_%d" % s
		var seg_box := BoxMesh.new()
		seg_box.size = Vector3(0.09, 0.12, 0.06)
		seg.mesh = seg_box
		var seg_mat := StandardMaterial3D.new()
		seg_mat.albedo_color = PALETTE["mint"]
		seg_mat.emission_enabled = true
		seg_mat.emission = PALETTE["mint"]
		seg_mat.emission_energy_multiplier = 1.1
		seg.material_override = seg_mat
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		seg.position = Vector3(cos(angle) * 0.28, -sin(angle) * 0.28, 0.02)
		seg.rotation = Vector3(0.0, 0.0, -angle)
		seg.visible = false
		ring_root.add_child(seg)
		brew_ring_segments.append(seg)

	brew_ingredient_beans = Node3D.new()
	brew_ingredient_beans.name = "PlacedBeans"
	brew_ingredient_beans.position = Vector3(-0.55, 0.22, 0.42)
	brew_ingredient_beans.visible = false
	brew_node.add_child(brew_ingredient_beans)
	_add_sphere(brew_ingredient_beans, "B1", 0.11, Vector3(-0.06, 0.04, 0.0), "espresso", Vector3(1.2, 0.7, 0.8))
	_add_sphere(brew_ingredient_beans, "B2", 0.11, Vector3(0.07, 0.04, 0.05), "espresso", Vector3(1.2, 0.7, 0.8))

	brew_ingredient_milk = Node3D.new()
	brew_ingredient_milk.name = "PlacedMilk"
	brew_ingredient_milk.position = Vector3(-0.55, 0.14, 0.42)
	brew_ingredient_milk.visible = false
	brew_node.add_child(brew_ingredient_milk)
	_add_cyl(brew_ingredient_milk, "MiniPitcher", 0.12, 0.16, 0.34, Vector3(0, 0.17, 0), "milk_white")

	brew_ready_cup = Node3D.new()
	brew_ready_cup.name = "ReadyCup"
	brew_ready_cup.position = Vector3(0.58, 0.14, 0.46)
	brew_ready_cup.visible = false
	brew_node.add_child(brew_ready_cup)
	_add_cyl(brew_ready_cup, "Cup", 0.18, 0.14, 0.28, Vector3(0, 0.14, 0), "milk_white")
	_add_cyl(brew_ready_cup, "Crema", 0.15, 0.15, 0.04, Vector3(0, 0.27, 0), "espresso_light")

	var shared_steam_mesh := SphereMesh.new()
	shared_steam_mesh.radius = 0.16
	shared_steam_mesh.height = 0.32
	shared_steam_mesh.radial_segments = 8
	shared_steam_mesh.rings = 5
	for p in range(4):
		var puff := MeshInstance3D.new()
		puff.name = "SteamPuff_%d" % p
		puff.mesh = shared_steam_mesh
		puff.material_override = _materials["steam"]
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.position = Vector3(0.1, 1.5 + float(p) * 0.42, 0.05)
		puff.visible = false
		brew_node.add_child(puff)
		steam_puffs.append(puff)
		steam_phases.append(float(p) * 0.25)

	station_highlights["brew_station"] = _create_highlight_ring(stations, "HL_Brew", Vector3(-0.2, 0.06, -3.2), 0.82)

	# 8. Decorative Cups
	var cups_prop := Node3D.new()
	cups_prop.name = "CounterCups"
	cups_prop.position = Vector3(3.1, 1.2, -5.0)
	stations.add_child(cups_prop)
	_add_cyl(cups_prop, "CupStackA", 0.16, 0.13, 0.55, Vector3(0.6, 0.28, -0.1), "counter_cream")
	_add_cyl(cups_prop, "CupStackB", 0.16, 0.13, 0.45, Vector3(1.05, 0.23, 0.1), "oak")
	_add_cyl(cups_prop, "SmallCup", 0.14, 0.11, 0.2, Vector3(-0.1, 0.1, 0.2), "oak")

	# 9. Service Counter Props & Sparkle Star
	var service_props := Node3D.new()
	service_props.name = "ServiceProps"
	service_props.position = Vector3(4.55, 1.2, 0.0)
	stations.add_child(service_props)
	_add_cyl(service_props, "Saucer1", 0.24, 0.2, 0.05, Vector3(-0.1, 0.03, 1.35), "counter_cream", Vector3.ZERO, true)
	_add_cyl(service_props, "Cup1", 0.14, 0.11, 0.2, Vector3(-0.1, 0.14, 1.35), "espresso_light", Vector3.ZERO, true)
	_add_cyl(service_props, "Saucer2", 0.24, 0.2, 0.05, Vector3(0.15, 0.03, -2.0), "counter_cream", Vector3.ZERO, true)
	_add_cyl(service_props, "Cup2", 0.14, 0.11, 0.2, Vector3(0.15, 0.14, -2.0), "espresso_light", Vector3.ZERO, true)

	service_star = Node3D.new()
	service_star.name = "ServiceStar"
	service_star.position = Vector3(4.55, 1.48, 0.15)
	stations.add_child(service_star)
	_add_box(service_star, "StarA", Vector3(0.42, 0.12, 0.14), Vector3.ZERO, "coral", Vector3(0, 45, 0))
	_add_box(service_star, "StarB", Vector3(0.14, 0.12, 0.42), Vector3.ZERO, "coral", Vector3(0, 45, 0))

	station_highlights["service_counter"] = _create_highlight_ring(stations, "HL_Service", Vector3(2.8, 0.06, 0.2), 0.85)

	# 10. 3D Trash Bin (Çöp Kutusu) — accessible near front-right corner to discard unwanted items
	var trash_node := Node3D.new()
	trash_node.name = "TrashBin"
	trash_node.position = Vector3(3.15, 0.0, 4.55)
	stations.add_child(trash_node)
	_add_cyl(trash_node, "TrashBody", 0.44, 0.36, 0.86, Vector3(0, 0.43, 0), "trash_dark")
	_add_cyl(trash_node, "TrashRim", 0.48, 0.45, 0.12, Vector3(0, 0.88, 0), "berry_red", Vector3.ZERO, true)
	_add_box(trash_node, "TrashLid", Vector3(0.56, 0.08, 0.36), Vector3(0.06, 0.99, -0.06), "berry_red", Vector3(-18, 0, 0), true)
	var trash_lbl := Label3D.new()
	trash_lbl.name = "TrashLabel"
	trash_lbl.text = "ÇÖP"
	trash_lbl.font_size = 56
	trash_lbl.outline_size = 12
	trash_lbl.modulate = PALETTE["milk_white"]
	trash_lbl.outline_modulate = PALETTE["espresso"]
	trash_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	trash_lbl.no_depth_test = true
	trash_lbl.position = Vector3(0, 1.42, 0)
	trash_node.add_child(trash_lbl)
	station_highlights["trash_bin"] = _create_highlight_ring(stations, "HL_Trash", Vector3(2.6, 0.06, 4.15), 0.72, PALETTE["berry_red"])


func _build_powerup_and_particles() -> void:
	# Collectible Golden Bean (Turbo Power-Up)
	powerup_node = Node3D.new()
	powerup_node.name = "GoldenPowerup"
	powerup_node.visible = false
	add_child(powerup_node)

	var pu_ring := _create_highlight_ring(powerup_node, "PowerupRing", Vector3(0, 0.08, 0), 0.65, PALETTE["gold"])
	pu_ring.visible = true
	_add_sphere(powerup_node, "GoldBean", 0.28, Vector3(0, 0.72, 0), "gold", Vector3(1.15, 0.85, 0.78))
	_add_box(powerup_node, "StarH", Vector3(0.56, 0.12, 0.12), Vector3(0, 0.72, 0), "gold", Vector3(0, 45, 0))
	_add_box(powerup_node, "StarV", Vector3(0.12, 0.12, 0.56), Vector3(0, 0.72, 0), "gold", Vector3(0, 45, 0))

	# 3D Success Confetti Burst Pool (shared low-poly mesh, no shadows)
	var burst_root := Node3D.new()
	burst_root.name = "BurstParticles"
	add_child(burst_root)
	var shared_burst_mesh := SphereMesh.new()
	shared_burst_mesh.radius = 0.11
	shared_burst_mesh.height = 0.22
	shared_burst_mesh.radial_segments = 8
	shared_burst_mesh.rings = 5
	var colors := ["gold", "mint", "coral", "milk_white"]
	for i in range(14):
		var sp := MeshInstance3D.new()
		sp.name = "Confetti_%d" % i
		sp.mesh = shared_burst_mesh
		sp.material_override = _materials[colors[i % colors.size()]]
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp.visible = false
		burst_root.add_child(sp)
		burst_nodes.append(sp)
		burst_vels.append(Vector3.ZERO)


func _build_customers() -> void:
	var customers := Node3D.new()
	customers.name = "Customers"
	add_child(customers)

	var specs := [
		{"pos": Vector3(6.6, 0.0, 1.35), "hair": "hair_dark", "shirt": "shirt_coral", "pants": "pants_dark"},
		{"pos": Vector3(6.6, 0.0, -0.85), "hair": "hair_brown", "shirt": "shirt_cream", "pants": "pants_khaki"},
		{"pos": Vector3(6.6, 0.0, -3.05), "hair": "hair_dark", "shirt": "shirt_mint", "pants": "pants_dark"},
	]
	for idx in range(specs.size()):
		var sp: Dictionary = specs[idx]
		var cust := Node3D.new()
		cust.name = "Customer_%d" % idx
		cust.position = sp["pos"]
		cust.rotation_degrees = Vector3(0, -90, 0)
		customers.add_child(cust)

		_add_capsule(cust, "LegL", 0.14, 0.5, Vector3(-0.16, 0.28, 0), sp["pants"])
		_add_capsule(cust, "LegR", 0.14, 0.5, Vector3(0.16, 0.28, 0), sp["pants"])
		_add_capsule(cust, "Torso", 0.36, 0.82, Vector3(0, 0.85, 0), sp["shirt"])
		_add_capsule(cust, "ArmL", 0.12, 0.45, Vector3(-0.42, 0.85, 0.06), sp["shirt"])
		_add_capsule(cust, "ArmR", 0.12, 0.45, Vector3(0.42, 0.85, 0.06), sp["shirt"])
		_add_sphere(cust, "Head", 0.36, Vector3(0, 1.52, 0), "skin")
		_add_sphere(cust, "HairBack", 0.38, Vector3(0, 1.56, -0.06), sp["hair"], Vector3(1.02, 1.05, 1.0))
		_add_sphere(cust, "HairTop", 0.26, Vector3(0, 1.82, 0.04), sp["hair"], Vector3(1.15, 0.72, 1.2))
		customer_nodes.append(cust)


func _build_barista() -> void:
	barista_root = Node3D.new()
	barista_root.name = "BaristaBot"
	barista_root.position = Vector3(-0.2, 0.0, 0.6)
	add_child(barista_root)

	turbo_aura_ring = _create_highlight_ring(barista_root, "TurboAura", Vector3(0, 0.08, 0), 0.78, PALETTE["gold"])

	barista_body = Node3D.new()
	barista_body.name = "BodyVisual"
	barista_root.add_child(barista_body)

	_add_capsule(barista_body, "FootL", 0.13, 0.34, Vector3(-0.18, 0.19, 0), "mint_dark")
	_add_capsule(barista_body, "FootR", 0.13, 0.34, Vector3(0.18, 0.19, 0), "mint_dark")
	_add_capsule(barista_body, "Torso", 0.48, 1.24, Vector3(0, 0.86, 0), "mint")

	_add_sphere(barista_body, "EyeL", 0.055, Vector3(-0.14, 1.02, 0.46), "espresso")
	_add_sphere(barista_body, "EyeR", 0.055, Vector3(0.14, 1.02, 0.46), "espresso")
	_add_box(barista_body, "Smile", Vector3(0.11, 0.035, 0.04), Vector3(0, 0.94, 0.47), "espresso")

	_add_box(barista_body, "ApronFront", Vector3(0.62, 0.48, 0.12), Vector3(0, 0.62, 0.44), "milk_white")
	_add_cyl(barista_body, "ApronStrap", 0.505, 0.505, 0.09, Vector3(0, 0.82, 0), "milk_white")

	_add_cyl(barista_body, "HatBand", 0.28, 0.26, 0.24, Vector3(0, 1.56, 0), "milk_white")
	_add_sphere(barista_body, "HatPuffCenter", 0.28, Vector3(0, 1.76, 0), "milk_white")
	_add_sphere(barista_body, "HatPuffL", 0.21, Vector3(-0.18, 1.74, 0.06), "milk_white")
	_add_sphere(barista_body, "HatPuffR", 0.21, Vector3(0.18, 1.74, -0.05), "milk_white")

	_add_capsule(barista_body, "ArmL", 0.11, 0.42, Vector3(-0.5, 0.84, 0.22), "mint")
	_add_capsule(barista_body, "ArmR", 0.11, 0.42, Vector3(0.5, 0.84, 0.22), "mint")
	_add_cyl(barista_body, "CarryTray", 0.32, 0.28, 0.06, Vector3(0, 0.72, 0.66), "tray_gray")

	held_item_anchor = Node3D.new()
	held_item_anchor.name = "HeldItemAnchor"
	held_item_anchor.position = Vector3(0, 0.76, 0.66)
	barista_body.add_child(held_item_anchor)

	# 1) Held Beans
	var m_beans := Node3D.new()
	_add_sphere(m_beans, "B1", 0.12, Vector3(-0.07, 0.08, 0), "espresso", Vector3(1.25, 0.75, 0.85))
	_add_sphere(m_beans, "B2", 0.12, Vector3(0.08, 0.08, 0.04), "espresso", Vector3(1.25, 0.75, 0.85))
	_add_sphere(m_beans, "B3", 0.11, Vector3(0.0, 0.16, -0.03), "espresso", Vector3(1.25, 0.75, 0.85))
	held_item_anchor.add_child(m_beans)
	held_models["Kahve Çekirdeği"] = m_beans

	# 2) Held Milk
	var m_milk := Node3D.new()
	_add_cyl(m_milk, "Body", 0.14, 0.19, 0.36, Vector3(0, 0.18, 0), "milk_white")
	_add_cyl(m_milk, "Top", 0.16, 0.13, 0.1, Vector3(0, 0.39, 0), "milk_white")
	held_item_anchor.add_child(m_milk)
	held_models["Süt"] = m_milk

	# 3) Held Cookie
	var m_cookie := Node3D.new()
	_add_cyl(m_cookie, "Base", 0.21, 0.22, 0.09, Vector3(0, 0.05, 0), "cookie_base")
	_add_cyl(m_cookie, "Frost", 0.18, 0.19, 0.05, Vector3(0, 0.11, 0), "coral")
	_add_sphere(m_cookie, "Dot1", 0.035, Vector3(-0.06, 0.14, 0.04), "espresso")
	_add_sphere(m_cookie, "Dot2", 0.035, Vector3(0.06, 0.14, -0.04), "espresso")
	held_item_anchor.add_child(m_cookie)
	held_models["Kurabiye"] = m_cookie

	# 4) Held Pastry (Cake Slice)
	var m_pastry := Node3D.new()
	_add_cyl(m_pastry, "Plate", 0.24, 0.2, 0.04, Vector3(0, 0.02, 0), "milk_white")
	_add_box(m_pastry, "Base", Vector3(0.28, 0.2, 0.22), Vector3(0, 0.14, 0), "cookie_base")
	_add_box(m_pastry, "Cream", Vector3(0.29, 0.06, 0.23), Vector3(0, 0.17, 0), "milk_white")
	_add_box(m_pastry, "Frost", Vector3(0.29, 0.06, 0.23), Vector3(0, 0.25, 0), "coral")
	_add_sphere(m_pastry, "Berry", 0.06, Vector3(0, 0.32, 0), "berry_red")
	held_item_anchor.add_child(m_pastry)
	held_models["Pasta"] = m_pastry

	# 5) Held Espresso
	var m_esp := Node3D.new()
	_add_cyl(m_esp, "Saucer", 0.24, 0.2, 0.05, Vector3(0, 0.03, 0), "counter_cream")
	_add_cyl(m_esp, "Cup", 0.15, 0.12, 0.22, Vector3(0, 0.15, 0), "milk_white")
	_add_cyl(m_esp, "Liquid", 0.12, 0.12, 0.04, Vector3(0, 0.25, 0), "espresso")
	held_item_anchor.add_child(m_esp)
	held_models["Espresso"] = m_esp

	# 6) Held Latte
	var m_latte := Node3D.new()
	_add_cyl(m_latte, "Saucer", 0.25, 0.21, 0.05, Vector3(0, 0.03, 0), "counter_cream")
	_add_cyl(m_latte, "Cup", 0.18, 0.14, 0.28, Vector3(0, 0.18, 0), "milk_white")
	_add_cyl(m_latte, "Foam", 0.16, 0.16, 0.04, Vector3(0, 0.31, 0), "oak")
	_add_sphere(m_latte, "LatteHeart", 0.06, Vector3(0, 0.33, 0), "milk_white", Vector3(1.1, 0.35, 1.1))
	held_item_anchor.add_child(m_latte)
	held_models["Latte"] = m_latte

	# 7) Held Kapuçino (fluffy foam dome + cocoa sprinkle)
	var m_cap := Node3D.new()
	_add_cyl(m_cap, "Saucer", 0.25, 0.21, 0.05, Vector3(0, 0.03, 0), "counter_cream")
	_add_cyl(m_cap, "Cup", 0.18, 0.14, 0.28, Vector3(0, 0.18, 0), "coral")
	_add_sphere(m_cap, "FoamDome", 0.17, Vector3(0, 0.33, 0), "milk_white", Vector3(1.0, 0.72, 1.0))
	_add_sphere(m_cap, "CocoaDust", 0.065, Vector3(0, 0.43, 0), "espresso", Vector3(1.2, 0.4, 1.2))
	held_item_anchor.add_child(m_cap)
	held_models["Kapuçino"] = m_cap

	for k in held_models.keys():
		held_models[k].visible = false


func trigger_customer_pop() -> void:
	for i in range(customer_pop_timers.size()):
		customer_pop_timers[i] = 0.55 - float(i) * 0.06


func trigger_confetti_burst(origin: Vector3 = Vector3(4.55, 1.65, 0.15)) -> void:
	burst_life = 0.85
	for i in range(burst_nodes.size()):
		var sp := burst_nodes[i]
		sp.position = origin
		sp.scale = Vector3.ONE
		sp.visible = true
		var ang := (float(i) / float(burst_nodes.size())) * TAU + _rng.randf_range(-0.2, 0.2)
		var spd := _rng.randf_range(1.6, 3.2)
		burst_vels[i] = Vector3(cos(ang) * spd, _rng.randf_range(2.8, 4.8), sin(ang) * spd)


func trigger_camera_shake(intensity: float = 0.18, duration: float = 0.18) -> void:
	_shake_intensity = maxf(_shake_intensity, intensity)
	_shake_timer = maxf(_shake_timer, duration)


func sync_visuals(rules: CafeRules, is_moving: bool, delta: float) -> void:
	_time_acc += delta

	# Camera shake recovery
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		var amp := _shake_intensity * (_shake_timer / 0.18)
		var offset := Vector3(_rng.randf_range(-amp, amp), _rng.randf_range(-amp, amp), 0.0)
		camera.position = CAMERA_BASE_POS + offset
		if _shake_timer <= 0.0:
			_shake_intensity = 0.0
			camera.position = CAMERA_BASE_POS
	else:
		camera.position = CAMERA_BASE_POS

	# Pastry station visibility by level
	pastry_station_node.visible = bool(rules.get_level_config()["has_pastry"])

	# 3rd customer visibility on Day 3
	if customer_nodes.size() >= 3:
		customer_nodes[2].visible = (rules.current_level >= 3)

	# Barista position, rotation, walk bob & turbo aura
	barista_root.position = rules.barista_pos
	barista_root.rotation.y = lerp_angle(barista_root.rotation.y, rules.barista_facing, minf(1.0, delta * 14.0))
	turbo_aura_ring.visible = (rules.turbo_timer > 0.0)
	if turbo_aura_ring.visible:
		turbo_aura_ring.rotation.y = _time_acc * 3.5

	if is_moving:
		var spd_mul := 1.35 if rules.turbo_timer > 0.0 else 1.0
		_walk_phase += delta * 14.0 * spd_mul
		barista_body.position.y = absf(sin(_walk_phase)) * 0.08
		barista_body.rotation.z = sin(_walk_phase) * 0.06
	else:
		barista_body.position.y = sin(_time_acc * 3.0) * 0.02
		barista_body.rotation.z = lerpf(barista_body.rotation.z, 0.0, minf(1.0, delta * 10.0))

	for key in held_models.keys():
		held_models[key].visible = (rules.held_item == key)

	# Collectible power-up visual
	powerup_node.visible = rules.powerup_active
	if powerup_node.visible:
		powerup_node.position = rules.powerup_pos
		powerup_node.rotation.y = _time_acc * 2.4
		powerup_node.position.y = sin(_time_acc * 4.2) * 0.1

	# Nearest station highlight
	var nearest := rules.get_nearest_station() if rules.phase == CafeRules.Phase.PLAYING else ""
	for st_id in station_highlights.keys():
		var ring: MeshInstance3D = station_highlights[st_id]
		ring.visible = (st_id == nearest)
		if ring.visible:
			var pulse := 1.0 + sin(_time_acc * 6.0) * 0.06
			ring.scale = Vector3(pulse, 1.0, pulse)

	# Brew station progress ring & ingredients & ready cup
	var prog := rules.get_brew_progress()
	var active_segs := int(round(prog * float(brew_ring_segments.size())))
	for i in range(brew_ring_segments.size()):
		var seg := brew_ring_segments[i]
		seg.visible = (rules.station_brewing or rules.station_finished_drink != "") and (i < active_segs)
		if seg.visible:
			var mat := seg.material_override as StandardMaterial3D
			var col: Color = PALETTE["gold"] if rules.station_finished_drink != "" else PALETTE["mint"].lerp(PALETTE["coral"], prog)
			mat.albedo_color = col
			mat.emission = col

	brew_ingredient_beans.visible = rules.station_ingredients.has("Kahve Çekirdeği") or rules.station_brewing
	brew_ingredient_milk.visible = rules.station_ingredients.has("Süt") or (rules.station_brewing and rules.station_brew_target != "Espresso")
	brew_ready_cup.visible = (rules.station_finished_drink != "")

	var show_steam := rules.station_brewing or (rules.station_finished_drink != "")
	for p in range(steam_puffs.size()):
		var puff := steam_puffs[p]
		puff.visible = show_steam
		if show_steam:
			steam_phases[p] = fmod(steam_phases[p] + delta * 0.7, 1.0)
			var ph := steam_phases[p]
			puff.position = Vector3(0.08 + sin(ph * TAU + float(p)) * 0.09, 1.55 + ph * 1.15, 0.05)
			var s := (1.0 - ph * 0.45) * (0.8 + 0.35 * sin(ph * PI))
			puff.scale = Vector3.ONE * s

	service_star.position.y = 1.48 + sin(_time_acc * 3.5) * 0.08
	service_star.rotation.y = _time_acc * 1.4

	# Customer happy pop animations
	for i in range(customer_nodes.size()):
		if customer_pop_timers[i] > 0.0:
			customer_pop_timers[i] = maxf(0.0, customer_pop_timers[i] - delta)
			var t := 1.0 - (customer_pop_timers[i] / 0.55)
			customer_nodes[i].position.y = absf(sin(t * PI * 2.0)) * 0.42
		else:
			customer_nodes[i].position.y = 0.0

	# Confetti burst particles update
	if burst_life > 0.0:
		burst_life = maxf(0.0, burst_life - delta)
		var sc := clampf(burst_life / 0.85, 0.0, 1.0)
		for i in range(burst_nodes.size()):
			burst_vels[i].y -= 9.5 * delta
			burst_nodes[i].position += burst_vels[i] * delta
			burst_nodes[i].scale = Vector3.ONE * sc
			if burst_life <= 0.0:
				burst_nodes[i].visible = false
