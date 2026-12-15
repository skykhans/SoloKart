extends SceneTree

const DRIVER_NAMES := ["lingyun", "canglan", "chiyu", "shuanghua"]
const HAIR_HEX := ["201c1b", "1b2433", "3b1d1a", "c9d4de"]
const TRIM_HEX := ["f5f2eb", "d8e8f2", "f5dfd5", "e6f2f5"]
const ROBE_HEX := ["438d7b", "30558b", "a34030", "c8d8e8"]
const IRIS_HEX := ["2d8570", "2e62a8", "c95b26", "4ea4c4"]
const BONE_LIST := [
	["Root", -1, Vector3(0, 0, 0)],
	["Hips", 0, Vector3(0, 0.64, 0.14)],
	["Spine", 1, Vector3(0, 0.20, -0.01)],
	["Chest", 2, Vector3(0, 0.24, -0.03)],
	["Neck", 3, Vector3(0, 0.28, -0.04)],
	["Head", 4, Vector3(0, 0.10, -0.02)],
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
	["Hair_Back_01", 5, Vector3(0.0, 0.22, 0.14)],
	["Hair_Back_02", 20, Vector3(0.0, -0.15, 0.14)],
	["Hair_Back_03", 21, Vector3(0.0, -0.15, 0.14)],
	["Hair_Back_04", 22, Vector3(0.0, -0.15, 0.14)],
	["Ribbon_L_01", 5, Vector3(-0.10, 0.24, 0.17)],
	["Ribbon_L_02", 24, Vector3(-0.04, -0.16, 0.16)],
	["Ribbon_L_03", 25, Vector3(-0.04, -0.16, 0.16)],
	["Ribbon_R_01", 5, Vector3(0.10, 0.24, 0.17)],
	["Ribbon_R_02", 27, Vector3(0.04, -0.16, 0.16)],
	["Ribbon_R_03", 28, Vector3(0.04, -0.16, 0.16)]
]


func _initialize():
	DirAccess.make_dir_recursive_absolute("res://assets/characters/drivers")
	DirAccess.make_dir_recursive_absolute("res://assets/characters/crowns")
	var silk_tex := paint_silk_texture()
	var hair_tex := paint_hair_texture()
	var gold_tex := paint_gold_texture()
	for i in DRIVER_NAMES.size():
		var face_tex := paint_face_texture(i)
		var scene := build_driver_scene(i, face_tex, silk_tex, hair_tex, gold_tex)
		export_scene(scene, "res://assets/characters/drivers/%s.glb" % DRIVER_NAMES[i])
		scene.free()
		print("Built driver: ", DRIVER_NAMES[i])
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


func _blend(img: Image, x: int, y: int, c: Color, a: float):
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height() or a <= 0.0:
		return
	var dst := img.get_pixel(x, y)
	img.set_pixel(x, y, dst.lerp(c, clampf(a, 0.0, 1.0)))


func paint_face_texture(driver: int) -> ImageTexture:
	var w := 512
	var h := 512
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var base := Color("f5cbb0")
	var shade := Color("dfa489")
	var cheek_tint := Color("efb19c")
	var iris_col := Color(IRIS_HEX[driver])
	var brow_col := Color(HAIR_HEX[driver]).darkened(0.25 if driver == 3 else 0.0)
	var lash_col := Color("191112")
	var lip_col := Color("be6758")
	img.fill(base)
	for py in h:
		var v := float(py) / h
		for px in w:
			var u := float(px) / w
			var dx := absf(u - 0.5)
			# Chin / jawline subtle shading & warm cheek tint
			if v > 0.72:
				var chin_w := clampf((v - 0.72) / 0.20, 0.0, 1.0)
				_blend(img, px, py, shade, chin_w * 0.42)
			var cheek_d := Vector2((dx - 0.16) / 0.11, (v - 0.56) / 0.065).length()
			if cheek_d < 1.0:
				_blend(img, px, py, cheek_tint, pow(1.0 - cheek_d, 2.0) * 0.28)
			# Nose bridge highlight & underside shadow
			if dx < 0.025 and v > 0.44 and v < 0.62:
				_blend(img, px, py, Color("ffe5d2"), (1.0 - dx / 0.025) * 0.25)
			var nose_d := Vector2(dx / 0.032, (v - 0.625) / 0.015).length()
			if nose_d < 1.0:
				_blend(img, px, py, shade, (1.0 - nose_d) * 0.48)
			# Mouth (confident Xianxia slight smile)
			if dx < 0.070:
				var mouth_y := 0.725 - dx * dx * 1.4
				var md := absf(v - mouth_y)
				if md < 0.008:
					_blend(img, px, py, lip_col, (1.0 - md / 0.008) * (1.0 - dx / 0.075))
				elif v > mouth_y + 0.008 and v < mouth_y + 0.024 and dx < 0.042:
					_blend(img, px, py, Color("ffd7c4"), 0.22 * (1.0 - dx / 0.042))
			# Eyes & Brows (mirrored at u = 0.5 +- 0.135)
			if dx > 0.055 and dx < 0.235 and v > 0.30 and v < 0.56:
				var ex := (dx - 0.135) / 0.078
				var ey := (v - 0.465 + (dx - 0.135) * 0.14) / 0.042
				var eye_r := Vector2(ex, ey).length()
				# Upper socket shadow
				if ex > -1.05 and ex < 1.05 and ey > -1.35 and ey < 0.75:
					if ey > -0.75 and ey < 0.72 and ex * ex + ey * ey * 1.15 < 0.96:
						var sclera := Color("faf9f5") if ey > -0.35 else Color("d8dde5")
						_blend(img, px, py, sclera, 0.98)
						# Iris centered slightly inward
						var ix := (dx - 0.128) / 0.034
						var iy := (v - 0.468) / 0.035
						var ir := Vector2(ix, iy).length()
						if ir < 1.0:
							var ring := iris_col.darkened(0.45) if ir > 0.78 else iris_col.lerp(iris_col.lightened(0.35), clampf((iy + 0.3) * 0.8, 0.0, 1.0))
							_blend(img, px, py, ring, clampf((1.0 - ir) * 4.0, 0.0, 1.0))
							if ir < 0.42:
								_blend(img, px, py, Color("130e14"), clampf((0.42 - ir) * 5.0, 0.0, 1.0))
							# Catchlights
							var hl1 := Vector2(ix + 0.34, iy + 0.36).length()
							if hl1 < 0.24:
								_blend(img, px, py, Color.WHITE, 0.95)
							var hl2 := Vector2(ix - 0.32, iy - 0.35).length()
							if hl2 < 0.13:
								_blend(img, px, py, Color("d9f8ff"), 0.85)
					# Sharp upper lash arc
					var lash_y := -0.72 + ex * ex * 0.48 - maxf(0.0, ex) * 0.16
					var ld := absf(ey - lash_y)
					if ld < 0.22 and ex > -1.05 and ex < 1.12:
						_blend(img, px, py, lash_col, clampf(1.0 - ld / 0.22, 0.0, 1.0))
					# Subtle lower lid line
					var low_d := absf(ey - (0.76 - ex * ex * 0.25))
					if low_d < 0.12 and ex > -0.65 and ex < 0.75:
						_blend(img, px, py, shade.darkened(0.25), (1.0 - low_d / 0.12) * 0.55)
				# Sword eyebrow above eye
				var bx := (dx - 0.138) / 0.092
				if bx > -1.0 and bx < 1.0:
					var brow_y := 0.368 - bx * 0.022 + bx * bx * 0.008
					var thick := 0.011 * (1.0 - maxf(0.0, bx) * 0.55)
					var bd := absf(v - brow_y)
					if bd < thick:
						_blend(img, px, py, brow_col, clampf((1.0 - bd / thick) * 1.4, 0.0, 1.0))
			# Shuanghua forehead crescent mark
			if driver == 3 and dx < 0.028 and v > 0.27 and v < 0.34:
				var c_d := Vector2(dx / 0.020, (v - 0.305) / 0.025).length()
				var inner := Vector2(dx / 0.015, (v - 0.296) / 0.020).length()
				if c_d < 1.0 and inner > 0.85:
					_blend(img, px, py, Color("7ee8ff"), 0.90)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func paint_silk_texture() -> ImageTexture:
	var s := 256
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			var u := float(x) / s * TAU * 4.0
			var v := float(y) / s * TAU * 4.0
			var weave := 0.96 + 0.03 * sin((x + y) * 1.3)
			var brocade := sin(u + sin(v)) * cos(v - sin(u))
			var val := clampf(weave + (0.07 if brocade > 0.45 else -0.04), 0.76, 1.0)
			img.set_pixel(x, y, Color(val, val, val, 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func paint_hair_texture() -> ImageTexture:
	var s := 256
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		var v := float(y) / s
		var shine := exp(-pow((v - 0.36) / 0.11, 2.0)) * 0.22
		for x in s:
			var u := float(x) / s
			var strand := 0.84 + 0.11 * sin(u * TAU * 36.0 + sin(v * TAU * 2.0) * 1.4)
			var val := clampf(strand + shine, 0.70, 1.0)
			img.set_pixel(x, y, Color(val, val, val, 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func paint_gold_texture() -> ImageTexture:
	var s := 128
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			var v := 0.90 + 0.08 * sin(float(x) * 0.35 + float(y) * 0.12)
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


func _add_loft(
	st: SurfaceTool,
	rings: Array,
	closed_cap_start: bool,
	closed_cap_end: bool,
	bones: PackedInt32Array,
	weights: PackedFloat32Array,
	u_scale := 1.0,
	v_scale := 1.0
):
	var segs: int = rings[0].size()
	for r in rings.size() - 1:
		var a: Array = rings[r]
		var b: Array = rings[r + 1]
		var v0 := float(r) / maxf(1.0, rings.size() - 1) * v_scale
		var v1 := float(r + 1) / maxf(1.0, rings.size() - 1) * v_scale
		for i in segs:
			var j := (i + 1) % segs
			var u0 := float(i) / segs * u_scale
			var u1 := float(i + 1) / segs * u_scale
			var pa: Vector3 = a[i]
			var pb: Vector3 = a[j]
			var pc: Vector3 = b[j]
			var pd: Vector3 = b[i]
			for vert_uv in [[pa, Vector2(u0, v0)], [pb, Vector2(u1, v0)], [pc, Vector2(u1, v1)], [pa, Vector2(u0, v0)], [pc, Vector2(u1, v1)], [pd, Vector2(u0, v1)]]:
				_skin_vertex(st, bones, weights)
				st.set_uv(vert_uv[1])
				st.add_vertex(vert_uv[0])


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
	steps := 4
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
		for i in segs:
			var j := (i + 1) % segs
			var bones := PackedInt32Array([bone0, bone1, 0, 0])
			var weights := PackedFloat32Array([w0, w1, 0.0, 0.0])
			for vert in [a[i], a[j], b[j], a[i], b[j], b[i]]:
				_skin_vertex(st, bones, weights)
				st.set_uv(Vector2(float(i) / segs, t))
				st.add_vertex(vert)


func build_sculpted_head_surface(head_origin: Vector3, head_bone: int, neck_bone: int, mat: Material) -> Dictionary:
	var segs := 32
	var stacks := 22
	var st_base := SurfaceTool.new()
	var st_blink := SurfaceTool.new()
	st_base.begin(Mesh.PRIMITIVE_TRIANGLES)
	st_blink.begin(Mesh.PRIMITIVE_TRIANGLES)

	var grid_base := []
	var grid_blink := []
	var uvs := []
	for r in stacks + 1:
		var phi := PI * float(r) / stacks
		var v_row := []
		var v_blink_row := []
		var uv_row := []
		for c in segs + 1:
			var theta := TAU * float(c) / segs - PI
			# theta = 0 faces -Z (front)
			var sx := sin(phi) * sin(theta)
			var sy := cos(phi)
			var sz := -sin(phi) * cos(theta)
			# Anime sculpted head proportions
			var rx := 0.145
			var ry := 0.170
			var rz := 0.156
			# Taper jawline/chin below eye line
			var chin_factor := clampf((phi - 1.58) / 1.15, 0.0, 1.0)
			rx *= 1.0 - 0.42 * chin_factor
			rz *= 1.0 - 0.28 * chin_factor
			var front := maxf(0.0, -sz)
			# Sculpt nose bridge & subtle chin point
			var nose := exp(-pow(theta / 0.18, 2.0)) * exp(-pow((phi - 1.72) / 0.24, 2.0)) * 0.022
			# Subtle eye socket depression under brow
			var eye_socket := exp(-pow((absf(theta) - 0.42) / 0.24, 2.0)) * exp(-pow((phi - 1.54) / 0.16, 2.0)) * 0.008
			var p := head_origin + Vector3(sx * rx, sy * ry + 0.07, sz * rz - nose + eye_socket)
			var p_blink := p
			# Blink morph pulls upper eye region gently down
			if front > 0.35 and absf(theta) > 0.18 and absf(theta) < 0.65 and phi > 1.38 and phi < 1.60:
				p_blink.y -= 0.018 * (1.0 - absf(phi - 1.49) / 0.11)
			var uv := Vector2(0.05, 0.05)
			if sz < 0.08:
				uv.x = clampf(0.5 + theta / PI * 0.88, 0.08, 0.92)
				uv.y = clampf(0.5 - (p.y - head_origin.y - 0.065) / 0.34 * 0.92, 0.06, 0.94)
			v_row.append(p)
			v_blink_row.append(p_blink)
			uv_row.append(uv)
		grid_base.append(v_row)
		grid_blink.append(v_blink_row)
		uvs.append(uv_row)

	var bones := PackedInt32Array([head_bone, neck_bone, 0, 0])
	var weights := PackedFloat32Array([1.0, 0.0, 0.0, 0.0])
	for r in stacks:
		for c in segs:
			for tri in [[r, c], [r, c + 1], [r + 1, c + 1], [r, c], [r + 1, c + 1], [r + 1, c]]:
				var rr: int = tri[0]
				var cc: int = tri[1]
				_skin_vertex(st_base, bones, weights)
				st_base.set_uv(uvs[rr][cc])
				st_base.add_vertex(grid_base[rr][cc])
				_skin_vertex(st_blink, bones, weights)
				st_blink.set_uv(uvs[rr][cc])
				st_blink.add_vertex(grid_blink[rr][cc])

	# Add ears & sculpted hands on steering grips
	for side in [-1.0, 1.0]:
		var ear := head_origin + Vector3(side * 0.145, 0.045, 0.01)
		_limb_loft(st_base, ear + Vector3(0, -0.025, 0), ear + Vector3(0, 0.032, 0.01), 0.022, 0.018, head_bone, head_bone, 8, 2)
		_limb_loft(st_blink, ear + Vector3(0, -0.025, 0), ear + Vector3(0, 0.032, 0.01), 0.022, 0.018, head_bone, head_bone, 8, 2)

	st_base.generate_normals()
	st_blink.generate_normals()
	st_base.set_material(mat)
	var base_arr := st_base.commit_to_arrays()
	var blink_arr := st_blink.commit_to_arrays()
	var base_verts: PackedVector3Array = base_arr[Mesh.ARRAY_VERTEX]
	var blink_verts: PackedVector3Array = blink_arr[Mesh.ARRAY_VERTEX]
	var delta := PackedVector3Array()
	delta.resize(base_verts.size())
	for i in base_verts.size():
		delta[i] = blink_verts[i] - base_verts[i]
	return {"arrays": base_arr, "delta": delta, "material": mat}


func _add_bang_strand(st: SurfaceTool, points: Array, widths: Array, bone_id: int):
	var bones := PackedInt32Array([bone_id, 0, 0, 0])
	var weights := PackedFloat32Array([1.0, 0.0, 0.0, 0.0])
	var rings := []
	for i in points.size():
		var p: Vector3 = points[i]
		var w: float = widths[i]
		var tang: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var out_dir := Vector3(p.x, 0.0, p.z - 0.02).normalized()
		var side: Vector3 = tang.cross(out_dir).normalized()
		var thick := w * 0.28
		rings.append([p - side * w, p + out_dir * thick, p + side * w, p - out_dir * thick * 0.5])
	_add_loft(st, rings, false, false, bones, weights, 1.0, 1.0)


func _add_bone_chain_hair(st: SurfaceTool, chain_bones: Array, origin: Vector3, radii: Array, spread_x := 0.0):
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
		var center := origin + Vector3(spread_x * (1.0 + t * 0.6), -t * 0.58, t * 0.42 + 0.06 * sin(PI * t))
		var rx: float = lerpf(radii[0], radii[1], pow(t, 1.4))
		var rz: float = rx * 0.65
		rings.append(_ellipse_ring(center, rx, rz, segs, -0.55))
		ring_bones.append([chain_bones[b0], chain_bones[b1], 1.0 - w1, w1])
	for r in rings.size() - 1:
		var a: Array = rings[r]
		var b: Array = rings[r + 1]
		var rb: Array = ring_bones[r]
		var bones := PackedInt32Array([rb[0], rb[1], 0, 0])
		var weights := PackedFloat32Array([rb[2], rb[3], 0.0, 0.0])
		var v0 := float(r) / (rings.size() - 1)
		var v1 := float(r + 1) / (rings.size() - 1)
		for i in segs:
			var j := (i + 1) % segs
			var u0 := float(i) / segs
			var u1 := float(i + 1) / segs
			for vert_uv in [[a[i], Vector2(u0, v0)], [a[j], Vector2(u1, v0)], [b[j], Vector2(u1, v1)], [a[i], Vector2(u0, v0)], [b[j], Vector2(u1, v1)], [b[i], Vector2(u0, v1)]]:
				_skin_vertex(st, bones, weights)
				st.set_uv(vert_uv[1])
				st.add_vertex(vert_uv[0])


func _blend_array(main_arr: Array, delta: PackedVector3Array) -> Array:
	var bs := []
	bs.resize(Mesh.ARRAY_MAX)
	bs[Mesh.ARRAY_VERTEX] = delta
	bs[Mesh.ARRAY_NORMAL] = main_arr[Mesh.ARRAY_NORMAL]
	return bs


func build_driver_scene(driver: int, face_tex: Texture2D, silk_tex: Texture2D, hair_tex: Texture2D, gold_tex: Texture2D) -> Node3D:
	var root_node := Node3D.new()
	root_node.name = "DriverRoot"
	var rig_info := build_skeleton(root_node)
	var skel: Skeleton3D = rig_info.skel
	var b: Dictionary = rig_info.bones
	var origins := _bone_rest_origins(skel)

	var mat_robe := make_mat("Mat_Robe_Primary", Color(ROBE_HEX[driver]), 0.50, 0.0, silk_tex)
	var mat_trim := make_mat("Mat_Robe_Trim", Color(TRIM_HEX[driver]), 0.52, 0.0, silk_tex)
	var mat_skin := make_mat("Mat_Skin", Color.WHITE, 0.62, 0.0, face_tex)
	var mat_hair := make_mat("Mat_Hair", Color(HAIR_HEX[driver]), 0.39, 0.0, hair_tex)
	var mat_gold := make_mat("Mat_Metal_Gold", Color("d1a45c"), 0.24, 0.56, gold_tex)

	var mesh := ArrayMesh.new()
	mesh.add_blend_shape("blink")

	# Surface 0: Sculpted Head + Neck + Hands (Mat_Skin) with blink BlendShape
	var head_data := build_sculpted_head_surface(origins[b.Head], b.Head, b.Neck, mat_skin)
	var st_skin_extra := SurfaceTool.new()
	st_skin_extra.begin(Mesh.PRIMITIVE_TRIANGLES)
	_limb_loft(st_skin_extra, origins[b.Neck] - Vector3(0, 0.04, 0), origins[b.Head] + Vector3(0, 0.04, 0), 0.068, 0.062, b.Neck, b.Head, 14, 3)
	for side_key in [["LeftLowerArm", "LeftHand"], ["RightLowerArm", "RightHand"]]:
		var p_hand: Vector3 = origins[b[side_key[1]]]
		_limb_loft(st_skin_extra, p_hand + Vector3(0, 0, 0.03), p_hand + Vector3(0, -0.01, -0.065), 0.052, 0.042, b[side_key[1]], b[side_key[1]], 10, 3)
	st_skin_extra.generate_normals()
	var extra_arr := st_skin_extra.commit_to_arrays()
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
	var torso_rings := [
		_ellipse_ring(origins[b.Hips] + Vector3(0, -0.02, 0), 0.22, 0.16, 16, 0.08),
		_ellipse_ring(origins[b.Spine], 0.185, 0.14, 16, 0.12),
		_ellipse_ring(origins[b.Chest] + Vector3(0, 0.08, 0), 0.245, 0.165, 16, 0.18),
		_ellipse_ring(origins[b.Chest] + Vector3(0, 0.24, -0.03), 0.22, 0.14, 16, 0.16),
		_ellipse_ring(origins[b.Neck] + Vector3(0, 0.02, 0), 0.105, 0.095, 16, 0.10)
	]
	var torso_bones := [
		[b.Hips, b.Spine, 0.8, 0.2],
		[b.Spine, b.Chest, 0.7, 0.3],
		[b.Chest, b.Spine, 0.85, 0.15],
		[b.Chest, b.Neck, 0.85, 0.15]
	]
	for r in torso_rings.size() - 1:
		var tb: Array = torso_bones[r]
		_add_loft(st_robe, [torso_rings[r], torso_rings[r + 1]], false, false, PackedInt32Array([tb[0], tb[1], 0, 0]), PackedFloat32Array([tb[2], tb[3], 0.0, 0.0]), 2.0, 1.0)
	for arm_pair in [["LeftUpperArm", "LeftLowerArm"], ["RightUpperArm", "RightLowerArm"]]:
		_limb_loft(st_robe, origins[b[arm_pair[0]]], origins[b[arm_pair[1]]], 0.082, 0.105, b[arm_pair[0]], b[arm_pair[1]], 12, 4)
	if driver == 2:
		_add_loft(
			st_robe,
			[
				_ellipse_ring(origins[b.Head] + Vector3(0, 0.145, 0.01), 0.158, 0.165, 18, 0.0),
				_ellipse_ring(origins[b.Head] + Vector3(0, 0.185, 0.01), 0.156, 0.163, 18, 0.0)
			],
			false,
			false,
			PackedInt32Array([b.Head, 0, 0, 0]),
			PackedFloat32Array([1.0, 0.0, 0.0, 0.0])
		)
	st_robe.generate_normals()
	var robe_arr := st_robe.commit_to_arrays()
	var robe_zero := PackedVector3Array()
	robe_zero.resize(robe_arr[Mesh.ARRAY_VERTEX].size())
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, robe_arr, [_blend_array(robe_arr, robe_zero)])
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat_robe)

	# Surface 2: Inner Cross-Collar, Hakama Trousers & Silk Ribbons (Mat_Robe_Trim)
	var st_trim := SurfaceTool.new()
	st_trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0, 1.0]:
		var lapel := [
			origins[b.Chest] + Vector3(side * 0.12, 0.25, -0.08),
			origins[b.Chest] + Vector3(side * 0.04, 0.14, -0.155),
			origins[b.Spine] + Vector3(-side * 0.02, 0.03, -0.145)
		]
		_add_bang_strand(st_trim, lapel, [0.042, 0.045, 0.035], b.Chest)
		var leg_u := "LeftUpperLeg" if side < 0 else "RightUpperLeg"
		var leg_l := "LeftLowerLeg" if side < 0 else "RightLowerLeg"
		_limb_loft(st_trim, origins[b[leg_u]], origins[b[leg_l]], 0.105, 0.085, b[leg_u], b[leg_l], 12, 4)
	_add_bone_chain_hair(st_trim, [b.Ribbon_L_01, b.Ribbon_L_02, b.Ribbon_L_03], origins[b.Ribbon_L_01], [0.026, 0.008], -0.05)
	_add_bone_chain_hair(st_trim, [b.Ribbon_R_01, b.Ribbon_R_02, b.Ribbon_R_03], origins[b.Ribbon_R_01], [0.026, 0.008], 0.05)
	st_trim.generate_normals()
	var trim_arr := st_trim.commit_to_arrays()
	var trim_zero := PackedVector3Array()
	trim_zero.resize(trim_arr[Mesh.ARRAY_VERTEX].size())
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, trim_arr, [_blend_array(trim_arr, trim_zero)])
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat_trim)

	# Surface 3: Sculpted Layered Hair + Swept Bangs + Weighted Back Ponytail (Mat_Hair)
	var st_hair := SurfaceTool.new()
	st_hair.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ho: Vector3 = origins[b.Head]
	var hair_rings := [
		_ellipse_ring(ho + Vector3(0, 0.22, 0.05), 0.06, 0.06, 18),
		_ellipse_ring(ho + Vector3(0, 0.18, 0.04), 0.155, 0.165, 18),
		_ellipse_ring(ho + Vector3(0, 0.09, 0.06), 0.162, 0.175, 18),
		_ellipse_ring(ho + Vector3(0, -0.02, 0.09), 0.135, 0.13, 18)
	]
	_add_loft(st_hair, hair_rings, false, false, PackedInt32Array([b.Head, 0, 0, 0]), PackedFloat32Array([1.0, 0.0, 0.0, 0.0]), 2.0, 1.0)
	# Swept bangs & cheek-framing locks
	for side in [-1.0, 1.0]:
		_add_bang_strand(
			st_hair,
			[
				ho + Vector3(side * 0.02, 0.20, -0.10),
				ho + Vector3(side * 0.075, 0.14, -0.155),
				ho + Vector3(side * 0.115, 0.05, -0.142),
				ho + Vector3(side * 0.130, -0.05, -0.095)
			],
			[0.036, 0.034, 0.024, 0.008],
			b.Head
		)
		_add_bang_strand(
			st_hair,
			[
				ho + Vector3(side * 0.09, 0.17, -0.07),
				ho + Vector3(side * 0.145, 0.06, -0.085),
				ho + Vector3(side * 0.152, -0.06, -0.055),
				ho + Vector3(side * 0.135, -0.15, -0.02)
			],
			[0.034, 0.030, 0.020, 0.006],
			b.Head
		)
	# Topknot bun
	var bun := [
		_ellipse_ring(ho + Vector3(0, 0.21, 0.06), 0.062, 0.062, 12),
		_ellipse_ring(ho + Vector3(0, 0.27, 0.06), 0.072, 0.072, 12),
		_ellipse_ring(ho + Vector3(0, 0.32, 0.06), 0.028, 0.028, 12)
	]
	_add_loft(st_hair, bun, false, false, PackedInt32Array([b.Head, 0, 0, 0]), PackedFloat32Array([1.0, 0.0, 0.0, 0.0]), 1.0, 1.0)
	# Weighted flowing back ponytail / cape locks
	var tail_w := [0.068, 0.020] if driver != 1 else [0.082, 0.032]
	_add_bone_chain_hair(st_hair, [b.Hair_Back_01, b.Hair_Back_02, b.Hair_Back_03, b.Hair_Back_04], origins[b.Hair_Back_01], tail_w, 0.0)
	if driver == 3:
		_add_bone_chain_hair(st_hair, [b.Hair_Back_01, b.Hair_Back_02, b.Hair_Back_03], origins[b.Hair_Back_01] + Vector3(-0.08, -0.06, -0.05), [0.032, 0.010], -0.04)
		_add_bone_chain_hair(st_hair, [b.Hair_Back_01, b.Hair_Back_02, b.Hair_Back_03], origins[b.Hair_Back_01] + Vector3(0.08, -0.06, -0.05), [0.032, 0.010], 0.04)
	st_hair.generate_normals()
	var hair_arr := st_hair.commit_to_arrays()
	var hair_zero := PackedVector3Array()
	hair_zero.resize(hair_arr[Mesh.ARRAY_VERTEX].size())
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, hair_arr, [_blend_array(hair_arr, hair_zero)])
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat_hair)

	# Surface 4: Gold Shoulder Armor, Belt, Bracers & Boots (Mat_Metal_Gold)
	var st_gold := SurfaceTool.new()
	st_gold.begin(Mesh.PRIMITIVE_TRIANGLES)
	_limb_loft(st_gold, origins[b.Hips] + Vector3(0, 0.14, 0), origins[b.Hips] + Vector3(0, 0.22, 0), 0.205, 0.195, b.Hips, b.Spine, 16, 2)
	for side in [-1.0, 1.0]:
		var sh_key := "LeftShoulder" if side < 0 else "RightShoulder"
		var u_key := "LeftUpperArm" if side < 0 else "RightUpperArm"
		var l_key := "LeftLowerArm" if side < 0 else "RightLowerArm"
		var h_key := "LeftHand" if side < 0 else "RightHand"
		var ll_key := "LeftLowerLeg" if side < 0 else "RightLowerLeg"
		var f_key := "LeftFoot" if side < 0 else "RightFoot"
		# Shoulder pauldron
		_limb_loft(st_gold, origins[b[u_key]] + Vector3(-side * 0.04, 0.04, 0), origins[b[u_key]] + Vector3(side * 0.09, -0.02, 0), 0.095, 0.075, b[sh_key], b[u_key], 10, 2)
		# Armored forearm bracer
		_limb_loft(st_gold, origins[b[l_key]], origins[b[h_key]] + Vector3(0, 0, 0.04), 0.072, 0.056, b[l_key], b[l_key], 12, 3)
		# Riding boots
		_limb_loft(st_gold, origins[b[ll_key]], origins[b[f_key]], 0.076, 0.062, b[ll_key], b[f_key], 10, 3)
	st_gold.generate_normals()
	var gold_arr := st_gold.commit_to_arrays()
	var gold_zero := PackedVector3Array()
	gold_zero.resize(gold_arr[Mesh.ARRAY_VERTEX].size())
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, gold_arr, [_blend_array(gold_arr, gold_zero)])
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat_gold)

	var body_inst := MeshInstance3D.new()
	body_inst.name = "DriverBody"
	body_inst.mesh = mesh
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

	# Crown base band around topknot (CrownSocket is at Head origin; topknot sits at (0, 0.24, 0.06))
	var base := Vector3(0, 0.23, 0.06)
	_add_loft(
		st_gold,
		[_ellipse_ring(base - Vector3(0, 0.025, 0), 0.080, 0.080, 16), _ellipse_ring(base + Vector3(0, 0.032, 0), 0.086, 0.086, 16)],
		false,
		false,
		PackedInt32Array([0, 0, 0, 0]),
		PackedFloat32Array([1.0, 0.0, 0.0, 0.0])
	)
	# Horizontal hairpin
	_limb_loft(st_gold, base + Vector3(-0.18, 0.025, 0.0), base + Vector3(0.18, 0.042, 0.0), 0.011, 0.008, 0, 0, 8, 2)
	_limb_loft(st_jade, base + Vector3(0.16, 0.040, 0.0), base + Vector3(0.21, 0.045, 0.0), 0.022, 0.014, 0, 0, 10, 2)
	# Front jewel
	_limb_loft(st_jade, base + Vector3(0, 0.005, -0.082), base + Vector3(0, 0.042, -0.092), 0.024, 0.018, 0, 0, 10, 2)
	if crown_id == 1:
		for side in [-1.0, 1.0]:
			_limb_loft(st_gold, base + Vector3(side * 0.065, 0.02, 0.0), base + Vector3(side * 0.135, 0.17, 0.02), 0.024, 0.005, 0, 0, 8, 3)
			_limb_loft(st_gold, base + Vector3(side * 0.045, 0.02, -0.03), base + Vector3(side * 0.085, 0.13, -0.04), 0.018, 0.004, 0, 0, 8, 2)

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
