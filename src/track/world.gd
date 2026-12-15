extends "res://src/visual/geometry.gd"

const KartView = preload("res://src/kart/kart_view.gd")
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
	env.ambient_light_energy = 0.46
	env.fog_enabled = true
	env.fog_density = 0.00095
	env.fog_light_color = Color("a5deff")
	world.environment = env
	add_child(world)
	sun.rotation_degrees = Vector3(-48, -38, 0)
	sun.light_energy = 0.66
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 85
	add_child(sun)
	part(Vector3(145, -0.64, 35), Vector3(1450, 1, 1450), ["79ce68", "ffbf79", "c3ecff"][track.index])
	build_road()
	landscape()
	for key in batches:
		var obj := MultiMeshInstance3D.new()
		var data := MultiMesh.new()
		data.transform_format = MultiMesh.TRANSFORM_3D
		data.mesh = mesh_for(key.get_slice(":", 0))
		data.instance_count = batches[key].size()
		for i in data.instance_count:
			data.set_instance_transform(i, batches[key][i])
		obj.multimesh = data
		obj.material_override = material(key.get_slice(":", 1))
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
		var rot := Vector3(0, -Vector2.UP.angle_to(track.tangent(mid)), 0)
		var a: Vector2 = track.points[i]
		var j: int = (i + 1) % track.points.size()
		var b: Vector2 = track.points[j]
		var edges := [-9.3, -8.15, -7.95, 7.95, 8.15, 9.3]
		var curb := RED if i % 4 < 2 else WHITE
		var colors := [curb, WHITE, ["535f74", "615765", "3a4366"][track.index], WHITE, curb]
		for k in 5:
			st.set_color(Color(colors[k]))
			var p := v3(a + track.sides[i] * edges[k], 0)
			var q := v3(b + track.sides[j] * edges[k], 0)
			var r := v3(b + track.sides[j] * edges[k + 1], 0)
			var t := v3(a + track.sides[i] * edges[k + 1], 0)
			for vertex in [p, q, r, p, r, t]:
				st.add_vertex(vertex)
		if i % 6 == 2:
			part(v3(track.sample_at(mid), 0.009), Vector3(0.17, 0.015, 3.1), "becad2", "box", rot)
		for side in [-1, 1]:
			var pt: Vector2 = track.sample_at(mid, 9.48 * side)
			var length: float = track.sample_at(s, side * 9.48).distance_to(
				track.sample_at(s + track.step, side * 9.48)
			)
			part(
				v3(pt, 0.39),
				Vector3(0.76, 0.92, length + 0.08),
				["1689be", "ea6142", "7154d2"][track.index] if i % 8 < 4 else WHITE,
				"box",
				rot
			)
			if i % 5 != 0:
				continue
			var angle: float = track.tangent(s - 10).angle_to(track.tangent(s + 10))
			if angle * side < -0.29:
				part(v3(pt, 1.75), Vector3(0.2, 1.95, 3.2), DARK, "box", rot)
				for z in [-0.8, 0.45]:
					for h in [-1, 1]:
						var loc := (
							v3(pt, 1.75 + h * 0.35) + Basis.from_euler(rot) * Vector3(-side * 0.15, 0, z)
						)
						part(loc, Vector3(0.09, 1, 0.32), GOLD, "box", rot + Vector3(-0.68 * h, 0, 0))
	var road := MeshInstance3D.new()
	road.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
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
	var title := Label3D.new()
	title.text = "S O L O   /   K A R T"
	title.pixel_size = 0.016
	title.font_size = 86
	title.position = Vector3(0, 7, 0.55)
	add_child(title)


func landscape():
	for i in 55:
		var a := TAU * i / 55
		var p := Vector3(155, 0, 35) + Vector3(cos(a), 0, sin(a)) * rng.randf_range(340, 460)
		var height := rng.randf_range(70, 210)
		part(p, Vector3(200, height, 195), "4888ac" if i % 2 else "60b7b5", "cone")
		if i % 3 == 0:
			for k in 5:
				part(p + Vector3(k * 21, 105 + rng.randf_range(-7, 7), 0), Vector3(68, 34, 44), WHITE, "ball")
	for i in 1100:
		var p := Vector2(rng.randf_range(-115, 440), rng.randf_range(-280, 355))
		var closest := 10000.0
		for k in range(0, track.points.size(), 4):
			closest = minf(closest, p.distance_squared_to(track.points[k]))
		if closest < 255:
			continue
		var h := rng.randf_range(4, 12)
		part(v3(p, 1.4), Vector3(0.85, 3, 0.85), "92543b", "cone")
		var tint: String = ["128669", "16a977", "50b752", "ff9275"][i % 4]
		if track.index == 1:
			tint = ["f47645", "dc434c", "ffa02e"][i % 3]
		if track.index == 2:
			tint = ["0b627b", "195180", "287885"][i % 3]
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
			part(v3(p, 2.5), Vector3(0.12, 5, 0.12), WHITE)
			part(v3(p, 3.55), Vector3(0.92, 3, 0.11), GOLD if i % 2 else RED, "box", rot)
			part(v3(p, 3.6), Vector3(0.95, 0.42, 0.13), WHITE, "box", rot + Vector3(0, 0, 0.35))


func build_car(paint: String, model: int, helmet: int, label: String, ghost := false):
	var kart := KartView.new(paint, model, helmet, label, ghost)
	add_child(kart)
	karts.append(kart)


func clear_grid():
	for kart in karts:
		kart.free()
	for crate in crates:
		crate.free()
	for spill in spills.values():
		spill.free()
	karts.clear()
	crates.clear()
	spills.clear()


func prepare_grid(race, paint, helmet, ghost):
	clear_grid()
	for d in race.drivers:
		var name_tag: String = race.NAMES[d.id] if d.id else ""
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
		node.position = v3(box.pos, 1.14)
		part(Vector3.ZERO, Vector3.ONE * 1.45, GOLD, "box", Vector3.ZERO, node)
		part(Vector3.ZERO, Vector3(1.47, 0.25, 1.47), WHITE, "box", Vector3.ZERO, node)
		part(Vector3.ZERO, Vector3(0.25, 1.48, 1.48), RED, "box", Vector3.ZERO, node)
		crates.append(node)


func sync(race, active: bool, ghost: PackedVector3Array, dt: float):
	for d in race.drivers:
		var k = karts[d.id]
		var m = d.car
		k.visible = not d.finish or race.mode == race.TRIAL
		k.position = v3(m.pos, 0)
		k.rotation = Vector3(0, -m.travel - m.slip, m.steer * 0.04 * m.speed / 45)
		k.fire.visible = (m.nitro > 0 or m.mini > 0) and active
		k.shield.visible = d.shield > 0 or d.safe > 0
		for puff in k.smoke:
			puff.emitting = active and m.drift != 0
	if ghost.size():
		var frame: float = race.elapsed * 20
		var i := floori(frame)
		var body = karts.back()
		body.visible = i + 1 < ghost.size() and frame > 10
		if body.visible:
			var p := ghost[i].lerp(ghost[i + 1], frame - i)
			body.position = Vector3(p.x, 0, p.z)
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
		node.position = v3(race.traps[id].pos, 0.06)
		part(Vector3.ZERO, Vector3(4.8, 0.08, 4.8), "dc1bd3", "wheel", Vector3.ZERO, node)
	for rotor in rotors:
		rotor.rotation.z += dt * 0.64
