extends SceneTree

const DRIVER_NAMES := ["lingyun", "canglan", "chiyu", "shuanghua"]
const HAIR_HEX := ["262124", "1d283b", "45211d", "ccd7e2"]
const TRIM_HEX := ["f5f2eb", "d8e8f2", "f5dfd5", "e6f2f5"]
const ROBE_HEX := ["438d7b", "30558b", "a34030", "c8d8e8"]
const IRIS_HEX := ["2ca388", "2f6ee0", "d95b26", "48bfe6"]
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


# Planar front projection maps u = 0.5 + x / 0.28, v = 0.5 - (y - center.y) / 0.32.
# Bottom-left swatch (u < 0.06, v < 0.06) holds neutral shaded neck/ear skin tone.
func paint_face_texture(driver: int) -> ImageTexture:
	var w := 512
	var h := 512
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var base := Color("f7ceb3")
	var neck_col := Color("ebb99c")
	var shade := Color("d6957a")
	var blush := Color("eb9f8b")
	var iris_col := Color(IRIS_HEX[driver])
	var brow_col := Color(HAIR_HEX[driver]).darkened(0.32 if driver == 3 else 0.12)
	var lash_col := Color("160f12")
	var lip_col := Color("a84f44")
	img.fill(base)
	for py in h:
		var v := float(py) / h
		for px in w:
			var u := float(px) / w
			if u < 0.055 and v < 0.055:
				img.set_pixel(px, py, neck_col)
				continue
			var dx := absf(u - 0.5)
			# Soft jaw/chin cel gradient and warm cheek tone
			if v > 0.74:
				var chin_w := clampf((v - 0.74) / 0.18, 0.0, 1.0)
				_blend(img, px, py, shade, chin_w * 0.45)
			var cheek_d := Vector2((dx - 0.19) / 0.11, (v - 0.555) / 0.065).length()
			if cheek_d < 1.0:
				_blend(img, px, py, blush, pow(1.0 - cheek_d, 1.8) * 0.32)
			# Nose bridge highlight & sharp triangular under-nose shadow
			if dx < 0.022 and v > 0.44 and v < 0.59:
				_blend(img, px, py, Color("ffe9d9"), (1.0 - dx / 0.022) * 0.32)
			var nose_d := Vector2(dx / 0.026, (v - 0.605) / 0.015).length()
			if nose_d < 1.0:
				_blend(img, px, py, shade, (1.0 - nose_d) * 0.75)
			# Expressive mouth line with subtle under-lip shadow
			if dx < 0.080:
				var smile_lift := dx * dx * (2.0 if driver != 1 else 0.7)
				var mouth_y := 0.708 - smile_lift
				var md := absf(v - mouth_y)
				if md < 0.0115:
					_blend(img, px, py, lip_col, clampf((1.0 - md / 0.0115) * 1.2, 0.0, 1.0) * (1.0 - dx / 0.084))
				elif v > mouth_y + 0.011 and v < mouth_y + 0.029 and dx < 0.046:
					_blend(img, px, py, shade, 0.34 * (1.0 - dx / 0.046))
			# Large expressive Xianxia eyes & sword brows (centered at dx = 0.165)
			if dx > 0.065 and dx < 0.275 and v > 0.28 and v < 0.54:
				var tilt_slope := 0.16 if driver == 2 else (0.06 if driver == 3 else 0.11)
				var ex := (dx - 0.165) / 0.088
				var ey := (v - 0.455 + (dx - 0.165) * tilt_slope) / 0.048
				if ex > -1.08 and ex < 1.12 and ey > -1.45 and ey < 0.85:
					# Soft upper eyelid shadow
					if ey > -0.95 and ey < -0.58 and ex > -0.85 and ex < 0.90:
						_blend(img, px, py, shade, 0.32 * (1.0 - absf(ex) * 0.7))
					# Sclera + Iris + Pupil + Dual Catchlights
					if ey > -0.78 and ey < 0.76 and ex * ex + ey * ey * 1.12 < 0.98:
						var sclera := Color("fcfbf7") if ey > -0.25 else Color("cfd5df")
						_blend(img, px, py, sclera, 0.99)
						var ix := (dx - 0.158) / 0.042
						var iy := (v - 0.458) / 0.043
						var ir := Vector2(ix, iy).length()
						if ir < 1.0:
							var outer_rim := iris_col.darkened(0.55)
							var glow_bot := iris_col.lightened(0.45)
							var vert_t := clampf((iy + 0.45) * 0.78, 0.0, 1.0)
							var iris_grad := iris_col.darkened(0.28).lerp(glow_bot, vert_t)
							var col := iris_grad.lerp(outer_rim, clampf((ir - 0.66) / 0.34, 0.0, 1.0))
							_blend(img, px, py, col, clampf((1.0 - ir) * 4.5, 0.0, 1.0))
							if ir < 0.44:
								_blend(img, px, py, Color("110c14"), clampf((0.44 - ir) * 5.0, 0.0, 1.0))
							var hl1 := Vector2(ix + 0.34, iy + 0.36).length()
							if hl1 < 0.28:
								_blend(img, px, py, Color.WHITE, 0.98)
							var hl2 := Vector2(ix - 0.34, iy - 0.38).length()
							if hl2 < 0.16:
								_blend(img, px, py, Color("dcfaff"), 0.90)
					# Bold curved upper lash with outer eyeliner wing
					var lash_y := -0.76 + ex * ex * 0.46 - maxf(0.0, ex) * 0.18
					var ld := absf(ey - lash_y)
					var lash_thick := 0.27 if ex > -0.85 else 0.18
					if ld < lash_thick and ex > -1.02 and ex < 1.15:
						_blend(img, px, py, lash_col, clampf((1.0 - ld / lash_thick) * 1.4, 0.0, 1.0))
					# Subtle double-eyelid fold above upper lash
					var crease_d := absf(ey - (lash_y - 0.44))
					if crease_d < 0.09 and ex > -0.75 and ex < 0.78:
						_blend(img, px, py, shade.darkened(0.18), (1.0 - crease_d / 0.09) * 0.60)
					# Delicate outer lower lash accent
					var low_d := absf(ey - (0.78 - ex * ex * 0.22))
					if low_d < 0.13 and ex > -0.45 and ex < 0.85:
						_blend(img, px, py, lash_col.lerp(shade, 0.45), (1.0 - low_d / 0.13) * 0.65)
				# Confident sword eyebrow
				var bx := (dx - 0.168) / 0.102
				if bx > -1.0 and bx < 1.0:
					var brow_slope := 0.032 if driver == 2 else (0.015 if driver == 3 else 0.025)
					var brow_y := 0.348 - bx * brow_slope + bx * bx * 0.008
					var thick := 0.0135 * (1.0 - maxf(0.0, bx) * 0.58)
					var bd := absf(v - brow_y)
					if bd < thick:
						_blend(img, px, py, brow_col, clampf((1.0 - bd / thick) * 1.5, 0.0, 1.0))
			# Shuanghua luminous frost-cyan forehead crescent mark
			if driver == 3 and dx < 0.032 and v > 0.24 and v < 0.31:
				var c_d := Vector2(dx / 0.024, (v - 0.275) / 0.028).length()
				var inner := Vector2(dx / 0.018, (v - 0.264) / 0.022).length()
				if c_d < 1.0 and inner > 0.82:
					_blend(img, px, py, Color("86edff"), 0.94)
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
			var val := clampf(weave + (0.08 if brocade > 0.45 else -0.05), 0.74, 1.0)
			img.set_pixel(x, y, Color(val, val, val, 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func paint_hair_texture() -> ImageTexture:
	var s := 256
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		var v := float(y) / s
		var shine := exp(-pow((v - 0.34) / 0.12, 2.0)) * 0.35
		for x in s:
			var u := float(x) / s
			var strand := 0.78 + 0.14 * sin(u * TAU * 38.0 + sin(v * TAU * 2.0) * 1.5)
			var val := clampf(strand + shine, 0.62, 1.0)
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


func build_sculpted_head_surface(head_origin: Vector3, head_bone: int, neck_bone: int, mat: Material) -> Dictionary:
	var segs := 40
	var stacks := 28
	var st_base := SurfaceTool.new()
	var st_blink := SurfaceTool.new()
	st_base.begin(Mesh.PRIMITIVE_TRIANGLES)
	st_blink.begin(Mesh.PRIMITIVE_TRIANGLES)

	var head_center := head_origin + Vector3(0, 0.072, 0)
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
			# Sculpted anime Xianxia head proportions
			var rx := 0.140
			var ry := 0.168
			var rz := 0.152
			var chin_factor := clampf((phi - 1.56) / 1.12, 0.0, 1.0)
			rx *= 1.0 - 0.48 * pow(chin_factor, 1.15)
			rz *= 1.0 - 0.30 * chin_factor
			var front := maxf(0.0, -sz)
			# Subtle front cheek flattening for crisp anime 3/4 silhouette + gentle chin projection
			var flatten := exp(-pow((phi - 1.78) / 0.34, 2.0)) * front * 0.008
			var nose := exp(-pow(theta / 0.14, 2.0)) * exp(-pow((phi - 1.72) / 0.20, 2.0)) * 0.021
			var eye_socket := exp(-pow((absf(theta) - 0.35) / 0.22, 2.0)) * exp(-pow((phi - 1.49) / 0.15, 2.0)) * 0.006
			var p := head_center + Vector3(sx * rx, sy * ry, sz * rz + flatten - nose + eye_socket)
			var p_blink := p
			# Morph upper eyelid region along vertical eye strip matching planar UV (dx~0.046, dy~+0.014)
			var dy := p.y - head_center.y
			if sz < -0.04 and absf(p.x) > 0.018 and absf(p.x) < 0.080 and dy > -0.004 and dy < 0.042:
				p_blink.y -= 0.018 * (1.0 - clampf(absf(dy - 0.022) / 0.020, 0.0, 1.0))
			var uv := Vector2(0.03, 0.03)
			if sz < 0.05:
				uv.x = clampf(0.5 + p.x / 0.28, 0.07, 0.93)
				uv.y = clampf(0.5 - (p.y - head_center.y) / 0.32, 0.07, 0.93)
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
			_emit_outward_tri(
				st_base,
				grid_base[r][c], grid_base[r][c + 1], grid_base[r + 1][c + 1],
				uvs[r][c], uvs[r][c + 1], uvs[r + 1][c + 1],
				head_center, bones, weights
			)
			_emit_outward_tri(
				st_base,
				grid_base[r][c], grid_base[r + 1][c + 1], grid_base[r + 1][c],
				uvs[r][c], uvs[r + 1][c + 1], uvs[r + 1][c],
				head_center, bones, weights
			)
			_emit_outward_tri(
				st_blink,
				grid_blink[r][c], grid_blink[r][c + 1], grid_blink[r + 1][c + 1],
				uvs[r][c], uvs[r][c + 1], uvs[r + 1][c + 1],
				head_center, bones, weights
			)
			_emit_outward_tri(
				st_blink,
				grid_blink[r][c], grid_blink[r + 1][c + 1], grid_blink[r + 1][c],
				uvs[r][c], uvs[r + 1][c + 1], uvs[r + 1][c],
				head_center, bones, weights
			)

	# Low-profile tucked ears
	for side in [-1.0, 1.0]:
		var ear := head_origin + Vector3(side * 0.136, 0.056, 0.015)
		_limb_loft(st_base, ear + Vector3(0, -0.022, 0), ear + Vector3(side * 0.005, 0.028, 0.012), 0.017, 0.014, head_bone, head_bone, 8, 2, true)
		_limb_loft(st_blink, ear + Vector3(0, -0.022, 0), ear + Vector3(side * 0.005, 0.028, 0.012), 0.017, 0.014, head_bone, head_bone, 8, 2, true)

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


# Continuous hair dome wrapping the crown, temples, and nape so zero bald gap appears above the hairline.
func _add_hair_cap(st: SurfaceTool, head_origin: Vector3, head_bone: int):
	var head_center := head_origin + Vector3(0, 0.072, 0.0)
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
			var ry := 0.178
			var rz := 0.165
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


func _add_hair_lock(st: SurfaceTool, points: Array, widths: Array, bone_id: int, head_center: Vector3):
	var bones := PackedInt32Array([bone_id, 0, 0, 0])
	var weights := PackedFloat32Array([1.0, 0.0, 0.0, 0.0])
	var rings := []
	for i in points.size():
		var p: Vector3 = points[i]
		var w: float = widths[i]
		var tang: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var radial := Vector3(p.x - head_center.x, 0.15 * (p.y - head_center.y), p.z - head_center.z).normalized()
		var side := tang.cross(radial)
		if side.length_squared() < 0.001:
			side = Vector3.RIGHT
		else:
			side = side.normalized()
		var thick := w * 0.34
		rings.append([p - side * w, p + radial * thick, p + side * w, p - radial * thick * 0.45])
	_add_loft(st, rings, true, true, bones, weights, 1.0, 1.0)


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
	var mat_hair := make_mat("Mat_Hair", Color(HAIR_HEX[driver]), 0.36, 0.0, hair_tex)
	var mat_gold := make_mat("Mat_Metal_Gold", Color("d1a45c"), 0.24, 0.56, gold_tex)
	var mat_leather := make_mat("Mat_Leather", Color("3d271c"), 0.58, 0.0, null)

	var mesh := ArrayMesh.new()
	mesh.add_blend_shape("blink")

	# Surface 0: Sculpted Head + Neck (Mat_Skin) with blink BlendShape
	var head_data := build_sculpted_head_surface(origins[b.Head], b.Head, b.Neck, mat_skin)
	var st_skin_extra := SurfaceTool.new()
	st_skin_extra.begin(Mesh.PRIMITIVE_TRIANGLES)
	_limb_loft(st_skin_extra, origins[b.Neck] - Vector3(0, 0.04, 0), origins[b.Head] + Vector3(0, 0.04, 0), 0.064, 0.058, b.Neck, b.Head, 14, 3)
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
	var torso_bones := [
		[b.Hips, b.Spine, 0.8, 0.2],
		[b.Spine, b.Chest, 0.7, 0.3],
		[b.Chest, b.Spine, 0.85, 0.15],
		[b.Chest, b.Neck, 0.85, 0.15]
	]
	for r in torso_rings.size() - 1:
		var tb: Array = torso_bones[r]
		_add_loft(st_robe, [torso_rings[r], torso_rings[r + 1]], false, r == torso_rings.size() - 2, PackedInt32Array([tb[0], tb[1], 0, 0]), PackedFloat32Array([tb[2], tb[3], 0.0, 0.0]), 2.0, 1.0)
	for arm_pair in [["LeftUpperArm", "LeftLowerArm"], ["RightUpperArm", "RightLowerArm"]]:
		_limb_loft(st_robe, origins[b[arm_pair[0]]], origins[b[arm_pair[1]]], 0.084, 0.102, b[arm_pair[0]], b[arm_pair[1]], 12, 4, true)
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
	st_robe.generate_normals()
	var robe_arr := st_robe.commit_to_arrays()
	var robe_zero := PackedVector3Array()
	robe_zero.resize(robe_arr[Mesh.ARRAY_VERTEX].size())
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, robe_arr, [_blend_array(robe_arr, robe_zero)])
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat_robe)

	# Surface 2: Crisp Cross-Collar, Hakama Trousers & Silk Ribbons (Mat_Robe_Trim)
	var st_trim := SurfaceTool.new()
	st_trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var chest_center: Vector3 = origins[b.Chest]
	for side in [-1.0, 1.0]:
		var lapel := [
			origins[b.Neck] + Vector3(side * 0.088, 0.022, -0.022),
			chest_center + Vector3(side * 0.095, 0.245, -0.098),
			chest_center + Vector3(side * 0.062, 0.165, -0.162),
			chest_center + Vector3(side * 0.012, 0.075, -0.178),
			origins[b.Spine] + Vector3(-side * 0.042, 0.010, -0.158)
		]
		_add_hair_lock(st_trim, lapel, [0.026, 0.030, 0.032, 0.028, 0.022], b.Chest, chest_center + Vector3(0, 0.10, 0.02))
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
	var hc := ho + Vector3(0, 0.072, 0)
	_add_hair_cap(st_hair, ho, b.Head)

	# Sleek parted bangs & temple/cheek locks cleanly framing outside eyes (|x| > 0.095 at eye level)
	for side in [-1.0, 1.0]:
		var sweep_w := 0.028 if driver != 1 else 0.033
		_add_hair_lock(
			st_hair,
			[
				ho + Vector3(side * 0.015, 0.225, -0.065),
				ho + Vector3(side * 0.072, 0.175, -0.145),
				ho + Vector3(side * 0.118, 0.098, -0.128),
				ho + Vector3(side * 0.140, 0.015, -0.092),
				ho + Vector3(side * 0.132, -0.065, -0.055)
			],
			[sweep_w, sweep_w, 0.026, 0.018, 0.006],
			b.Head,
			hc
		)
		_add_hair_lock(
			st_hair,
			[
				ho + Vector3(side * 0.092, 0.178, -0.050),
				ho + Vector3(side * 0.144, 0.078, -0.068),
				ho + Vector3(side * 0.152, -0.045, -0.036),
				ho + Vector3(side * 0.134, -0.155, -0.005)
			],
			[0.030, 0.028, 0.020, 0.005],
			b.Head,
			hc
		)
	# Soft off-center wisp lock on Lingyun & Chiyu forehead peak (above brow height)
	if driver == 0 or driver == 2:
		_add_hair_lock(
			st_hair,
			[
				ho + Vector3(0.014, 0.222, -0.075),
				ho + Vector3(-0.012, 0.180, -0.146),
				ho + Vector3(-0.024, 0.145, -0.150)
			],
			[0.015, 0.011, 0.003],
			b.Head,
			hc
		)
	# Capped high topknot bun
	var bun := [
		_ellipse_ring(ho + Vector3(0, 0.215, 0.06), 0.060, 0.060, 14),
		_ellipse_ring(ho + Vector3(0, 0.268, 0.06), 0.070, 0.070, 14),
		_ellipse_ring(ho + Vector3(0, 0.312, 0.06), 0.032, 0.032, 14)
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
		_limb_loft(st_gold, origins[b[u_key]] + Vector3(-side * 0.035, 0.045, 0), origins[b[u_key]] + Vector3(side * 0.088, -0.015, 0), 0.092, 0.072, b[sh_key], b[u_key], 10, 2, true)
		_limb_loft(st_gold, origins[b[l_key]], origins[b[h_key]] + Vector3(0, 0, 0.055), 0.072, 0.055, b[l_key], b[l_key], 12, 3, true)
		_limb_loft(st_gold, origins[b[ll_key]], origins[b[f_key]], 0.076, 0.060, b[ll_key], b[f_key], 10, 3, true)
	st_gold.generate_normals()
	var gold_arr := st_gold.commit_to_arrays()
	var gold_zero := PackedVector3Array()
	gold_zero.resize(gold_arr[Mesh.ARRAY_VERTEX].size())
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, gold_arr, [_blend_array(gold_arr, gold_zero)])
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat_gold)

	# Surface 5: Warm Leather Driving Gloves & Boot Tips (Mat_Leather) - snugly grips wheel without skin clipping
	var st_leather := SurfaceTool.new()
	st_leather.begin(Mesh.PRIMITIVE_TRIANGLES)
	for h_key in ["LeftHand", "RightHand"]:
		var ph: Vector3 = origins[b[h_key]]
		_limb_loft(st_leather, ph + Vector3(0, 0.005, 0.035), ph + Vector3(0, -0.005, -0.025), 0.052, 0.044, b[h_key], b[h_key], 10, 2, true)
	st_leather.generate_normals()
	var leather_arr := st_leather.commit_to_arrays()
	var leather_zero := PackedVector3Array()
	leather_zero.resize(leather_arr[Mesh.ARRAY_VERTEX].size())
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, leather_arr, [_blend_array(leather_arr, leather_zero)])
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat_leather)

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
