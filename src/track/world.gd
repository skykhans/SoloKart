extends "res://src/visual/geometry.gd"

const KartView = preload("res://src/kart/kart_view.gd")
static var aggregate: ImageTexture
var road_mat := ShaderMaterial.new()
var snowy := false
var daylight := 0.0
var pavilions := preload("res://src/track/pavilions.gd").new()
var marks := MultiMesh.new()
var mark_cursor := 0
var contacts := {}
var track
var karts := []
var crates := []
var spills := {}
var sun := DirectionalLight3D.new()
var env := Environment.new()
var tone: Color
var weather_step := -1
var precipitation: MultiMeshInstance3D
var low_quality := false
var shadow_quality := -1
var scenery := StandardMaterial3D.new()
const RAILS := ["486f60", "8d4132", "5779a1", "854358", "937045", "293e71"]
const CAPS := ["adc4a0", "e7a364", "cfe7fc", "efbaba", "f5df99", "8fe3ec"]


func set_shadows(quality: int):
	if quality == shadow_quality:
		return
	shadow_quality = quality
	sun.shadow_enabled = quality > 0
	if sun.shadow_enabled:
		sun.directional_shadow_max_distance = 56 if quality == 2 else 36
		RenderingServer.directional_shadow_atlas_set_size(4096 if quality == 2 else 2048, true)
	for kart in karts:
		kart.set_shadows(quality)


func build(course):
	track = course
	snowy = track.index in [2, 5]
	var world := WorldEnvironment.new()
	var sky := ShaderMaterial.new()
	sky.shader = preload("res://src/visual/peaks.gdshader")
	sky.set_shader_parameter("mountains", preload("res://assets/world/clouds.png"))
	tone = Color(["fffaf3", "ffc1a2", "97b8eb", "ffdfdf", "ffefbe", "86a5da"][track.index])
	sky.set_shader_parameter("tint", tone)
	sky.set_shader_parameter("route", track.index)
	sun.light_color = tone
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cadfff")
	env.ambient_light_energy = [0.49, 0.46, 0.43, 0.48, 0.46, 0.39][track.index]
	env.fog_enabled = true
	env.fog_density = 0.0022
	env.fog_light_color = tone
	env.fog_sky_affect = 0.0
	world.environment = env
	add_child(world)
	sun.rotation_degrees = Vector3(-48, [-38, 63, -65, 36, -25, 72][track.index], 0)
	daylight = [0.39, 0.37, 0.24, 0.35, 0.43, 0.28][track.index]
	sun.light_energy = daylight
	sun.shadow_blur = 1.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)
	scenery.vertex_color_use_as_albedo = true
	scenery.vertex_color_is_srgb = true
	scenery.roughness = 0.78
	scenery.metallic_specular = 0.08
	build_road()
	build_landmarks()
	var trails := MultiMeshInstance3D.new()
	marks.transform_format = MultiMesh.TRANSFORM_3D
	marks.mesh = BoxMesh.new()
	marks.instance_count = 512
	marks.visible_instance_count = 0
	trails.multimesh = marks
	var rubber := StandardMaterial3D.new()
	rubber.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rubber.albedo_color = Color("282a37a8")
	trails.material_override = rubber
	trails.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trails)


func build_precipitation():
	var flakes := MultiMesh.new()
	flakes.transform_format = MultiMesh.TRANSFORM_3D
	flakes.mesh = QuadMesh.new()
	flakes.instance_count = 1500
	var rng := RandomNumberGenerator.new()
	rng.seed = track.index + 1
	for i in flakes.instance_count:
		var offset := Vector3(rng.randf() * 32, rng.randf() * 18, rng.randf() * 32)
		flakes.set_instance_transform(i, Transform3D(Basis.IDENTITY, offset))
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://src/visual/precipitation.gdshader")
	shader.set_shader_parameter("snow", snowy)
	precipitation = MultiMeshInstance3D.new()
	precipitation.multimesh = flakes
	precipitation.material_override = shader
	precipitation.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	precipitation.custom_aabb = AABB(Vector3(-16, -9, -16), Vector3(32, 18, 32))
	add_child(precipitation)


func weather(seconds: float, quality: int, eye := Vector3.ZERO):
	var intensity := smoothstep(0.3, 1.0, sin(seconds * TAU / 72 + track.index)) * smoothstep(0, 5, seconds)
	var count := int(intensity * [0, 800, 1500][quality])
	if count and not precipitation:
		build_precipitation()
	if precipitation:
		precipitation.visible = count > 0
		if count:
			precipitation.position = eye
			precipitation.multimesh.visible_instance_count = count
			precipitation.material_override.set_shader_parameter("seconds", seconds)
	var step := int(seconds * 8)
	if weather_step == step and low_quality == (quality == 0):
		return
	weather_step = step
	low_quality = quality == 0
	var night := 0.5 - 0.5 * cos(seconds * TAU / 150)
	if track.index == 5:
		night = 0.72 + night * 0.28
	var sunset := sin(night * PI)
	var light := tone.lerp(Color("ffb480"), sunset * 0.48).lerp(Color("607bcc"), night * 0.84)
	var flash := 0.0
	if not snowy and not low_quality:
		var storm_time := fposmod(seconds + track.index * 72 / TAU, 72.0)
		flash = 1.0 - smoothstep(0.0, 0.45, absf(storm_time - 18.0))
	var coverage := 0.0 if low_quality else intensity
	road_mat.set_shader_parameter("wet", 0.0 if snowy else coverage)
	road_mat.set_shader_parameter("snow", coverage if snowy else 0.0)
	sun.light_color = light
	sun.light_energy = daylight * (1.0 - 0.31 * intensity - 0.2 * night + 0.32 * flash)
	sun.rotation_degrees.x = -48 + 27 * night
	env.fog_light_color = light
	env.fog_density = 0.0022 + 0.004 * intensity
	env.ambient_light_color = Color("cadfff").lerp(Color("8299d0"), night)
	env.sky.sky_material.set_shader_parameter("tint", light.lerp(Color("96aabf"), 0.25 * intensity))
	env.sky.sky_material.set_shader_parameter("night", night)
	env.sky.sky_material.set_shader_parameter("lightning", flash)


func flush_scenery(cast_shadows := true):
	for key in batches:
		var obj := MultiMeshInstance3D.new()
		var data := MultiMesh.new()
		data.transform_format = MultiMesh.TRANSFORM_3D
		data.use_colors = true
		data.mesh = mesh_for(key)
		data.instance_count = batches[key].size()
		for i in data.instance_count:
			data.set_instance_transform(i, batches[key][i][0])
			data.set_instance_color(i, batches[key][i][1])
		obj.multimesh = data
		if not cast_shadows or key in ["ball", "cone", "shell"]:
			obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		obj.material_override = scenery
		add_child(obj)
	batches.clear()


func v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


func near_tower(distance: float, side: int) -> bool:
	for site in track.towers:
		if site.y * side > 0 and fposmod(site.x - distance, track.length_m) < 64:
			return true
	return false


func build_road():
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var chunk_steps := roundi(80.0 / track.step)
	for i in track.points.size():
		if i > 0 and i % chunk_steps == 0:
			flush_scenery(false)
		var s: float = i * track.step
		var mid: float = s + track.step / 2
		var y: float = track.height(mid)
		var rot := Vector3(atan(track.grade(mid)), -Vector2.UP.angle_to(track.tangent(mid)), 0)
		var seg_basis := Basis.from_euler(rot)
		st.set_normal(seg_basis * Vector3.UP)
		var a: Vector2 = track.points[i]
		var j: int = (i + 1) % track.points.size()
		var b: Vector2 = track.points[j]
		var edges := [-9.3, -8.15, -7.95, 7.95, 8.15, 9.3]
		var curb: String = RAILS[track.index] if i % 4 < 2 else CAPS[track.index]
		var colors := [curb, GOLD, ["91948d", "ac9582", "909fa7", "bca69f", "c0b280", "859cb0"][track.index], GOLD, curb]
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
		for marker in track.pads:
			if absf(marker - mid) < 4:
				boost_strip(v3(track.sample_at(mid), y), seg_basis, 15.0)
		if absf(track.shortcut.pad - mid) < 4:
			var pad_lat: float = track.shortcut.side * (track.WIDTH + 2.5)
			boost_strip(v3(track.sample_at(mid, pad_lat), y), seg_basis, 6.5)
		if track.in_shortcut(mid):
			var lim: Vector2 = track.lateral_limits(mid)
			var sc_side: int = track.shortcut.side
			var outer: float = (lim.y if sc_side > 0 else -lim.x) + 1.16
			var deck_w: float = maxf(0.5, outer - track.WIDTH)
			var deck_lat: float = sc_side * (track.WIDTH + deck_w * 0.5)
			part(
				v3(track.sample_at(mid, deck_lat), y - 0.03),
				Vector3(deck_w, 0.08, track.step + 0.15),
				"4b8677",
				"box",
				rot
			)
		if track.lip > 0 and mid < track.lip and mid > track.lip - 18:
			part(v3(track.sample_at(mid), y + 0.035), Vector3(15, 0.04, 0.62), GOLD, "box", rot)
		for side in [-1, 1]:
			var rail_offset := 9.48
			if track.in_shortcut(mid) and side == track.shortcut.side:
				var lim: Vector2 = track.lateral_limits(mid)
				rail_offset = (lim.y if side > 0 else -lim.x) + 1.64
			var pt: Vector2 = track.sample_at(mid, rail_offset * side)
			var length: float = track.sample_at(s, side * rail_offset).distance_to(
				track.sample_at(s + track.step, side * rail_offset)
			)
			part(v3(pt, y + 0.08), Vector3(0.85, 0.48, length + 0.09), "65776d", "box", rot)
			part(v3(pt, y + 0.89), Vector3(0.36, 0.23, length + 0.13), RAILS[track.index], "box", rot)
			part(v3(pt, y + 0.56), Vector3(0.2, 0.43, length + 0.04), "536459", "box", rot)
			part(v3(pt, y + 0.82), Vector3(0.395, 0.051, length), "bca77b", "box", rot)
			part(v3(pt, y + 0.55), Vector3(0.255, 0.29, 0.29), "8d9b90", "box", rot + Vector3(PI / 4, 0, 0))
			if i % 2 == 0:
				part(v3(pt, y + 0.76), Vector3(0.52, 1.43, 0.52), "76867e", "box", rot)
				part(v3(pt, y + 1.36), Vector3(0.61, 0.08, 0.61), GOLD, "box", rot)
				part(v3(pt, y + 1.55), Vector3(0.64, 0.21, 0.64), CAPS[track.index], "box", rot)
			if i % 12 == (0 if side > 0 else 6) and not track.in_shortcut(mid) and not near_tower(mid, side):
				pavilions.roadside(self, track.index, v3(pt, y), seg_basis, side, i / 6)
			if i % 16 == 0 and not near_tower(mid, side):
				var pole: Vector3 = v3(pt, y) + seg_basis.x * side * 0.54
				part(pole + Vector3.UP * 3, Vector3(0.09, 6, 0.09), "643b25")
				part(pole + Vector3.UP * 6, Vector3.ONE * 0.28, GOLD, "ball")
				part(
					pole + Vector3.UP * 4.2,
					Vector3(1.1, 2.96, 0.075),
					["20504a", "9d4033", "2f4566", "9b475d", "89713c", "395e81"][track.index],
					"box",
					rot
				)
				part(
					pole + Vector3.UP * 4.25,
					Vector3(0.58, 0.58, 0.1),
					GOLD,
					"box",
					rot + Vector3(0, 0, PI / 4)
				)
				part(pole + Vector3.UP * 2.9, Vector3(1.13, 0.1, 0.11), GOLD, "box", rot)
			if i % 5 != 0:
				continue
			var angle: float = track.tangent(s - 10).angle_to(track.tangent(s + 10))
			if angle * side < -0.29:
				part(v3(pt, y + 1.75), Vector3(0.2, 1.95, 3.2), DARK, "box", rot)
				for z in [-0.8, 0.45]:
					for h in [-1, 1]:
						var loc := (
							v3(pt, y + 1.75 + h * 0.35) + seg_basis * Vector3(-side * 0.15, 0, z)
						)
						part(loc, Vector3(0.09, 1, 0.32), GOLD, "box", rot + Vector3(0.68 * h, 0, 0))
	flush_scenery(false)
	var road := MeshInstance3D.new()
	road.mesh = st.commit()
	road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	road_mat.shader = preload("res://src/visual/flagstone.gdshader")
	road_mat.set_shader_parameter("aggregate", aggregate)
	road_mat.set_shader_parameter("route", track.index)
	road.material_override = road_mat
	add_child(road)
	for x in 24:
		for z in 3:
			part(
				Vector3((x - 11.5) * 0.75, 0.018, (z - 1) * 0.75),
				Vector3(0.75, 0.025, 0.75),
				DARK if (x + z) % 2 else WHITE
			)
	gate(Vector3.ZERO, Vector3.ZERO, 0)
	flush_scenery()
	var title := Sprite3D.new()
	title.texture = preload("res://assets/branding/logo.png")
	title.pixel_size = 10.7 / title.texture.get_width()
	title.position = Vector3(0, 7.12, 1.98)
	add_child(title)


func boost_strip(center: Vector3, frame: Basis, width: float):
	var rot := frame.get_euler()
	part(center + frame.y * 0.022, Vector3(width, 0.035, track.step), "18675d", "box", rot)
	for side in [-1, 1]:
		var edge := center + frame * Vector3(side * (width / 2 - 0.14), 0.05, 0)
		part(edge, Vector3(0.22, 0.035, track.step), GOLD, "box", rot)
		var slope := (frame * Basis(Vector3.UP, -side * 0.36)).get_euler()
		for lane in ([-4.4, 0.0, 4.4] if width > 10 else [0.0]):
			var p := center + frame * Vector3(lane + side * 0.96, 0.06, 0)
			part(p, Vector3(2.15, 0.045, 0.56), "93f5dc", "box", slope)
			part(p + frame.z * 0.37, Vector3(2.15, 0.035, 0.10), GOLD, "box", slope)


func gate(center: Vector3, rot: Vector3, sector: int):
	var axis := Basis.from_euler(rot)
	for side in [-1, 1]:
		var pillar: Vector3 = center + axis.x * (side * 9.8)
		part(pillar + Vector3.UP * 3.75, Vector3(1.04, 7.5, 1.04), "633321", "wheel", rot)
		for h in [1.2, 5.7, 7.4]:
			part(pillar + Vector3.UP * h, Vector3(1.27, 0.24, 1.27), GOLD, "wheel", rot)
		part(pillar + Vector3.UP * 0.55, Vector3(1.56, 1.24, 1.56), "6c7871", "box", rot)
		var lamp: Vector3 = center + axis * Vector3(side * 7.1, 5.66, 0)
		part(lamp, Vector3(1.05, 1.47, 1.05), "be4831", "ball")
		part(lamp, Vector3(0.68, 1.54, 0.68), GOLD, "wheel")
		part(lamp - Vector3.UP * 1.0, Vector3(0.16, 0.61, 0.16), RED)
		part(
			center + axis * Vector3(side * 10.9, 8.28, 0),
			Vector3(4.1, 0.48, 3.7),
			DARK,
			"box",
			rot + Vector3(0, 0, side * 0.24)
		)
	part(center + Vector3.UP * 7, Vector3(22, 1.65, 0.96), DARK, "box", rot)
	part(center + Vector3.UP * 6.12, Vector3(22.1, 0.16, 1.09), GOLD, "box", rot)
	for layer in 4:
		part(
			center + Vector3.UP * (7.85 + layer * 0.25),
			Vector3(20 - layer * 0.43, 0.3, 3.9 - layer * 0.86),
			"2d504b",
			"box",
			rot
		)
	for i in sector:
		part(
			center + axis * Vector3((i - (sector - 1) * 0.5) * 1.48, 7, 0),
			Vector3(0.86, 0.86, 1.06),
			GOLD,
			"box",
			rot + Vector3(0, 0, PI / 4)
		)


func build_car(paint: String, model: int, helmet: int, label: String, ghost := false, driver := 0):
	var kart := KartView.new(paint, model, helmet, label, ghost, driver)
	kart.set_shadows(shadow_quality)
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


func prepare_grid(race, outfits: Array, ghost: bool, users := [], slot := 0, flames := []):
	clear_grid()
	for d in race.drivers:
		var name_tag: String = race.NAMES[d.id] if d.id else ""
		if users:
			name_tag = users[d.id] if d.id != slot else ""
		if name_tag and race.teams:
			name_tag = ("◆ " if d.id % 2 == 0 else "● ") + name_tag
		var outfit: Vector4i
		if users or not d.id:
			outfit = outfits[d.id]
		else:
			outfit = Vector4i(d.car.model, d.id, d.id % 2, d.id % KartView.DriverRig.DRIVER_FILES.size())
		if race.teams:
			outfit.y = 3 if d.id % 2 == 0 else 1
		build_car(race.COLORS[outfit.y], outfit.x, outfit.z, name_tag, false, outfit.w)
		karts.back().set_flame(flames[d.id] if d.id < flames.size() else d.id % 3)
	if ghost:
		build_car("7eeed4", race.drivers[0].car.model, 0, "最佳", true)
	for box in race.boxes:
		var node := Node3D.new()
		add_child(node)
		node.position = v3(box.pos, box.height + 1.14)
		if not assemblies.has("crate"):
			part(Vector3.ZERO, Vector3(1.15, 1.45, 1.15), "2e9781", "ball", Vector3.ZERO, node)
			for h in [-0.59, 0.0, 0.59]:
				var radius := 1.21 if h == 0 else 0.81
				part(Vector3.UP * h, Vector3(radius, 0.105, radius), GOLD, "wheel", Vector3.ZERO, node)
			part(Vector3.ZERO, Vector3(0.09, 1.53, 1.19), WHITE, "box", Vector3.ZERO, node)
		combine(node, "crate")
		crates.append(node)


func sync(race, active: bool, ghost: PackedVector4Array, dt: float):
	for rotor in pavilions.rotors:
		rotor.rotation.z = race.elapsed * 0.48
	for d in race.drivers:
		var k = karts[d.id]
		k.low_quality = low_quality
		var m = d.car
		var show: bool = not d.finish or race.mode == race.TRIAL
		k.visible = show
		if not show:
			if k.fire.visible or k.smoke[0].emitting:
				k.drive(m, dt, false, 0.0)
			continue
		k.position = v3(m.pos, m.altitude)
		k.rotation = Vector3(m.pitch, -m.travel - m.slip, 0)
		var side := 0.0
		if m.wall > 0:
			side = (m.pos - track.sample_at(m.distance)).dot(track.tangent(m.distance).rotated(PI / 2))
		k.drive(m, dt, active, side, d.slow > 0, d.unstable > 0)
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
		var show: bool = race.boxes[i].timer <= 0
		crates[i].visible = show
		if show:
			crates[i].rotation.y = race.elapsed * 1.8
	sync_spills(race.traps)


func sync_spills(traps: Dictionary):
	for id in spills.keys():
		if not traps.has(id):
			spills[id].queue_free()
			spills.erase(id)
	for id in traps:
		if spills.has(id):
			continue
		var node := Node3D.new()
		add_child(node)
		spills[id] = node
		node.position = v3(traps[id].pos, traps[id].height + 0.06)
		part(Vector3.ZERO, Vector3(4.8, 0.08, 4.8), "975881", "wheel", Vector3.ZERO, node)


func trace_wheels(id: int, kart: Node3D, distance: float):
	var rear := kart.transform * Vector3(0, 0, 0.94)
	if contacts.has(id) and rear.distance_squared_to(contacts[id][0]) < 0.36:
		return
	var points := PackedVector3Array([rear])
	var base_y: float = track.height(distance) + 0.035
	for side in [-1, 1]:
		var point: Vector3 = rear + kart.basis.x * (side * 0.92)
		point.y = base_y
		points.append(point)
	if contacts.has(id) and rear.distance_squared_to(contacts[id][0]) < 16:
		for i in [1, 2]:
			var start: Vector3 = contacts[id][i]
			var delta := points[i] - start
			var axes := Basis.looking_at(delta).scaled_local(Vector3(0.34, 0.014, delta.length() + 0.08))
			marks.set_instance_transform(mark_cursor, Transform3D(axes, start + delta * 0.5))
			mark_cursor = (mark_cursor + 1) % marks.instance_count
		marks.visible_instance_count = mini(marks.instance_count, marks.visible_instance_count + 2)
	contacts[id] = points


func build_landmarks():
	pavilions.build(self, track)
	for sector in range(1, 4):
		var s: float = track.length_m * sector / 4
		var rot := Vector3(0, -Vector2.UP.angle_to(track.tangent(s)), 0)
		var center := v3(track.sample_at(s), track.height(s))
		gate(center, rot, sector)
		flush_scenery()
