class_name MeshFactory
extends RefCounted


static func make_matte_material(color: Color, emission_color: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.86
	mat.metallic = 0.0
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission_color
		mat.emission_energy_multiplier = emission_energy
	return mat


static func build_parcel_node(parcel_id: String, scale_factor: float = 1.0) -> Node3D:
	var info: Dictionary = GameConstants.PARCEL_INFO[parcel_id]
	var base_col: Color = info["color"]
	var rib_col: Color = info["ribbon"]

	var root := Node3D.new()
	root.name = "Parcel_" + parcel_id
	root.scale = Vector3.ONE * scale_factor

	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(0.86, 0.72, 0.86)
	var box := MeshInstance3D.new()
	box.mesh = box_mesh
	box.material_override = make_matte_material(base_col)
	box.position = Vector3(0, 0.36, 0)
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(box)

	var rib_mat := make_matte_material(rib_col)
	var rib_x := MeshInstance3D.new()
	var rx_mesh := BoxMesh.new()
	rx_mesh.size = Vector3(0.90, 0.75, 0.16)
	rib_x.mesh = rx_mesh
	rib_x.material_override = rib_mat
	rib_x.position = Vector3(0, 0.365, 0)
	root.add_child(rib_x)

	var rib_z := MeshInstance3D.new()
	var rz_mesh := BoxMesh.new()
	rz_mesh.size = Vector3(0.16, 0.75, 0.90)
	rib_z.mesh = rz_mesh
	rib_z.material_override = rib_mat
	rib_z.position = Vector3(0, 0.365, 0)
	root.add_child(rib_z)

	# Small bow knot on top
	for offset_x: float in [-0.11, 0.11]:
		var knot := MeshInstance3D.new()
		var k_mesh := SphereMesh.new()
		k_mesh.radius = 0.11
		k_mesh.height = 0.16
		k_mesh.radial_segments = 8
		k_mesh.rings = 5
		knot.mesh = k_mesh
		knot.material_override = rib_mat
		knot.position = Vector3(offset_x, 0.78, 0)
		knot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(knot)

	return root


static func build_skiff_visuals() -> Dictionary:
	var root := Node3D.new()
	root.name = "SkiffVisuals"

	var hull_mat := make_matte_material(GameConstants.COL_SKIFF_HULL)
	var deck_mat := make_matte_material(GameConstants.COL_WOOD_LIGHT)
	var turq_mat := make_matte_material(GameConstants.COL_SKIFF_TURQUOISE)
	var sail_mat := make_matte_material(GameConstants.COL_SKIFF_SAIL)
	var gold_mat := make_matte_material(GameConstants.COL_GOLD, GameConstants.COL_GOLD, 0.45)

	# Tapered wooden hull (bow along -Z, stern along +Z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Profile stations: [z, half_width_top, half_width_bottom, y_top, y_bottom]
	var stations := [
		[-1.30, 0.04, 0.02, 0.30, -0.10],  # Bow tip
		[-0.75, 0.42, 0.24, 0.24, -0.18],  # Fore
		[0.00,  0.54, 0.34, 0.22, -0.20],  # Midship
		[0.75,  0.46, 0.28, 0.24, -0.18],  # Aft
		[1.12,  0.30, 0.18, 0.28, -0.12],  # Stern
	]

	for i: int in range(stations.size() - 1):
		var s0: Array = stations[i]
		var s1: Array = stations[i + 1]
		var tl0 := Vector3(-s0[1], s0[3], s0[0])
		var tr0 := Vector3(s0[1], s0[3], s0[0])
		var bl0 := Vector3(-s0[2], s0[4], s0[0])
		var br0 := Vector3(s0[2], s0[4], s0[0])

		var tl1 := Vector3(-s1[1], s1[3], s1[0])
		var tr1 := Vector3(s1[1], s1[3], s1[0])
		var bl1 := Vector3(-s1[2], s1[4], s1[0])
		var br1 := Vector3(s1[2], s1[4], s1[0])

		# Left side (-X)
		_add_quad(st, tl1, tl0, bl0, bl1)
		# Right side (+X)
		_add_quad(st, tr0, tr1, br1, br0)
		# Bottom
		_add_quad(st, bl0, br0, br1, bl1)

	# Bow cap & stern cap
	var sb: Array = stations[0]
	_add_quad(st, Vector3(-sb[1], sb[3], sb[0]), Vector3(sb[1], sb[3], sb[0]), Vector3(sb[2], sb[4], sb[0]), Vector3(-sb[2], sb[4], sb[0]))
	var ss: Array = stations[stations.size() - 1]
	_add_quad(st, Vector3(ss[1], ss[3], ss[0]), Vector3(-ss[1], ss[3], ss[0]), Vector3(-ss[2], ss[4], ss[0]), Vector3(ss[2], ss[4], ss[0]))

	st.generate_normals()
	var hull_mesh_inst := MeshInstance3D.new()
	hull_mesh_inst.mesh = st.commit()
	hull_mesh_inst.material_override = hull_mat
	hull_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(hull_mesh_inst)

	# Inner wooden deck
	var deck_st := SurfaceTool.new()
	deck_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(stations.size() - 1):
		var s0: Array = stations[i]
		var s1: Array = stations[i + 1]
		_add_quad(
			deck_st,
			Vector3(-s0[1] * 0.88, s0[3] - 0.06, s0[0]),
			Vector3(s0[1] * 0.88, s0[3] - 0.06, s0[0]),
			Vector3(s1[1] * 0.88, s1[3] - 0.06, s1[0]),
			Vector3(-s1[1] * 0.88, s1[3] - 0.06, s1[0])
		)
	deck_st.generate_normals()
	var deck_inst := MeshInstance3D.new()
	deck_inst.mesh = deck_st.commit()
	deck_inst.material_override = deck_mat
	root.add_child(deck_inst)

	# Turquoise gunwale rim tubes along left & right edges
	var rim_st := SurfaceTool.new()
	rim_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim_h := 0.09
	var rim_w := 0.09
	for i: int in range(stations.size() - 1):
		var s0: Array = stations[i]
		var s1: Array = stations[i + 1]
		for side: float in [-1.0, 1.0]:
			var p0 := Vector3(side * s0[1], s0[3] + 0.02, s0[0])
			var p1 := Vector3(side * s1[1], s1[3] + 0.02, s1[0])
			var o := Vector3(side * rim_w, 0, 0)
			var u := Vector3(0, rim_h, 0)
			if side > 0:
				_add_quad(rim_st, p0 + u, p1 + u, p1 + o + u, p0 + o + u)
				_add_quad(rim_st, p0 + o + u, p1 + o + u, p1 + o, p0 + o)
			else:
				_add_quad(rim_st, p1 + u, p0 + u, p0 + o + u, p1 + o + u)
				_add_quad(rim_st, p1 + o + u, p0 + o + u, p0 + o, p1 + o)
	rim_st.generate_normals()
	var rim_inst := MeshInstance3D.new()
	rim_inst.mesh = rim_st.commit()
	rim_inst.material_override = turq_mat
	rim_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(rim_inst)

	# Mast (slightly aft of cargo bay)
	var mast := MeshInstance3D.new()
	var mast_mesh := CylinderMesh.new()
	mast_mesh.top_radius = 0.045
	mast_mesh.bottom_radius = 0.06
	mast_mesh.height = 1.75
	mast_mesh.radial_segments = 10
	mast.mesh = mast_mesh
	mast.material_override = hull_mat
	mast.position = Vector3(0, 1.02, 0.25)
	mast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(mast)

	# Boom
	var boom := MeshInstance3D.new()
	var boom_mesh := CylinderMesh.new()
	boom_mesh.top_radius = 0.03
	boom_mesh.bottom_radius = 0.035
	boom_mesh.height = 0.95
	boom_mesh.radial_segments = 8
	boom.mesh = boom_mesh
	boom.material_override = hull_mat
	boom.rotation_degrees = Vector3(90, 0, 0)
	boom.position = Vector3(0, 0.56, 0.72)
	boom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(boom)

	# Cream triangular sail (in YZ plane with slight curve thickness)
	var sail_st := SurfaceTool.new()
	sail_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v_top := Vector3(0, 1.85, 0.25)
	var v_front := Vector3(0, 0.56, 0.27)
	var v_back := Vector3(0, 0.60, 1.15)
	var thickness := Vector3(0.03, 0, 0)
	# Right face
	sail_st.add_vertex(v_top + thickness)
	sail_st.add_vertex(v_back + thickness)
	sail_st.add_vertex(v_front + thickness)
	# Left face
	sail_st.add_vertex(v_top - thickness)
	sail_st.add_vertex(v_front - thickness)
	sail_st.add_vertex(v_back - thickness)
	sail_st.generate_normals()
	var sail := MeshInstance3D.new()
	sail.mesh = sail_st.commit()
	sail.material_override = sail_mat
	sail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(sail)

	# Bow lantern
	var lantern := MeshInstance3D.new()
	var l_mesh := SphereMesh.new()
	l_mesh.radius = 0.075
	l_mesh.height = 0.15
	l_mesh.radial_segments = 8
	l_mesh.rings = 5
	lantern.mesh = l_mesh
	lantern.material_override = gold_mat
	lantern.position = Vector3(0, 0.36, -1.16)
	lantern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(lantern)

	# Cargo mount slot (forward of mast)
	var cargo_slot := Node3D.new()
	cargo_slot.name = "CargoSlot"
	cargo_slot.position = Vector3(0, 0.18, -0.34)
	root.add_child(cargo_slot)

	return {"root": root, "cargo_slot": cargo_slot}


static func _add_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(d)
