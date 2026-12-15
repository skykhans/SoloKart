extends "res://src/visual/geometry.gd"

const KartView = preload("res://src/kart/kart_view.gd")
static var aggregate: ImageTexture
var marks := MultiMesh.new()
var mark_cursor := 0
var contacts := {}
var track
var karts := []
var crates := []
var spills := {}
var sun := DirectionalLight3D.new()
var rotors := []
var rng := RandomNumberGenerator.new()


func build(course):
	track = course
	rng.seed = 9981 + course.index
	var world := WorldEnvironment.new()
	var env := Environment.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("1678ee")
	sky.sky_horizon_color = Color("b6f4ff")
	sky.sky_curve = 0.21
	if course.index == 1:
		sky.sky_top_color = Color("7950b1")
		sky.sky_horizon_color = Color("ffe297")
		sun.light_color = Color("ffdbb3")
	elif course.index == 2:
		sky.sky_top_color = Color("121144")
		sky.sky_horizon_color = Color("66cddd")
		sun.light_color = Color("aecaff")
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cadfff")
	env.ambient_light_energy = [0.49, 0.46, 0.43][track.index]
	env.fog_enabled = true
	env.fog_density = 0.0032
	env.fog_light_color = sky.sky_horizon_color
	world.environment = env
	add_child(world)
	sun.rotation_degrees = Vector3(-48, -38, 0)
	sun.light_energy = [0.39, 0.37, 0.24][track.index]
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 56
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)
	part(Vector3(145, -0.64, 35), Vector3(1450, 1, 1450), ["68ac55", "ce925f", "92bcdc"][track.index])
	build_road()
	landscape()
	build_landmarks()
	grandstands()
	var trails := MultiMeshInstance3D.new()
	marks.transform_format = MultiMesh.TRANSFORM_3D
	marks.mesh = BoxMesh.new()
	marks.instance_count = 1024
	marks.visible_instance_count = 0
	trails.multimesh = marks
	trails.material_override = material("303346")
	trails.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trails)
	var scenery := StandardMaterial3D.new()
	scenery.vertex_color_use_as_albedo = true
	scenery.vertex_color_is_srgb = true
	scenery.roughness = 0.78
	scenery.metallic_specular = 0.08
	for key in batches:
		var obj := MultiMeshInstance3D.new()
		var data := MultiMesh.new()
		data.transform_format = MultiMesh.TRANSFORM_3D
		data.use_colors = true
		data.mesh = mesh_for(key[0])
		data.instance_count = batches[key].size()
		for i in data.instance_count:
			data.set_instance_transform(i, batches[key][i][0])
			data.set_instance_color(i, batches[key][i][1])
		obj.multimesh = data
		if key[0] in ["ball", "cone", "crown", "hill"]:
			obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		obj.material_override = scenery
		add_child(obj)
	batches.clear()


func v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


func build_road():
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in track.points.size():
		var s: float = i * track.step
		var mid: float = s + track.step / 2
		var y: float = track.height(mid)
		var rot := Vector3(atan(track.grade(mid)), -Vector2.UP.angle_to(track.tangent(mid)), 0)
		st.set_normal(Basis.from_euler(rot) * Vector3.UP)
		if y > 0.5 and i % 6 == 0:
			part(
				v3(track.sample_at(mid), y * 0.5 - 0.35),
				Vector3(5, y, 3),
				"495572",
				"box",
				Vector3(0, rot.y, 0)
			)
		var a: Vector2 = track.points[i]
		var j: int = (i + 1) % track.points.size()
		var b: Vector2 = track.points[j]
		var edges := [-9.3, -8.15, -7.95, 7.95, 8.15, 9.3]
		var curb := RED if i % 4 < 2 else WHITE
		var colors := [curb, WHITE, ["495367", "544f5a", "364262"][track.index], WHITE, curb]
		for k in 5:
			st.set_color(Color(colors[k]))
			var p := v3(a + track.sides[i] * edges[k], track.heights[i])
			var q := v3(b + track.sides[j] * edges[k], track.heights[j])
			var r := v3(b + track.sides[j] * edges[k + 1], track.heights[j])
			var t := v3(a + track.sides[i] * edges[k + 1], track.heights[i])
			var corners := [p, q, r, t]
			for corner in [0, 1, 2, 0, 2, 3]:
				st.set_uv(Vector2(edges[k + int(corner >= 2)], s + track.step if corner in [1, 2] else s))
				st.add_vertex(corners[corner])
		for marker in track.terrain.pads:
			if absf(marker - mid) < 4:
				part(
					v3(track.sample_at(mid), y + 0.025),
					Vector3(15, 0.035, track.step * 0.8),
					"04f9eb",
					"box",
					rot
				)
		if track.lip > 0 and mid < track.lip and mid > track.lip - 18:
			part(v3(track.sample_at(mid), y + 0.035), Vector3(15, 0.04, 0.62), GOLD, "box", rot)
		elif i % 6 == 2:
			part(v3(track.sample_at(mid), y + 0.022), Vector3(0.17, 0.015, 3.1), "becad2", "box", rot)
		for side in [-1, 1]:
			var pt: Vector2 = track.sample_at(mid, 9.48 * side)
			var length: float = track.sample_at(s, side * 9.48).distance_to(
				track.sample_at(s + track.step, side * 9.48)
			)
			part(
				v3(pt, y + 0.39),
				Vector3(0.76, 0.92, length + 0.08),
				["1689be", "ea6142", "7154d2"][track.index] if i % 8 < 4 else WHITE,
				"box",
				rot
			)
			var right: Vector3 = Basis.from_euler(rot).x * side
			part(v3(pt, y + 0.15) - right * 0.052, Vector3(0.81, 0.28, length + 0.09), DARK, "box", rot)
			if i % 2 == 0:
				part(v3(pt, y + 0.78) - right * 0.41, Vector3(0.09, 0.1, 0.48), GOLD, "box", rot)
			if i % 5 != 0:
				continue
			var angle: float = track.tangent(s - 10).angle_to(track.tangent(s + 10))
			if angle * side < -0.29:
				part(v3(pt, y + 1.75), Vector3(0.2, 1.95, 3.2), DARK, "box", rot)
				for z in [-0.8, 0.45]:
					for h in [-1, 1]:
						var loc := (
							v3(pt, y + 1.75 + h * 0.35) + Basis.from_euler(rot) * Vector3(-side * 0.15, 0, z)
						)
						part(loc, Vector3(0.09, 1, 0.32), GOLD, "box", rot + Vector3(-0.68 * h, 0, 0))
	var road := MeshInstance3D.new()
	road.mesh = st.commit()
	if not aggregate:
		var noise := RandomNumberGenerator.new()
		noise.seed = 8873
		var pixels := PackedByteArray()
		pixels.resize(256 * 256)
		for i in pixels.size():
			pixels[i] = noise.randi() & 255
		var grain := Image.create_from_data(256, 256, false, Image.FORMAT_L8, pixels)
		grain.generate_mipmaps()
		aggregate = ImageTexture.create_from_image(grain)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/visual/asphalt.gdshader")
	mat.set_shader_parameter("aggregate", aggregate)
	road.material_override = mat
	add_child(road)
	for x in 24:
		for z in 3:
			part(
				Vector3((x - 11.5) * 0.75, 0.018, (z - 1) * 0.75),
				Vector3(0.75, 0.025, 0.75),
				DARK if (x + z) % 2 else WHITE
			)
	for side in [-1, 1]:
		part(Vector3(side * 9.7, 3.6, 0), Vector3(1.2, 7.4, 1.2), DARK)
		part(Vector3(side * 9.7, 3.6, 0), Vector3(1.3, 4, 1.3), GOLD)
	part(Vector3(0, 7, 0), Vector3(21, 2.6, 1), DARK)
	part(Vector3(0, 5.68, 0), Vector3(21, 0.15, 1), GOLD)
	var title := Sprite3D.new()
	title.texture = preload("res://assets/branding/logo.svg")
	title.pixel_size = 0.0086
	title.position = Vector3(0, 7, 0.55)
	add_child(title)
	for side in [-1, 1]:
		for i in 3:
			part(
				Vector3(side * (6.6 + i * 1.1), 7, 0.52),
				Vector3(0.68, 1.74, 0.12),
				GOLD if i == 0 else "32caff",
				"box",
				Vector3(0, 0, -0.37)
			)


func landscape():
	for i in 55:
		var a := TAU * i / 55
		var p := Vector3(155, 0, 35) + Vector3(cos(a), 0, sin(a)) * rng.randf_range(340, 460)
		var height := rng.randf_range(29, 98)
		part(p, Vector3(200, height, 195), "497697" if i % 2 else "579092", "hill")
		if i % 3 == 0:
			for k in 5:
				part(p + Vector3(k * 21, 48 + rng.randf_range(-7, 7), 0), Vector3(64, 21, 38), WHITE, "ball")
	for i in 1100:
		var p := Vector2(rng.randf_range(-115, 440), rng.randf_range(-280, 355))
		var closest := 10000.0
		for k in range(0, track.points.size(), 4):
			closest = minf(closest, p.distance_squared_to(track.points[k]))
		if closest < 255 or (absf(p.x) < 28 and absf(p.y) < 57):
			continue
		var h := rng.randf_range(4, 11)
		part(
			v3(p, -0.16),
			Vector3(h * 0.91, 0.12, h * 0.76),
			["528948", "ae7148", "709ecc"][track.index],
			"hill"
		)
		part(v3(p, 1.4), Vector3(0.85, 3, 0.85), "92543b", "cone")
		var tint: String = ["128669", "16a977", "50b752", "ff9275"][i % 4]
		if track.index == 1:
			tint = ["f47645", "dc434c", "ffa02e"][i % 3]
		if track.index == 2:
			tint = ["0b627b", "195180", "287885"][i % 3]
		if i % 3 != 0 and track.index != 2:
			part(v3(p, h * 0.54), Vector3(h * 0.72, h * 0.83, h * 0.68), tint, "crown")
			part(v3(p + Vector2(h * 0.23, 0), h * 0.46), Vector3.ONE * h * 0.54, tint, "crown")
			continue
		part(v3(p, h * 0.59), Vector3(h * 0.62, h * 0.95, h * 0.62), tint, "cone")
		part(
			v3(p, h * 0.86),
			Vector3(h * 0.48, h * 0.78, h * 0.48),
			WHITE if track.index == 2 else tint,
			"cone"
		)
	for p in [
		Vector2(-32, -119),
		Vector2(138, -83),
		Vector2(390, -16),
		Vector2(127, 171),
		Vector2(2, 225),
		Vector2(55, 35)
	]:
		if track.index != 0:
			continue
		part(v3(p, 11), Vector3(4, 23, 4), WHITE, "cone")
		var rotor := Node3D.new()
		add_child(rotor)
		rotor.position = v3(p, 22)
		rotors.append(rotor)
		part(Vector3.ZERO, Vector3(2, 2, 2), RED, "ball", Vector3.ZERO, rotor)
		for i in 3:
			var angle := i * TAU / 3
			part(
				Vector3.UP.rotated(Vector3.BACK, angle) * 5.8,
				Vector3(1.05, 11, 0.3),
				WHITE,
				"box",
				Vector3(0, 0, angle),
				rotor
			)
	if track.index == 1:
		for i in 13:
			var p := Vector3(i * 39 - 60, 45 + i % 4 * 13, -205 + i % 3 * 16)
			part(p, Vector3(17, 16, 17), RED if i % 2 else GOLD, "ball")
			part(p - Vector3.UP * 7, Vector3(14, 14, 14), WHITE, "cone", Vector3(PI, 0, 0))
			part(p - Vector3.UP * 16, Vector3(4, 4, 4), DARK)
	if track.index == 2:
		for i in 36:
			var a := TAU * i / 36
			var p := Vector3(150, 0, 20) + Vector3(cos(a), 0, sin(a)) * 315
			part(p, Vector3(49, 135 + i % 6 * 17, 40), "8794e2", "cone", Vector3(0, a, 0.3))
	for i in 24:
		var s := 13.0 + i * 7.5
		for side in [-1, 1]:
			var p: Vector2 = track.sample_at(s, 11.7 * side)
			var rot := Vector3(0, -Vector2.UP.angle_to(track.tangent(s)), 0)
			part(v3(p, track.height(s) + 2.5), Vector3(0.12, 5, 0.12), WHITE)
			part(v3(p, track.height(s) + 3.55), Vector3(0.92, 3, 0.11), GOLD if i % 2 else RED, "box", rot)
			part(
				v3(p, track.height(s) + 3.6),
				Vector3(0.95, 0.42, 0.13),
				WHITE,
				"box",
				rot + Vector3(0, 0, 0.35)
			)


func grandstands():
	var accent: String = ["1689be", "ea6142", "7154d2"][track.index]
	for side in [-1, 1]:
		for bay in range(-2, 2):
			var z := bay * 23.0 + 11.5
			for row in 4:
				var x: float = (14 + row * 1.5) * side
				var height := 1.3 + row * 0.92
				part(Vector3(x, height * 0.5, z), Vector3(1.54, height, 22.7), "526887")
				part(Vector3(x, height, z), Vector3(1.59, 0.14, 22.7), WHITE)
				for seat in 18:
					if rng.randf() < 0.14:
						continue
					var pos := Vector3(x, height + 0.45, z + seat * 1.19 - 10.1)
					var tint: String = [accent, RED, WHITE, GOLD, DARK][rng.randi_range(0, 4)]
					part(pos, Vector3(0.72, 0.86, 0.79), tint, "crown")
					part(pos + Vector3.UP * 0.54, Vector3.ONE * 0.59, "ffca97", "crown")
					part(pos + Vector3.UP * 0.75, Vector3(0.67, 0.27, 0.65), tint, "crown")
			for end in [-1, 1]:
				part(Vector3(side * 20, 4.1, z + end * 10.6), Vector3(0.43, 8.2, 0.43), DARK)
				part(
					Vector3(side * 17.4, 7.14, z + end * 10.6),
					Vector3(0.22, 6.7, 0.22),
					WHITE,
					"box",
					Vector3(0, 0, side * 1.04)
				)
			part(
				Vector3(side * 16.5, 8.42, z),
				Vector3(9.4, 0.28, 22.94),
				accent,
				"box",
				Vector3(0, 0, -side * 0.09)
			)
			part(Vector3(side * 11.84, 8.64, z), Vector3(0.22, 0.59, 22.94), WHITE)
			part(Vector3(side * 11.66, 8.5, z), Vector3(0.18, 0.15, 22.94), GOLD)
			part(Vector3(side * 12.6, 0.81, z), Vector3(0.5, 1.6, 22.94), DARK)
			for panel in 4:
				part(
					Vector3(side * 12.31, 0.96, z + panel * 5.7 - 8.55),
					Vector3(0.12, 1.19, 5.54),
					accent if panel % 2 else GOLD
				)


func build_car(paint: String, model: int, helmet: int, label: String, ghost := false):
	var kart := KartView.new(paint, model, helmet, label, ghost)
	add_child(kart)
	karts.append(kart)


func clear_grid():
	contacts.clear()
	mark_cursor = 0
	marks.visible_instance_count = 0
	for kart in karts:
		kart.free()
	for crate in crates:
		crate.free()
	for spill in spills.values():
		spill.free()
	karts.clear()
	crates.clear()
	spills.clear()


func prepare_grid(race, paint, helmet, ghost, users := [], slot := 0):
	clear_grid()
	for d in race.drivers:
		var name_tag: String = race.NAMES[d.id] if d.id else ""
		if users:
			name_tag = users[d.id] if d.id != slot else ""
		if name_tag and race.teams:
			name_tag = ("◆ " if d.id % 2 == 0 else "● ") + name_tag
		var color: String = race.COLORS[d.id if d.id else paint]
		if race.teams:
			color = race.COLORS[d.id % 2]
		build_car(color, d.car.model, d.id % 2 if d.id else helmet, name_tag)
	if ghost:
		build_car("00ddff", race.drivers[0].car.model, 0, "最佳", true)
	for box in race.boxes:
		var node := Node3D.new()
		add_child(node)
		node.position = v3(box.pos, box.height + 1.14)
		part(Vector3.ZERO, Vector3.ONE * 1.45, GOLD, "box", Vector3.ZERO, node)
		part(Vector3.ZERO, Vector3(1.47, 0.25, 1.47), WHITE, "box", Vector3.ZERO, node)
		part(Vector3.ZERO, Vector3(0.25, 1.48, 1.48), RED, "box", Vector3.ZERO, node)
		combine(node, "crate")
		crates.append(node)


func sync(race, active: bool, ghost: PackedVector4Array, dt: float):
	for d in race.drivers:
		var k = karts[d.id]
		var m = d.car
		k.visible = not d.finish or race.mode == race.TRIAL
		k.position = v3(m.pos, m.altitude)
		k.rotation = Vector3(m.pitch, -m.travel - m.slip, 0)
		var side := 0.0
		if m.wall > 0:
			side = (m.pos - track.sample_at(m.distance)).dot(track.tangent(m.distance).rotated(PI / 2))
		k.drive(m, dt, active and k.visible, side)
		k.shield.visible = d.shield > 0 or d.safe > 0
		if active:
			if k.visible and m.drift and not m.airborne:
				trace_wheels(d.id, k, m.distance)
			else:
				contacts.erase(d.id)
	if ghost.size():
		var frame: float = race.elapsed * 20
		var i := floori(frame)
		var body = karts.back()
		body.visible = i + 1 < ghost.size() and frame > 10
		if body.visible:
			var p := ghost[i].lerp(ghost[i + 1], frame - i)
			body.position = Vector3(p.x, p.w, p.z)
			body.rotation.y = -lerp_angle(ghost[i].y, ghost[i + 1].y, frame - i)
	for i in crates.size():
		crates[i].visible = race.boxes[i].timer <= 0
		crates[i].rotation.y = race.elapsed * 1.8
	for id in spills.keys():
		if not race.traps.has(id):
			spills[id].free()
			spills.erase(id)
	for id in race.traps:
		if spills.has(id):
			continue
		var node := Node3D.new()
		add_child(node)
		spills[id] = node
		node.position = v3(race.traps[id].pos, race.traps[id].height + 0.06)
		part(Vector3.ZERO, Vector3(4.8, 0.08, 4.8), "dc1bd3", "wheel", Vector3.ZERO, node)
	for rotor in rotors:
		rotor.rotation.z += dt * 0.64


func trace_wheels(id: int, kart: Node3D, distance: float):
	var rear := kart.transform * Vector3(0, 0, 0.94)
	if contacts.has(id) and rear.distance_squared_to(contacts[id][0]) < 0.36:
		return
	var points := PackedVector3Array([rear])
	for side in [-1, 1]:
		var point: Vector3 = rear + kart.basis.x * (side * 0.92)
		point.y = track.height(track.project(Vector2(point.x, point.z), distance)) + 0.035
		points.append(point)
	if contacts.has(id) and rear.distance_squared_to(contacts[id][0]) < 16:
		for i in [1, 2]:
			var start: Vector3 = contacts[id][i]
			var delta := points[i] - start
			var axes := Basis.looking_at(delta).scaled_local(Vector3(0.28, 0.014, delta.length() + 0.04))
			marks.set_instance_transform(mark_cursor, Transform3D(axes, start + delta * 0.5))
			mark_cursor = (mark_cursor + 1) % marks.instance_count
		marks.visible_instance_count = mini(marks.instance_count, marks.visible_instance_count + 2)
	contacts[id] = points


func build_landmarks():
	for sector in range(1, 4):
		var s: float = track.length_m * sector / 4
		var rot := Vector3(0, -Vector2.UP.angle_to(track.tangent(s)), 0)
		var center := v3(track.sample_at(s), track.height(s))
		var accent: String = ["1689be", "ea6142", "7154d2"][track.index]
		part(center + Vector3.UP * 7, Vector3(22, 0.82, 0.72), accent, "box", rot)
		for i in sector:
			part(
				center + Basis.from_euler(rot) * Vector3((i - (sector - 1) * 0.5) * 1.1, 7, 0),
				Vector3(0.64, 0.88, 0.81),
				WHITE,
				"box",
				rot
			)
		for side in [-1, 1]:
			var p := v3(track.sample_at(s, side * 10.5), track.height(s))
			part(p + Vector3.UP * 3.5, Vector3(1, 7, 1), DARK, "box", rot)
			match track.index:
				0:
					part(p + Vector3.UP * 7, Vector3(2.6, 3, 2.6), RED, "cone")
					part(p + Vector3.UP * 5.5, Vector3(2, 2, 2), WHITE, "wheel")
				1:
					for j in 6:
						part(p + Vector3.UP * (j + 1), Vector3(1.6, 1, 1.6), WHITE if j % 2 else RED, "wheel")
					part(p + Vector3.UP * 7.6, Vector3(2.1, 1.6, 2.1), GOLD, "ball")
				2:
					for j in 3:
						part(
							p + Vector3.UP * (4 - j * 0.6),
							Vector3(1.6, 11 - j * 2, 1.6),
							["82faff", "8794e2", WHITE][j],
							"cone",
							rot + Vector3(0, 0, -side * j * 0.29)
						)
