extends SceneTree

const DriverRig = preload("res://src/kart/driver_rig.gd")
const ROBE_HEX := ["438d7b", "30558b", "a34030", "c8d8e8", "478478"]
const IRIS_HEX := ["22ab95", "548fe0", "ee8a37", "53bfde", "89b768"]
const BONE_LIST := [
	["Root", -1, Vector3(0, 0, 0)],
	["Hips", 0, Vector3(0, 0.64, 0.14)],
	["Spine", 1, Vector3(0, 0.20, -0.01)],
	["Chest", 2, Vector3(0, 0.24, -0.03)],
	["Neck", 3, Vector3(0, 0.28, -0.04)],
	["Head", 4, Vector3(0, 0.101, -0.02)],
	["LeftShoulder", 3, Vector3(-0.08, 0.23, 0.0)],
	["LeftUpperArm", 6, Vector3(-0.19, -0.01, 0.0)],
	["LeftLowerArm", 7, Vector3(-0.08, -0.27, -0.27)],
	["LeftHand", 8, Vector3(0.07, -0.01, -0.35)],
	["RightShoulder", 3, Vector3(0.08, 0.23, 0.0)],
	["RightUpperArm", 10, Vector3(0.19, -0.01, 0.0)],
	["RightLowerArm", 11, Vector3(0.08, -0.27, -0.27)],
	["RightHand", 12, Vector3(-0.07, -0.01, -0.35)],
	["LeftUpperLeg", 1, Vector3(-0.14, 0.0, -0.04)],
	["LeftLowerLeg", 14, Vector3(-0.05, 0.024, -0.475)],
	["LeftFoot", 15, Vector3(-0.01, -0.296, -0.35)],
	["RightUpperLeg", 1, Vector3(0.14, 0.0, -0.04)],
	["RightLowerLeg", 17, Vector3(0.05, 0.024, -0.475)],
	["RightFoot", 18, Vector3(0.01, -0.296, -0.35)],
	["Hair_Back_01", 5, Vector3(0.0, 0.21, 0.11)],
	["Hair_Back_02", 20, Vector3(0.0, -0.14, 0.13)],
	["Hair_Back_03", 21, Vector3(0.0, -0.15, 0.10)],
	["Hair_Back_04", 22, Vector3(0.0, -0.15, 0.08)],
	["Ribbon_L_01", 5, Vector3(-0.055, 0.22, 0.09)],
	["Ribbon_L_02", 24, Vector3(-0.045, -0.16, 0.10)],
	["Ribbon_L_03", 25, Vector3(-0.045, -0.16, 0.08)],
	["Ribbon_R_01", 5, Vector3(0.055, 0.22, 0.09)],
	["Ribbon_R_02", 27, Vector3(0.045, -0.16, 0.10)],
	["Ribbon_R_03", 28, Vector3(0.045, -0.16, 0.08)]
]


var costumes: Array


func _initialize():
	# Regenerate this intermediate mesh with Blender (tools/driver_costume.py).
	costumes = JSON.parse_string(FileAccess.get_file_as_string("res://.godot/costume.json"))
	assert(costumes.size() == DriverRig.DRIVER_FILES.size())
	DirAccess.make_dir_recursive_absolute("res://assets/characters/drivers")
	DirAccess.make_dir_recursive_absolute("res://assets/characters/crowns")
	var faces := Image.new()
	var err := faces.load_png_from_buffer(FileAccess.get_file_as_bytes("res://tools/faces.png"))
	assert(err == OK)
	var cloth := Image.new()
	err = cloth.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/world/filigree.png"))
	assert(err == OK)
	var side := cloth.get_width() / 2
	var silk_tex := ImageTexture.create_from_image(cloth.get_region(Rect2i(4, side + 4, side - 8, side - 8)))
	var hair_tex := ImageTexture.create_from_image(cloth.get_region(Rect2i(side + 4, side + 4, side - 8, side - 8)))
	var gold_tex := paint_gold_texture()
	for i in DriverRig.DRIVER_FILES.size():
		var face_tex := ImageTexture.create_from_image(faces.get_region(Rect2i(i % 3 * 512, i / 3 * 512, 512, 512)))
		var scene := build_driver_scene(i, face_tex, silk_tex, hair_tex, gold_tex)
		export_scene(scene, "res://assets/characters/drivers/%s.glb" % DriverRig.DRIVER_FILES[i])
		scene.free()
		print("Built driver: ", DriverRig.DRIVER_FILES[i])
	for crown_id in 2:
		var crown_scene := build_crown_scene(crown_id, gold_tex)
		var cname := "jade_pin" if crown_id == 0 else "gold_crown"
		export_scene(crown_scene, "res://assets/characters/crowns/%s.glb" % cname)
		crown_scene.free()
		print("Built crown: ", cname)
	print("CHARACTERS BUILT")
	quit()


func export_scene(node: Node3D, out_path: String):
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_scene(node, state)
	assert(err == OK, "GLTF append failed for %s: %s" % [out_path, err])
	var werr := doc.write_to_filesystem(state, out_path)
	assert(werr == OK, "GLTF write failed for %s: %s" % [out_path, werr])


func paint_gold_texture() -> ImageTexture:
	var s := 128
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			var v := 0.90 + 0.09 * sin(float(x) * 0.35 + float(y) * 0.12)
			img.set_pixel(x, y, Color(v, v * 0.96, v * 0.84, 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func make_mat(name: String, albedo: Color, rough: float, metal: float, tex: Texture2D = null) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.resource_name = name
	mat.albedo_color = albedo
	mat.albedo_texture = tex
	mat.roughness = rough
	mat.metallic = metal
	mat.metallic_specular = 0.14 if metal == 0.0 else 0.50
	return mat


func build_skeleton(root_node: Node3D) -> Dictionary:
	var skel := Skeleton3D.new()
	skel.name = "DriverRig"
	root_node.add_child(skel)
	skel.owner = root_node
	var map := {}
	for entry in BONE_LIST:
		var idx := skel.add_bone(entry[0])
		if entry[1] >= 0:
			skel.set_bone_parent(idx, entry[1])
		skel.set_bone_rest(idx, Transform3D(Basis.IDENTITY, entry[2]))
		map[entry[0]] = idx
	skel.reset_bone_poses()
	var socket := BoneAttachment3D.new()
	socket.name = "CrownSocket"
	socket.bone_name = "Head"
	skel.add_child(socket)
	socket.owner = root_node
	return {"skel": skel, "bones": map}


func _bone_rest_origins(skel: Skeleton3D) -> Array:
	var out := []
	out.resize(skel.get_bone_count())
	for i in skel.get_bone_count():
		var p := skel.get_bone_parent(i)
		var origin: Vector3 = skel.get_bone_rest(i).origin
		out[i] = origin if p < 0 else (out[p] + origin)
	return out


func _skin_vertex(st: SurfaceTool, bones: PackedInt32Array, weights: PackedFloat32Array):
	st.set_bones(bones)
	st.set_weights(weights)


func _emit_outward_tri(
	st: SurfaceTool,
	v0: Vector3, v1: Vector3, v2: Vector3,
	uv0: Vector2, uv1: Vector2, uv2: Vector2,
	center: Vector3,
	bones: PackedInt32Array,
	weights: PackedFloat32Array
):
	var outward := (v0 + v1 + v2) / 3.0 - center
	if (v2 - v0).cross(v1 - v0).dot(outward) < 0.0:
		_skin_vertex(st, bones, weights)
		st.set_uv(uv0)
		st.add_vertex(v0)
		_skin_vertex(st, bones, weights)
		st.set_uv(uv2)
		st.add_vertex(v2)
		_skin_vertex(st, bones, weights)
		st.set_uv(uv1)
		st.add_vertex(v1)
	else:
		_skin_vertex(st, bones, weights)
		st.set_uv(uv0)
		st.add_vertex(v0)
		_skin_vertex(st, bones, weights)
		st.set_uv(uv1)
		st.add_vertex(v1)
		_skin_vertex(st, bones, weights)
		st.set_uv(uv2)
		st.add_vertex(v2)


func _ring_center(ring: Array) -> Vector3:
	var sum := Vector3.ZERO
	for v in ring:
		sum += v
	return sum / maxf(1.0, ring.size())


func _cap_ring(
	st: SurfaceTool,
	ring: Array,
	normal_dir: Vector3,
	bones: PackedInt32Array,
	weights: PackedFloat32Array,
	v_coord := 0.5
):
	var c := _ring_center(ring) + normal_dir * 0.008
	var segs := ring.size()
	var inside_center := c - normal_dir * 0.08
	for i in segs:
		var j := (i + 1) % segs
		var u0 := float(i) / segs
		var u1 := float(i + 1) / segs
		_emit_outward_tri(st, ring[i], ring[j], c, Vector2(u0, v_coord), Vector2(u1, v_coord), Vector2(0.5, v_coord), inside_center, bones, weights)


func _add_loft(
	st: SurfaceTool,
	rings: Array,
	cap_start: bool,
	cap_end: bool,
	bones: PackedInt32Array,
	weights: PackedFloat32Array,
	u_scale := 1.0,
	v_scale := 1.0
):
	var segs: int = rings[0].size()
	for r in rings.size() - 1:
		var a: Array = rings[r]
		var b: Array = rings[r + 1]
		var center := (_ring_center(a) + _ring_center(b)) * 0.5
		var v0 := float(r) / maxf(1.0, rings.size() - 1) * v_scale
		var v1 := float(r + 1) / maxf(1.0, rings.size() - 1) * v_scale
		for i in segs:
			var j := (i + 1) % segs
			var u0 := float(i) / segs * u_scale
			var u1 := float(i + 1) / segs * u_scale
			_emit_outward_tri(st, a[i], a[j], b[j], Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), center, bones, weights)
			_emit_outward_tri(st, a[i], b[j], b[i], Vector2(u0, v0), Vector2(u1, v1), Vector2(u0, v1), center, bones, weights)
	if cap_start and rings.size() >= 2:
		var n0 := (_ring_center(rings[0]) - _ring_center(rings[1])).normalized()
		_cap_ring(st, rings[0], n0, bones, weights, 0.0)
	if cap_end and rings.size() >= 2:
		var n1 := (_ring_center(rings.back()) - _ring_center(rings[rings.size() - 2])).normalized()
		_cap_ring(st, rings.back(), n1, bones, weights, v_scale)


func _ellipse_ring(center: Vector3, rx: float, rz: float, segs: int, tilt := 0.0) -> Array:
	var ring := []
	var rot := Basis(Vector3.RIGHT, tilt)
	for i in segs:
		var a := TAU * i / segs
		ring.append(center + rot * Vector3(sin(a) * rx, 0.0, -cos(a) * rz))
	return ring


func _limb_loft(
	st: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	r0: float,
	r1: float,
	bone0: int,
	bone1: int,
	segs := 12,
	steps := 4,
	cap_ends := false
):
	var dir := (p1 - p0).normalized()
	var up_ref := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.92 else Vector3.RIGHT
	var side := dir.cross(up_ref).normalized()
	var binorm := side.cross(dir).normalized()
	var rings := []
	for s in steps + 1:
		var t := float(s) / steps
		var pos := p0.lerp(p1, t)
		var rad := lerpf(r0, r1, t)
		var ring := []
		for i in segs:
			var a := TAU * i / segs
			ring.append(pos + (side * cos(a) + binorm * sin(a)) * rad)
		rings.append(ring)
	for s in steps:
		var t := float(s) / steps
		var w1 := clampf(t, 0.0, 1.0)
		var w0 := 1.0 - w1
		var a: Array = rings[s]
		var b: Array = rings[s + 1]
		var center := p0.lerp(p1, (s + 0.5) / steps)
		var bones := PackedInt32Array([bone0, bone1, 0, 0])
		var weights := PackedFloat32Array([w0, w1, 0.0, 0.0])
		for i in segs:
			var j := (i + 1) % segs
			var u0 := float(i) / segs
			var u1 := float(i + 1) / segs
			_emit_outward_tri(st, a[i], a[j], b[j], Vector2(u0, t), Vector2(u1, t), Vector2(u1, t + 1.0 / steps), center, bones, weights)
			_emit_outward_tri(st, a[i], b[j], b[i], Vector2(u0, t), Vector2(u1, t + 1.0 / steps), Vector2(u0, t + 1.0 / steps), center, bones, weights)
	if cap_ends:
		_cap_ring(st, rings[0], -dir, PackedInt32Array([bone0, bone1, 0, 0]), PackedFloat32Array([1.0, 0.0, 0.0, 0.0]), 0.0)
		_cap_ring(st, rings.back(), dir, PackedInt32Array([bone0, bone1, 0, 0]), PackedFloat32Array([0.0, 1.0, 0.0, 0.0]), 1.0)


func _blend_array(main_arr: Array, delta: PackedVector3Array) -> Array:
	var bs := []
	bs.resize(Mesh.ARRAY_MAX)
	bs[Mesh.ARRAY_VERTEX] = delta
	bs[Mesh.ARRAY_NORMAL] = main_arr[Mesh.ARRAY_NORMAL]
	return bs


# Blender writes positions relative to the named joint. Only the free ends of
# ponytails and silk cords interpolate along a chain of moving joints.
func bind_piece(st: SurfaceTool, piece: Array, bones: Dictionary, origins: Array, driver: int):
	var kind: String = piece[0]
	var bone: int = bones[piece[1]]
	var columns := int(piece[4])
	var rows := int(piece[2].size())
	for index in piece[3]:
		var i := int(index)
		var v: Array = piece[2][i]
		var p := Vector3(v[0], v[1], v[2])
		var t := float(i / columns) / (rows / columns - 1)
		var uv := Vector2(p.x, p.y) * 2.0
		var first := bone
		var second := 0
		var blend := 0.0
		match kind:
			"trim", "robe":
				uv = Vector2(float(i % columns) / columns, 1.0 - t)
				if piece[1] == "Hips":
					uv = Vector2(absf(uv.x * 2.0 - 1.0), t)
			"face":
				var eye := 0.44 if driver >= 3 else 0.407
				var dy := 0.069 - p.y
				var scale_y := 0.207 if driver < 3 else 0.224
				uv = Vector2(0.5 + p.x / 0.243, eye + dy / scale_y).clamp(Vector2(0.014,0.01),Vector2(0.986,0.99))
				if p.z > 0.0:
					uv.x = 0.99 if p.x > 0 else 0.01
			"skin":
				uv = Vector2(-0.1, p.y)
			"hair", "tail", "ribbon":
				uv = Vector2(float(i % columns) / columns, t)
				if kind != "hair":
					var tail := kind == "tail"
					var start: int = bones.Hair_Back_01 if tail else (bones.Ribbon_L_01 if piece[2][0][0] < 0 else bones.Ribbon_R_01)
					var joint := t * (4.0 if tail else 3.0)
					first = bone if joint < 1 else start + int(joint) - 1
					second = start + int(joint)
					blend = fmod(joint, 1.0)
					if blend == 0.0:
						second = 0
		_skin_vertex(st, PackedInt32Array([first, second, 0, 0]), PackedFloat32Array([1.0 - blend, blend, 0, 0]))
		st.set_uv(uv)
		st.add_vertex(origins[bone] + p)


func build_driver_scene(driver: int, face_tex: Texture2D, silk_tex: Texture2D, hair_tex: Texture2D, gold_tex: Texture2D) -> Node3D:
	var root_node := Node3D.new()
	root_node.name = "DriverRoot"
	var rig_info := build_skeleton(root_node)
	var skel: Skeleton3D = rig_info.skel
	var b: Dictionary = rig_info.bones
	var origins := _bone_rest_origins(skel)
	var mesh := ArrayMesh.new()
	mesh.add_blend_shape("blink")
	var materials := {
		"face": make_mat("Mat_Skin", Color.WHITE, 0.62, 0.0, face_tex),
		"robe": make_mat("Mat_Robe_Primary", Color(ROBE_HEX[driver]), 0.50, 0.0, silk_tex),
		"trim": make_mat("Mat_Robe_Trim", Color(DriverRig.TRIM_COLORS[driver]), 0.52, 0.0, silk_tex),
		"hair": make_mat("Mat_Hair", Color(DriverRig.HAIR_COLORS[driver]), 0.62, 0.0, hair_tex),
		"gold": make_mat("Mat_Metal_Gold", Color("d1a45c"), 0.24, 0.56, gold_tex),
		"leather": make_mat("Mat_Leather", DriverRig.LEATHER_COLOR, 0.58, 0.0),
		"ink": make_mat("Mat_Ink", Color("222437"), 0.73, 0.0),
		"cord": make_mat("Mat_Cord", Color(["d73222","76cefa","ffb52d","5ac4e5","e9627e"][driver]), 0.48, 0.0),
		"jade": make_mat("Mat_Jade", Color(IRIS_HEX[driver]), 0.19, 0.26)
	}
	var shared := {"skin":"face", "tail":"hair", "ribbon":"cord"}
	for kind in materials:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for piece in costumes[driver]:
			if shared.get(piece[0], piece[0]) == kind:
				bind_piece(st, piece, b, origins, driver)
		st.generate_normals()
		st.index()
		var arrays := st.commit_to_arrays()
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var delta := PackedVector3Array()
		delta.resize(uv.size())
		if kind == "face":
			for i in uv.size():
				var dx := absf(uv[i].x - 0.5)
				var dy := uv[i].y - (0.44 if driver >= 3 else 0.407)
				var lid := smoothstep(0.05, 0.115, dx) * (1.0 - smoothstep(0.32, 0.42, dx))
				delta[i] = Vector3.UP * dy * 0.205 * lid * (1.0 - smoothstep(0.045, 0.096, absf(dy)))
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [_blend_array(arrays, delta)])
		mesh.surface_set_material(mesh.get_surface_count() - 1, materials[kind])
	var body_inst := MeshInstance3D.new()
	body_inst.name = "DriverBody"
	body_inst.mesh = mesh
	body_inst.skin = skel.create_skin_from_rest_transforms()
	body_inst.skeleton = NodePath("..")
	skel.add_child(body_inst)
	body_inst.owner = root_node

	build_animations(root_node, skel, b)
	return root_node


func build_animations(root_node: Node3D, skel: Skeleton3D, b: Dictionary):
	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	root_node.add_child(ap)
	ap.owner = root_node
	var lib := AnimationLibrary.new()
	var skel_path := root_node.get_path_to(skel)

	for spec in [
		["idle_breath", 0.0, 0.0, 0.0],
		["steer_left", -1.0, 0.0, 0.0],
		["steer_center", 0.0, 0.0, 0.0],
		["steer_right", 1.0, 0.0, 0.0],
		["boost_lean", 0.0, -0.18, 0.0],
		["hit_stun", 0.0, 0.22, 0.28],
		["celebrate", 0.0, 0.05, -0.25]
	]:
		var anim := Animation.new()
		anim.length = 1.0
		anim.loop_mode = Animation.LOOP_LINEAR if spec[0] == "idle_breath" else Animation.LOOP_NONE
		var turn: float = spec[1]
		var pitch: float = spec[2]
		var roll_wobble: float = spec[3]
		var bone_rots := {
			"Spine": Quaternion.from_euler(Vector3(pitch * 0.55, -turn * 0.14, turn * 0.16 + roll_wobble * 0.4)),
			"Chest": Quaternion.from_euler(Vector3(pitch * 0.45, -turn * 0.10, turn * 0.10)),
			"Head": Quaternion.from_euler(Vector3(pitch * 0.4, -turn * 0.34, turn * 0.12 - roll_wobble)),
			"LeftUpperArm": Quaternion.from_euler(Vector3(turn * 0.12, 0.0, turn * 0.18)),
			"RightUpperArm": Quaternion.from_euler(Vector3(-turn * 0.12, 0.0, turn * 0.18)),
			"LeftLowerArm": Quaternion.from_euler(Vector3(-turn * 0.14, 0.0, -turn * 0.12)),
			"RightLowerArm": Quaternion.from_euler(Vector3(turn * 0.14, 0.0, -turn * 0.12))
		}
		for bone_name in bone_rots:
			var t_idx := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(t_idx, NodePath(str(skel_path) + ":" + bone_name))
			var q: Quaternion = skel.get_bone_rest(b[bone_name]).basis.get_rotation_quaternion() * bone_rots[bone_name]
			anim.rotation_track_insert_key(t_idx, 0.0, q)
			if spec[0] == "hit_stun":
				anim.rotation_track_insert_key(t_idx, 0.5, q.inverse())
				anim.rotation_track_insert_key(t_idx, 1.0, skel.get_bone_rest(b[bone_name]).basis.get_rotation_quaternion())
			else:
				anim.rotation_track_insert_key(t_idx, 1.0, q)
		lib.add_animation(spec[0], anim)
	ap.add_animation_library("", lib)


func build_crown_scene(crown_id: int, gold_tex: Texture2D) -> Node3D:
	var root_node := Node3D.new()
	root_node.name = "CrownRoot"
	var st_gold := SurfaceTool.new()
	var st_jade := SurfaceTool.new()
	st_gold.begin(Mesh.PRIMITIVE_TRIANGLES)
	st_jade.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat_gold := make_mat("Mat_Metal_Gold", Color("d1a45c"), 0.24, 0.56, gold_tex)
	var mat_jade := make_mat("Mat_Jade_Gem", Color("66d4bd"), 0.22, 0.0, null)

	var base := Vector3(0, 0.23, 0.06)
	_add_loft(
		st_gold,
		[_ellipse_ring(base - Vector3(0, 0.025, 0), 0.078, 0.078, 16), _ellipse_ring(base + Vector3(0, 0.032, 0), 0.084, 0.084, 16)],
		false,
		true,
		PackedInt32Array([0, 0, 0, 0]),
		PackedFloat32Array([1.0, 0.0, 0.0, 0.0])
	)
	_limb_loft(st_gold, base + Vector3(-0.15, 0.024, 0.0), base + Vector3(0.15, 0.038, 0.0), 0.010, 0.008, 0, 0, 8, 2, true)
	_limb_loft(st_jade, base + Vector3(0.135, 0.036, 0.0), base + Vector3(0.18, 0.042, 0.0), 0.020, 0.012, 0, 0, 10, 2, true)
	_limb_loft(st_jade, base + Vector3(0, 0.006, -0.078), base + Vector3(0, 0.040, -0.088), 0.022, 0.016, 0, 0, 10, 2, true)
	if crown_id == 1:
		for side in [-1.0, 1.0]:
			_limb_loft(st_gold, base + Vector3(side * 0.062, 0.02, 0.0), base + Vector3(side * 0.125, 0.16, 0.02), 0.022, 0.005, 0, 0, 8, 3, true)
			_limb_loft(st_gold, base + Vector3(side * 0.042, 0.02, -0.03), base + Vector3(side * 0.080, 0.12, -0.04), 0.017, 0.004, 0, 0, 8, 2, true)

	var mesh := ArrayMesh.new()
	st_gold.generate_normals()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st_gold.commit_to_arrays())
	mesh.surface_set_material(0, mat_gold)
	st_jade.generate_normals()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st_jade.commit_to_arrays())
	mesh.surface_set_material(1, mat_jade)

	var mi := MeshInstance3D.new()
	mi.name = "CrownMesh"
	mi.mesh = mesh
	root_node.add_child(mi)
	mi.owner = root_node
	return root_node
