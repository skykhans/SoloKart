extends SceneTree

const DriverRig = preload("res://src/kart/driver_rig.gd")
const ROBE_HEX := ["438d7b", "30558b", "a34030", "c8d8e8", "478478"]
const IRIS_HEX := ["22ab95", "548fe0", "ee8a37", "53bfde", "89b768"]
const EYE_V := 0.505
const BONE_LIST := [
	["Root", -1, Vector3(0, 0, 0)],
	["Hips", 0, Vector3(0, 0.64, 0.14)],
	["Spine", 1, Vector3(0, 0.20, -0.01)],
	["Chest", 2, Vector3(0, 0.24, -0.03)],
	["Neck", 3, Vector3(0, 0.28, -0.04)],
	["Head", 4, Vector3(0, 0.132, -0.02)],
	["LeftShoulder", 3, Vector3(-0.08, 0.23, 0.0)],
	["LeftUpperArm", 6, Vector3(-0.19, -0.01, 0.0)],
	["LeftLowerArm", 7, Vector3(-0.08, -0.27, -0.27)],
	["LeftHand", 8, Vector3(0.07, -0.01, -0.35)],
	["RightShoulder", 3, Vector3(0.08, 0.23, 0.0)],
	["RightUpperArm", 10, Vector3(0.19, -0.01, 0.0)],
	["RightLowerArm", 11, Vector3(0.08, -0.27, -0.27)],
	["RightHand", 12, Vector3(-0.07, -0.01, -0.35)],
	["LeftUpperLeg", 1, Vector3(-0.14, 0.0, -0.04)],
	["LeftLowerLeg", 14, Vector3(-0.05, 0.02, -0.36)],
	["LeftFoot", 15, Vector3(-0.01, -0.22, -0.26)],
	["RightUpperLeg", 1, Vector3(0.14, 0.0, -0.04)],
	["RightLowerLeg", 17, Vector3(0.05, 0.02, -0.36)],
	["RightFoot", 18, Vector3(0.01, -0.22, -0.26)],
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
	var silk_tex := paint_silk_texture()
	var hair_tex := paint_hair_texture()
	var gold_tex := paint_gold_texture()
	for i in DriverRig.DRIVER_FILES.size():
		var face_tex := paint_face_texture(i)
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


# The front of the head uses a planar projection. Reserve the corner for neck and ears.
func paint_face_texture(driver: int) -> ImageTexture:
	var img := Image.create(512, 512, false, Image.FORMAT_RGBA8)
	var skin := Color(["ffe1cc", "f9d6bf", "ffd5b9", "ffe8df", "ffe0cc"][driver])
	var iris := Color(IRIS_HEX[driver])
	var ink := Color(["261e31", "18213a", "471f26", "3f4166", "312036"][driver])
	var shade := Color("c77468")
	var eye_h: float = [0.054, 0.045, 0.050, 0.057, 0.061][driver]
	var tilt: float = [0.008, 0.014, 0.019, 0.009, 0.001][driver]
	var smile: float = [0.018, 0.006, 0.024, 0.011, 0.022][driver]
	for py in 512:
		var v := (py + 0.5) / 512.0
		for px in 512:
			var x := (px + 0.5) / 512.0 - 0.5
			var dx := absf(x)
			var color := skin.lerp(shade, 0.22 * smoothstep(0.28, 0.47, dx) + 0.26 * smoothstep(0.77, 0.95, v))
			var cheek := Vector2((dx - 0.218) / 0.126, (v - 0.596) / 0.061)
			color = color.lerp(Color("f27f79"), exp(-cheek.length_squared()) * (0.39 if driver >= 3 else 0.26))
			var nose := Vector2(x / 0.021, (v - 0.618 + x * 0.32) / 0.010)
			color = color.lerp(shade, 0.82 * exp(-nose.length_squared()))
			color = color.lerp(Color.WHITE, 0.68 * exp(-Vector2((x + 0.008) / 0.011, (v - 0.597) / 0.012).length_squared()))
			if dx < 0.11:
				var mx := dx / 0.086
				var lip := v - 0.708 + smile * mx * mx * (1.0 + (x * 5.0 if driver == 2 else 0.0))
				color = color.lerp(Color("e57772"), 0.44 * exp(-Vector2(mx * 1.3, (lip - 0.009) / 0.017).length_squared()))
				color = color.lerp(Color("843d42"), (1.0 - smoothstep(0.003, 0.009, absf(lip))) * (1.0 - smoothstep(0.78, 1.06, mx)))
			if dx > 0.045 and dx < 0.31 and v > 0.33 and v < 0.59:
				var ex := (dx - 0.171) / 0.105
				var ey := (v - EYE_V + tilt * ex) / eye_h
				var arch := maxf(0.0, 1.0 - ex * ex)
				var upper := -pow(arch, 0.64) - 0.18 * ex
				var lower := 0.85 * pow(arch, 0.72) - 0.18 * ex
				color = color.lerp(shade, 0.26 * arch * exp(-pow((ey - upper) / 0.56, 2.0)))
				if ey > upper and ey < lower:
					color = Color("c2b2c3").lerp(Color("fffdfc"), smoothstep(0.0, 0.58, ey - upper))
					var pupil := Vector2((x - signf(x) * 0.162) / (eye_h * 1.15), (v - EYE_V + 0.003) / (eye_h * 1.08))
					var r := pupil.length()
					if r < 1.0:
						color = ink.lerp(iris, smoothstep(-0.44, 0.82, pupil.y))
						color = color.lerp(iris.lightened(0.48), 0.82 * smoothstep(0.31, 0.78, pupil.y))
						color = color.lerp(ink, smoothstep(0.78, 0.97, r))
						color = color.lerp(Color("171222"), 1.0 - smoothstep(0.38, 0.53, r))
						if pupil.distance_to(Vector2(-0.34, -0.36)) < 0.245 or pupil.distance_to(Vector2(0.41, 0.36)) < 0.12:
							color = Color.WHITE
				if absf(ex) < 1.0:
					color = color.lerp(ink, 0.65 * (1.0 - smoothstep(0.0, 0.12, absf(ey - lower))) * smoothstep(-0.64, 0.85, ex))
					color = color.lerp(shade, 0.62 * arch * (1.0 - smoothstep(0.0, 0.11, absf(ey - upper + 0.5))))
				var wing := minf(upper, -0.41 - (ex - 0.94) * 1.4)
				var width := (0.15 + 0.11 * smoothstep(-0.8, 0.72, ex)) * smoothstep(-1.05, -0.65, ex) * (1.0 - smoothstep(0.9, 1.22, ex))
				if width > 0.0:
					color = color.lerp(ink, 1.0 - smoothstep(width, width + 0.06, absf(ey - wing + 0.045)))
					if ex > 0.9 and ex < 1.0 and ey >= wing and ey <= upper:
						color = ink
				var bx := (dx - 0.17) / 0.116
				var brow := 0.392 - tilt * 1.22 * bx + 0.022 * bx * bx
				var weight := (0.010 if driver >= 3 else 0.014) * smoothstep(-1.02, -0.68, bx) * (1.0 - smoothstep(0.18, 1.0, bx))
				if weight > 0.0:
					color = color.lerp(ink, 0.90 * (1.0 - smoothstep(weight * 0.4, weight + 0.002, absf(v - brow))))
			if driver == 3 and dx / 0.023 + absf(v - 0.356) / 0.043 < 1.0:
				color = Color("4196ae")
			img.set_pixel(px, py, color)
	img.fill_rect(Rect2i(0, 0, 30, 30), skin.lerp(shade, 0.34))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func paint_silk_texture() -> ImageTexture:
	var s := 256
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			var u := float(x) / s * TAU * 4.0
			var v := float(y) / s * TAU * 4.0
			var weave := 0.95 + 0.035 * sin((x + y) * 1.3)
			var brocade := sin(u + sin(v)) * cos(v - sin(u))
			var thread := 1.0 - smoothstep(0.045, 0.13, absf(brocade - 0.33))
			var val := clampf(weave - 0.045 + thread * 0.14 + 0.04 * sin(u*0.5+sin(v)), 0.74, 1.0)
			img.set_pixel(x, y, Color(val, val, val, 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func paint_hair_texture() -> ImageTexture:
	var s := 256
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		var v := float(y) / s
		for x in s:
			var u := float(x) / s
			var highlight := 0.38 + 0.05 * cos(u * TAU * 3.0) + 0.016 * sin(u * TAU * 11.0)
			var strand := 0.81 + 0.052 * cos(u * TAU * 42.0 + v * 2.1)  + 0.055 * sin(u * TAU * 11.0 + sin(v * TAU))
			var val := minf(1.0, strand + 0.25 * exp(-pow((v - highlight) / 0.084, 2.0)))
			img.set_pixel(x, y, Color(val, val, val, 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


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


func build_sculpted_head_surface(origin: Vector3, head_bone: int, driver: int) -> Dictionary:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bones := PackedInt32Array([head_bone, 0, 0, 0])
	var weights := PackedFloat32Array([1.0, 0.0, 0.0, 0.0])
	var center := origin + Vector3(0, 0.083, 0)
	var jaw: float = [0.32, 0.25, 0.29, 0.35, 0.27][driver]
	# Extra rows across the eyelids keep the blink independent of the brows and cheeks.
	var rows := [0.0, 0.28, 0.5, 0.7, 0.88, 1.04, 1.17, 1.28, 1.38, 1.44, 1.48, 1.53, 1.58, 1.63, 1.68, 1.72, 1.8, 1.87, 1.94, 2.02, 2.14, 2.26, 2.4, 2.56, 2.72, 2.89, 3.04, PI]
	var segs := 64
	var previous := []
	var previous_uv := []
	for phi: float in rows:
		var ring := []
		var uvs := []
		var chin := smoothstep(1.56, 2.83, phi)
		var y := 0.171 * cos(phi) + 0.036 * chin
		for i in segs + 1:
			var theta := TAU * i / segs - PI
			var x := 0.137 * sin(phi) * sin(theta) * (1.0 - jaw * chin)
			var z := -0.148 * sin(phi) * cos(theta) - 0.068 * chin
			if absf(theta) < PI * 0.5:
				var nose := 0.016 * exp(-pow((y + 0.032) / 0.022, 2.0)) + 0.006 * exp(-pow(y / 0.044, 2.0))
				z -= nose * exp(-pow(theta / 0.123, 2.0))
				z -= 0.008 * sin(theta * 2.0) ** 2 * exp(-pow(y / 0.082, 2.0))
				var eye := Vector2((absf(x) - 0.048) / 0.029, (y - 0.014) / 0.006)
				z -= 0.0038 * exp(-eye.length_squared())
			ring.append(center + Vector3(x, y, z))
			var u := x / 0.28 if absf(theta) < PI * 0.5 else signf(theta) * 0.43
			uvs.append(Vector2(clampf(0.5 + u, 0.07, 0.93), clampf(0.5 - y / 0.32, 0.07, 0.93)))
		if previous:
			for i in segs:
				_emit_outward_tri(st, previous[i], previous[i + 1], ring[i + 1], previous_uv[i], previous_uv[i + 1], uvs[i + 1], center, bones, weights)
				_emit_outward_tri(st, previous[i], ring[i + 1], ring[i], previous_uv[i], uvs[i + 1], uvs[i], center, bones, weights)
		previous = ring
		previous_uv = uvs
	for side in [-1.0, 1.0]:
		var ear := origin + Vector3(side * 0.132, 0.056, 0.005)
		_limb_loft(st, ear + Vector3(0, -0.021, 0), ear + Vector3(side * 0.006, 0.029, 0.012), 0.013, 0.016, head_bone, head_bone, 8, 2, true)
	for side in [-1.0, 1.0]:
		for k in 3:
			var start := center + Vector3(side * (0.069 + 0.003*k), 0.013 - 0.002*k, -0.137 + 0.002*k)
			_limb_loft(st, start, start + Vector3(side * 0.009, 0.006 - k*0.001, -0.006), 0.0019, 0.0002, head_bone, head_bone, 4, 1)
	st.generate_normals()
	var arrays := st.commit_to_arrays()
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var delta := PackedVector3Array()
	delta.resize(uv.size())
	for i in uv.size():
		if i >= uv.size() - 6 * 4 * 6:
			uv[i] = Vector2(0.662, EYE_V)
			delta[i] = Vector3.DOWN * 0.016
			continue
		if i >= (rows.size() - 1) * segs * 6:
			uv[i] = Vector2(0.03, 0.03)
			continue
		var dx := absf(uv[i].x - 0.5)
		var dy := uv[i].y - EYE_V
		var lid := smoothstep(0.015, 0.08, dx) * (1.0 - smoothstep(0.26, 0.36, dx))
		var close := 1.0 - smoothstep(0.07, 0.115, absf(dy))
		delta[i] = Vector3.UP * (dy - 0.014) * 0.29 * lid * close
	arrays[Mesh.ARRAY_TEX_UV] = uv
	return {"arrays": arrays, "delta": delta}


# Continuous hair dome wrapping the crown, temples, and nape so zero bald gap appears above the hairline.
func _add_hair_cap(st: SurfaceTool, head_origin: Vector3, head_bone: int):
	var head_center := head_origin + Vector3(0, 0.083, 0.0)
	var segs := 36
	var stacks := 16
	var bones := PackedInt32Array([head_bone, 0, 0, 0])
	var weights := PackedFloat32Array([1.0, 0.0, 0.0, 0.0])
	var grid := []
	var uvs := []
	for r in stacks + 1:
		var t := float(r) / stacks
		var row := []
		var uv_row := []
		for c in segs + 1:
			var theta := TAU * float(c) / segs - PI
			var front_t := 1.0 - smoothstep(0.55, 1.35, absf(theta))
			# High sleek hairline over forehead (phi ~ 1.04) with subtle center part, dropping to nape in back (phi ~ 2.48)
			var part_notch := 0.07 * exp(-pow(theta / 0.22, 2.0))
			var hairline_phi := lerpf(2.48, 1.04 + part_notch, front_t)
			var phi := t * hairline_phi
			var sx := sin(phi) * sin(theta)
			var sy := cos(phi)
			var sz := -sin(phi) * cos(theta)
			var rx := 0.151
			var ry := 0.186
			var rz := 0.164
			var back_lift := (1.0 - front_t) * 0.015 * sin(phi)
			var p := head_center + Vector3(sx * rx, sy * ry + 0.008, sz * rz + back_lift)
			row.append(p)
			uv_row.append(Vector2(float(c) / segs * 2.0, t))
		grid.append(row)
		uvs.append(uv_row)
	for r in stacks:
		for c in segs:
			_emit_outward_tri(st, grid[r][c], grid[r][c + 1], grid[r + 1][c + 1], uvs[r][c], uvs[r][c + 1], uvs[r + 1][c + 1], head_center, bones, weights)
			_emit_outward_tri(st, grid[r][c], grid[r + 1][c + 1], grid[r + 1][c], uvs[r][c], uvs[r + 1][c + 1], uvs[r + 1][c], head_center, bones, weights)


# Cubic control points and half-widths are in millimeters relative to the head bone.
func _lock(st: SurfaceTool, bone: int, origin: Vector3, a: Vector3, b: Vector3, c: Vector3, d: Vector3, width: float):
	var rings := []
	for i in 9:
		var t := i / 8.0
		var p := a.bezier_interpolate(b, c, d, t)
		var tangent := a.bezier_derivative(b, c, d, t).normalized()
		var normal := (p - Vector3(0, 83, 0)).slide(tangent).normalized()
		var side := tangent.cross(normal)
		var radius := width * (0.76 + 0.24 * sin(PI * t)) * (1.0 - 0.984 * pow(t, 2.3))
		var ring := []
		for j in 8:
			var angle := TAU * j / 8.0
			var offset := radius * (side * cos(angle) + normal * 0.42 * sin(angle))
			ring.append(origin + (p + offset) * 0.001)
		rings.append(ring)
	_add_loft(st, rings, false, false, PackedInt32Array([bone, 0, 0, 0]), PackedFloat32Array([1, 0, 0, 0]))


func _fringe(st: SurfaceTool, bone: int, ho: Vector3, driver: int):
	var part: float = [-35, 54, -58, 0, 34][driver]
	var length: float = [57, 24, 10, 156, 94][driver]
	for s in [-1.0, 1.0]:
		_lock(st, bone, ho, Vector3(s*94, 212, -77), Vector3(s*174, 152, -106), Vector3(s*130, 42, -119), Vector3(s*117, -length-14, -93), 7)
		_lock(st, bone, ho, Vector3(part, 230, -108), Vector3(part+s*53, 219, -175), Vector3(s*64, 151, -174), Vector3(s*93, 108, -137), 9)
		_lock(st, bone, ho, Vector3(s * 80, 225, -38), Vector3(s * 193, 157, -60), Vector3(s * 140, 16, -58), Vector3(s * 180, -length, 52), 46)
		_lock(st, bone, ho, Vector3(s * 81, 216, -76), Vector3(s * 158, 122, -108), Vector3(s * 110, 24, -112), Vector3(s * 105, -length, -93), 30)
		_lock(st, bone, ho, Vector3(s * 90, 202, -92), Vector3(s * 162, 155, -102), Vector3(s * 101, 47, -134), Vector3(s * 96, -length * 0.55, -111), 11)
		_lock(st, bone, ho, Vector3(s * 115, 182, 32), Vector3(s * 186, 108, 36), Vector3(s * 147, 12, 79), Vector3(s * 121, -length - 45, 124), 36)
		_lock(st, bone, ho, Vector3(part, 250, -63), Vector3(s * 90, 265, -112), Vector3(s * 157, 159, -94), Vector3(s * 171, 69, -45), 47)
		_lock(st, bone, ho, Vector3(part, 230, -90), Vector3(part + s * 52, 229, -159), Vector3(s * 91, 143, -159), Vector3(s * 129, 58 if driver == 3 else 88, -111), 40)
	match driver:
		0:
			_lock(st, bone, ho, Vector3(-45, 236, -75), Vector3(-82, 204, -177), Vector3(-5, 154, -190), Vector3(8, 105, -167), 32)
			_lock(st, bone, ho, Vector3(-30, 219, -108), Vector3(28, 202, -186), Vector3(21, 169, -182), Vector3(89, 112, -141), 29)
		1:
			_lock(st, bone, ho, Vector3(59, 245, -54), Vector3(80, 180, -206), Vector3(-83, 129, -185), Vector3(-134, 82, -132), 43)
			_lock(st, bone, ho, Vector3(71, 224, -101), Vector3(77, 161, -166), Vector3(42, 148, -189), Vector3(-27, 117, -171), 22)
		2:
			for s in [-1.0, 1.0]:
				_lock(st, bone, ho, Vector3(-48, 224, -74), Vector3(s * 70, 322, -63), Vector3(s * 130, 179, -126), Vector3(s * 194, 140, -29), 42)
			_lock(st, bone, ho, Vector3(-58, 228, -91), Vector3(-111, 208, -161), Vector3(-2, 150, -205), Vector3(-38, 109, -178), 26)
		3:
			for s in [-1.0, 1.0]:
				_lock(st, bone, ho, Vector3(0, 218, -99), Vector3(s * 34, 180, -179), Vector3(s * 28, 142, -170), Vector3(s * 98, 95, -149), 26)
		4:
			for i in range(-2, 3):
				var x := i * 37
				_lock(st, bone, ho, Vector3(30 + x * 0.43, 232, -75), Vector3(x, 206, -147), Vector3(x - 12, 168, -185 + x * x * 0.004), Vector3(x - 22, 119 + 11 * sin(2.0 * i), -173 + x * x * 0.003), 27)


func _lapel(st: SurfaceTool, bone: int, points: Array, side: float, edge: bool):
	var rings := []
	for i in points.size():
		var tangent: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var across := tangent.cross(Vector3.FORWARD).normalized() * side
		var width := 0.005 if edge else 0.032
		var center: Vector3 = points[i] + across * (0.029 if edge else 0.0)
		var ring := []
		for j in 8:
			var angle := TAU * j / 8.0
			ring.append(center + across * width * cos(angle) + Vector3.FORWARD * 0.006 * sin(angle))
		rings.append(ring)
	_add_loft(st, rings, false, false, PackedInt32Array([bone, 0, 0, 0]), PackedFloat32Array([1, 0, 0, 0]))


func _add_bone_chain_hair(st: SurfaceTool, chain_bones: Array, origin: Vector3, radii: Array, spread_x := 0.0, flat_ratio := 0.65):
	var segs := 10
	var rings := []
	var ring_bones := []
	var seg_count := chain_bones.size()
	for i in seg_count * 2 + 1:
		var t := float(i) / (seg_count * 2)
		var b_f := t * (seg_count - 1)
		var b0 := floori(b_f)
		var b1 := mini(b0 + 1, seg_count - 1)
		var w1 := b_f - b0
		var center := origin + Vector3(spread_x * (0.4 + t * 0.9), -t * 0.56, t * 0.36 + 0.05 * sin(PI * t))
		var rx: float = lerpf(radii[0], radii[1], pow(t, 1.35))
		var rz: float = rx * flat_ratio
		rings.append(_ellipse_ring(center, rx, rz, segs, -0.42))
		ring_bones.append([chain_bones[b0], chain_bones[b1], 1.0 - w1, w1])
	for r in rings.size() - 1:
		var a: Array = rings[r]
		var b: Array = rings[r + 1]
		var rb: Array = ring_bones[r]
		var center := (_ring_center(a) + _ring_center(b)) * 0.5
		var bones := PackedInt32Array([rb[0], rb[1], 0, 0])
		var weights := PackedFloat32Array([rb[2], rb[3], 0.0, 0.0])
		var v0 := float(r) / (rings.size() - 1)
		var v1 := float(r + 1) / (rings.size() - 1)
		for i in segs:
			var j := (i + 1) % segs
			var u0 := float(i) / segs
			var u1 := float(i + 1) / segs
			_emit_outward_tri(st, a[i], a[j], b[j], Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), center, bones, weights)
			_emit_outward_tri(st, a[i], b[j], b[i], Vector2(u0, v0), Vector2(u1, v1), Vector2(u0, v1), center, bones, weights)
	_cap_ring(st, rings.back(), Vector3(spread_x * 0.2, -1.0, 0.5).normalized(), PackedInt32Array([chain_bones.back(), chain_bones.back(), 0, 0]), PackedFloat32Array([1.0, 0.0, 0.0, 0.0]), 1.0)


func _blend_array(main_arr: Array, delta: PackedVector3Array) -> Array:
	var bs := []
	bs.resize(Mesh.ARRAY_MAX)
	bs[Mesh.ARRAY_VERTEX] = delta
	bs[Mesh.ARRAY_NORMAL] = main_arr[Mesh.ARRAY_NORMAL]
	return bs


func costume(st: SurfaceTool, driver: int, cloth: String, bones: Dictionary, origins: Array):
	for piece in costumes[driver]:
		if piece[0] != cloth:
			continue
		var bone: int = bones[piece[1]]
		var weights := PackedFloat32Array([1,0,0,0])
		var binding := PackedInt32Array([bone,0,0,0])
		for idx in piece[3]:
			var v: Array = piece[2][int(idx)]
			_skin_vertex(st, binding, weights)
			st.set_uv(Vector2(v[0], v[1]) * 2.0)
			st.add_vertex(origins[bone] + Vector3(v[0], v[1], v[2]))


func build_driver_scene(driver: int, face_tex: Texture2D, silk_tex: Texture2D, hair_tex: Texture2D, gold_tex: Texture2D) -> Node3D:
	var root_node := Node3D.new()
	root_node.name = "DriverRoot"
	var rig_info := build_skeleton(root_node)
	var skel: Skeleton3D = rig_info.skel
	var b: Dictionary = rig_info.bones
	var origins := _bone_rest_origins(skel)

	var mat_robe := make_mat("Mat_Robe_Primary", Color(ROBE_HEX[driver]), 0.50, 0.0, silk_tex)
	var mat_trim := make_mat("Mat_Robe_Trim", Color(DriverRig.TRIM_COLORS[driver]), 0.52, 0.0, silk_tex)
	var mat_skin := make_mat("Mat_Skin", Color.WHITE, 0.62, 0.0, face_tex)
	var mat_hair := make_mat("Mat_Hair", Color(DriverRig.HAIR_COLORS[driver]), 0.62, 0.0, hair_tex)
	var mat_gold := make_mat("Mat_Metal_Gold", Color("d1a45c"), 0.24, 0.56, gold_tex)
	var mat_leather := make_mat("Mat_Leather", Color("3d271c"), 0.58, 0.0, null)

	var mesh := ArrayMesh.new()
	mesh.add_blend_shape("blink")

	# Surface 0: Sculpted Head + Neck (Mat_Skin) with blink BlendShape
	var head_data := build_sculpted_head_surface(origins[b.Head], b.Head, driver)
	var st_skin_extra := SurfaceTool.new()
	st_skin_extra.begin(Mesh.PRIMITIVE_TRIANGLES)
	_limb_loft(st_skin_extra, origins[b.Neck] - Vector3(0, 0.04, 0), origins[b.Head] + Vector3(0, 0.04, 0), 0.064, 0.054, b.Neck, b.Neck, 16, 1)
	st_skin_extra.generate_normals()
	var extra_arr := st_skin_extra.commit_to_arrays()
	var plain_uvs := PackedVector2Array()
	plain_uvs.resize(extra_arr[Mesh.ARRAY_VERTEX].size())
	plain_uvs.fill(Vector2(0.03, 0.03))
	extra_arr[Mesh.ARRAY_TEX_UV] = plain_uvs
	var head_arr: Array = head_data.arrays
	var extra_verts: PackedVector3Array = extra_arr[Mesh.ARRAY_VERTEX]
	var zero_delta := PackedVector3Array()
	zero_delta.resize(extra_verts.size())
	var merged_delta: PackedVector3Array = head_data.delta + zero_delta
	for key in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV]:
		head_arr[key] = head_arr[key] + extra_arr[key]
	head_arr[Mesh.ARRAY_BONES] = head_arr[Mesh.ARRAY_BONES] + extra_arr[Mesh.ARRAY_BONES]
	head_arr[Mesh.ARRAY_WEIGHTS] = head_arr[Mesh.ARRAY_WEIGHTS] + extra_arr[Mesh.ARRAY_WEIGHTS]
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, head_arr, [_blend_array(head_arr, merged_delta)])
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat_skin)

	# Surface 1: Primary Silk Robe + Wide Sleeves (Mat_Robe_Primary)
	var st_robe := SurfaceTool.new()
	st_robe.begin(Mesh.PRIMITIVE_TRIANGLES)
	var chest_scale := 1.05 if driver == 1 else 1.0
	var torso_rings := [
		_ellipse_ring(origins[b.Hips] + Vector3(0, -0.02, 0), 0.215, 0.155, 16, 0.08),
		_ellipse_ring(origins[b.Spine], 0.185, 0.140, 16, 0.12),
		_ellipse_ring(origins[b.Chest] + Vector3(0, 0.08, 0), 0.245 * chest_scale, 0.160, 16, 0.18),
		_ellipse_ring(origins[b.Chest] + Vector3(0, 0.24, -0.02), 0.220 * chest_scale, 0.138, 16, 0.16),
		_ellipse_ring(origins[b.Neck] + Vector3(0, 0.02, 0), 0.098, 0.090, 16, 0.10)
	]
	_add_loft(st_robe, torso_rings, false, true, PackedInt32Array([b.Chest, b.Spine, b.Hips, 0]), PackedFloat32Array([1, 0, 0, 0]), 2.0, 4.0)
	for arm_pair in [["LeftUpperArm", "LeftLowerArm"], ["RightUpperArm", "RightLowerArm"]]:
		var upper: int = b[arm_pair[0]]
		var elbow: int = b[arm_pair[1]]
		var sleeve: Vector3 = origins[upper].lerp(origins[elbow], 0.72)
		_limb_loft(st_robe, origins[upper], sleeve, 0.084, 0.114, upper, upper, 12, 3, true)
		_limb_loft(st_robe, sleeve, origins[elbow], 0.114, 0.079, upper, elbow, 12, 2, true)
	if driver == 2:
		_add_loft(
			st_robe,
			[
				_ellipse_ring(origins[b.Head] + Vector3(0, 0.145, 0.01), 0.158, 0.172, 20, 0.0),
				_ellipse_ring(origins[b.Head] + Vector3(0, 0.188, 0.01), 0.155, 0.168, 20, 0.0)
			],
			false,
			false,
			PackedInt32Array([b.Head, 0, 0, 0]),
			PackedFloat32Array([1.0, 0.0, 0.0, 0.0])
		)
	var st_gold := SurfaceTool.new()
	st_gold.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_trim := SurfaceTool.new()
	st_trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var collar: Vector3 = origins[b.Neck] + Vector3(0, 0.044, -0.01)
	_limb_loft(st_robe, collar - Vector3.UP * 0.045, collar, 0.104, 0.079, b.Neck, b.Neck, 20, 1)
	_limb_loft(st_gold, collar - Vector3.UP * 0.007, collar, 0.085, 0.081, b.Neck, b.Neck, 20, 1)
	_limb_loft(st_trim, collar, collar + Vector3.UP * 0.01, 0.081, 0.075, b.Neck, b.Neck, 20, 1, true)
	if driver == 4:
		var flower: Vector3 = origins[b.Head] + Vector3(-0.139, 0.145, -0.099)
		for i in 5:
			var angle := TAU * i / 5
			var axis := Vector3(cos(angle), sin(angle), -0.18)
			_limb_loft(st_trim, flower, flower + axis * 0.034, 0.006, 0.014, b.Head, b.Head, 8, 1, true)
		_limb_loft(st_gold, flower, flower + Vector3.FORWARD * 0.018, 0.014, 0.012, b.Head, b.Head, 10, 1, true)
		_limb_loft(st_gold, flower, flower + Vector3(-0.014, -0.094, 0), 0.003, 0.003, b.Head, b.Head, 6, 1)
		_limb_loft(st_robe, flower + Vector3(-0.014, -0.085, 0), flower + Vector3(-0.014, -0.122, 0), 0.009, 0.006, b.Head, b.Head, 8, 1, true)
	costume(st_robe, driver, "robe", b, origins)
	st_robe.generate_normals()
	var robe_arr := st_robe.commit_to_arrays()
	# Shared positions need identical weights or the robe splits when the rider leans.
	var robe_weights: PackedFloat32Array = robe_arr[Mesh.ARRAY_WEIGHTS]
	for i in robe_arr[Mesh.ARRAY_VERTEX].size():
		if robe_arr[Mesh.ARRAY_BONES][4 * i] == b.Chest:
			var y: float = robe_arr[Mesh.ARRAY_VERTEX][i].y
			var chest := smoothstep(origins[b.Spine].y, origins[b.Chest].y, y)
			var hips := 1.0 - smoothstep(origins[b.Hips].y, origins[b.Spine].y, y)
			robe_weights[4 * i] = chest
			robe_weights[4 * i + 1] = 1.0 - chest - hips
			robe_weights[4 * i + 2] = hips
	robe_arr[Mesh.ARRAY_WEIGHTS] = robe_weights
	var robe_zero := PackedVector3Array()
	robe_zero.resize(robe_arr[Mesh.ARRAY_VERTEX].size())
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, robe_arr, [_blend_array(robe_arr, robe_zero)])
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat_robe)

	# Surface 2: Crisp Cross-Collar, Hakama Trousers & Silk Ribbons (Mat_Robe_Trim)
	var chest_center: Vector3 = origins[b.Chest]
	for side in [-1.0, 1.0]:
		var lapel := [
			origins[b.Neck] + Vector3(side * 0.092, 0.022, -0.048),
			chest_center + Vector3(side * 0.117, 0.255, -0.156),
			chest_center + Vector3(side * 0.074, 0.165, -0.176),
			chest_center + Vector3(side * 0.012, 0.075, -0.178),
			origins[b.Spine] + Vector3(-side * 0.042, 0.010, -0.158)
		]
		_lapel(st_trim, b.Chest, lapel, side, false)
		_lapel(st_gold, b.Chest, lapel, side, true)
		var upper: int = b.LeftUpperArm if side < 0 else b.RightUpperArm
		var lower: int = b.LeftLowerArm if side < 0 else b.RightLowerArm
		var cuff: Vector3 = origins[upper].lerp(origins[lower], 0.72)
		_limb_loft(st_trim, cuff, cuff.lerp(origins[lower], 0.38), 0.116, 0.108, upper, upper, 12, 1)
		var leg_u := "LeftUpperLeg" if side < 0 else "RightUpperLeg"
		var leg_l := "LeftLowerLeg" if side < 0 else "RightLowerLeg"
		_limb_loft(st_trim, origins[b[leg_u]], origins[b[leg_l]], 0.102, 0.084, b[leg_u], b[leg_l], 12, 4, true)
	# Slender flowing silk ribbons flaring gently behind the shoulders
	_add_bone_chain_hair(st_trim, [b.Ribbon_L_01, b.Ribbon_L_02, b.Ribbon_L_03], origins[b.Ribbon_L_01], [0.014, 0.004], -0.095, 0.24)
	_add_bone_chain_hair(st_trim, [b.Ribbon_R_01, b.Ribbon_R_02, b.Ribbon_R_03], origins[b.Ribbon_R_01], [0.014, 0.004], 0.095, 0.24)
	st_trim.generate_normals()
	var trim_arr := st_trim.commit_to_arrays()
	var trim_zero := PackedVector3Array()
	trim_zero.resize(trim_arr[Mesh.ARRAY_VERTEX].size())
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, trim_arr, [_blend_array(trim_arr, trim_zero)])
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat_trim)

	# Surface 3: Full Hair Cap, Parted Forehead Bangs, Side Locks, Capped Topknot & Back Hair (Mat_Hair)
	var st_hair := SurfaceTool.new()
	st_hair.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ho: Vector3 = origins[b.Head]
	_add_hair_cap(st_hair, ho, b.Head)
	_fringe(st_hair, b.Head, ho, driver)
	var bun := [
		_ellipse_ring(ho + Vector3(0, 0.236, 0.06), 0.052, 0.052, 16),
		_ellipse_ring(ho + Vector3(0, 0.314, 0.06), 0.060, 0.060, 16),
		_ellipse_ring(ho + Vector3(0, 0.342, 0.06), 0.053, 0.053, 16),
		_ellipse_ring(ho + Vector3(0, 0.360, 0.06), 0.027, 0.027, 16)
	]
	_add_loft(st_hair, bun, false, true, PackedInt32Array([b.Head, 0, 0, 0]), PackedFloat32Array([1.0, 0.0, 0.0, 0.0]), 1.0, 1.0)
	# Weighted flowing back ponytail / side twin locks
	var tail_w := [0.068, 0.022] if driver != 1 else [0.082, 0.034]
	_add_bone_chain_hair(st_hair, [b.Hair_Back_01, b.Hair_Back_02, b.Hair_Back_03, b.Hair_Back_04], origins[b.Hair_Back_01], tail_w, 0.0, 0.58)
	if driver == 3:
		_add_bone_chain_hair(st_hair, [b.Hair_Back_01, b.Hair_Back_02, b.Hair_Back_03], origins[b.Hair_Back_01] + Vector3(-0.08, -0.06, -0.04), [0.030, 0.010], -0.05, 0.72)
		_add_bone_chain_hair(st_hair, [b.Hair_Back_01, b.Hair_Back_02, b.Hair_Back_03], origins[b.Hair_Back_01] + Vector3(0.08, -0.06, -0.04), [0.030, 0.010], 0.05, 0.72)
	st_hair.generate_normals()
	var hair_arr := st_hair.commit_to_arrays()
	var hair_zero := PackedVector3Array()
	hair_zero.resize(hair_arr[Mesh.ARRAY_VERTEX].size())
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, hair_arr, [_blend_array(hair_arr, hair_zero)])
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat_hair)

	# Surface 4: Gold Shoulder Pauldrons, Waist Belt, Armored Bracers & Shin Guards (Mat_Metal_Gold)
	_limb_loft(st_gold, origins[b.Hips] + Vector3(0, 0.14, 0), origins[b.Hips] + Vector3(0, 0.22, 0), 0.205, 0.195, b.Hips, b.Spine, 16, 2)
	for side in [-1.0, 1.0]:
		var u_key := "LeftUpperArm" if side < 0 else "RightUpperArm"
		var l_key := "LeftLowerArm" if side < 0 else "RightLowerArm"
		var h_key := "LeftHand" if side < 0 else "RightHand"
		var ll_key := "LeftLowerLeg" if side < 0 else "RightLowerLeg"
		var f_key := "LeftFoot" if side < 0 else "RightFoot"
		var forearm: Vector3 = origins[b[l_key]]
		var wrist: Vector3 = origins[b[h_key]]
		_limb_loft(st_gold, forearm, forearm.lerp(wrist, 0.92), 0.072, 0.052, b[l_key], b[l_key], 12, 3, true)
		for t in [0.14, 0.74]:
			var r: float = 0.082 - t * 0.02
			_limb_loft(st_gold, forearm.lerp(wrist, t), forearm.lerp(wrist, t + 0.085), r, r - 0.006, b[l_key], b[l_key], 12, 1, true)
		var edge: Vector3 = origins[b[u_key]].lerp(forearm, 0.71)
		_limb_loft(st_gold, edge, edge.lerp(forearm, 0.09), 0.118, 0.118, b[u_key], b[u_key], 12, 1)
		_limb_loft(st_gold, origins[b[ll_key]], origins[b[f_key]], 0.076, 0.060, b[ll_key], b[f_key], 10, 3, true)
	costume(st_gold, driver, "gold", b, origins)
	st_gold.generate_normals()
	var gold_arr := st_gold.commit_to_arrays()
	var gold_zero := PackedVector3Array()
	gold_zero.resize(gold_arr[Mesh.ARRAY_VERTEX].size())
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, gold_arr, [_blend_array(gold_arr, gold_zero)])
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat_gold)

	# Surface 5: Warm Leather Driving Gloves & Boot Tips (Mat_Leather) - snugly grips wheel without skin clipping
	var st_leather := SurfaceTool.new()
	st_leather.begin(Mesh.PRIMITIVE_TRIANGLES)
	costume(st_leather, driver, "leather", b, origins)
	st_leather.generate_normals()
	var leather_arr := st_leather.commit_to_arrays()
	var leather_zero := PackedVector3Array()
	leather_zero.resize(leather_arr[Mesh.ARRAY_VERTEX].size())
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, leather_arr, [_blend_array(leather_arr, leather_zero)])
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat_leather)

	var jade := SurfaceTool.new()
	jade.begin(Mesh.PRIMITIVE_TRIANGLES)
	costume(jade, driver, "jade", b, origins)
	jade.generate_normals()
	var pendant := jade.commit_to_arrays()
	var rest := PackedVector3Array()
	rest.resize(pendant[Mesh.ARRAY_VERTEX].size())
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, pendant, [_blend_array(pendant, rest)])
	mesh.surface_set_material(mesh.get_surface_count() - 1, make_mat("Mat_Jade", Color(IRIS_HEX[driver]), 0.19, 0.26))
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
