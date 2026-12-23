extends "res://src/visual/geometry.gd"

const KartView = preload("res://src/kart/kart_view.gd")
static var aggregate: ImageTexture
static var roads := {}

class Road:
	var builder := SurfaceTool.new()
	var next_point := 0
	var surface: ArrayMesh
	var sections: Array[MultiMesh] = []


var road_mat := ShaderMaterial.new()
var snowy := false
var coverage := 0.0
var daylight := 0.0
var pavilions := preload("res://src/track/pavilions.gd").new()
var marks := MultiMesh.new()
var rubber := ShaderMaterial.new()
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
var weather_quality := -1
var shadow_quality := -1
var scenery := ShaderMaterial.new()
var cliff := ShaderMaterial.new()
const SURFACES = preload("res://assets/world/surfaces.png")
const HORIZONS := [preload("res://assets/world/karst.png"), preload("res://assets/world/celestial.png")]
const RAILS := ["145044", "a52e21", "2d5385", "c12734", "af7125", "213d75"]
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
	sky.set_shader_parameter("mountains", HORIZONS[track.index / 3])
	sky.set_shader_parameter("clouds", preload("res://assets/world/palace.png"))
	tone = Color(["fff6de", "ffac70", "9ecbff", "ffecdd", "fff0ce", "75bbff"][track.index])
	sky.set_shader_parameter("tint", tone)
	sky.set_shader_parameter("route", track.index)
	sun.light_color = tone
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cadfff")
	env.ambient_light_energy = [0.43, 0.39, 0.37, 0.45, 0.52, 0.35][track.index]
	env.fog_enabled = true
	env.fog_density = 0.0029
	env.fog_light_energy = 0.82
	env.fog_light_color = tone
	env.fog_sky_affect = 0.0
	env.glow_intensity = 0.37
	env.glow_bloom = 0.045
	env.glow_hdr_threshold = 0.92
	world.environment = env
	add_child(world)
	sun.rotation_degrees = Vector3(-48, [-38, 63, -65, 36, -25, 72][track.index], 0)
	daylight = [0.54, 0.54, 0.35, 0.51, 0.55, 0.37][track.index]
	sun.light_energy = daylight
	sun.shadow_blur = 1.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)
	scenery.shader = preload("res://src/visual/scenery.gdshader")
	scenery.set_shader_parameter("surfaces", SURFACES)
	cliff.shader = preload("res://src/visual/cliff.gdshader")
	cliff.set_shader_parameter("surfaces", SURFACES)
	cliff.set_shader_parameter("frost", track.index in [2, 5])
	build_road()
	build_landmarks()
	if track.index == 1:
		var sea := MeshInstance3D.new()
		sea.mesh = PlaneMesh.new()
		sea.mesh.size = Vector2(1300,1300)
		sea.position = Vector3(160,-3.7,0)
		var tide := ShaderMaterial.new()
		tide.shader = preload("res://src/visual/bay.gdshader")
		tide.set_shader_parameter("mountains", HORIZONS[0])
		tide.set_shader_parameter("route", track.index)
		sea.material_override = tide
		sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sea)
	var trails := MultiMeshInstance3D.new()
	marks.transform_format = MultiMesh.TRANSFORM_3D
	marks.use_custom_data = true
	marks.mesh = BoxMesh.new()
	marks.instance_count = 512
	marks.visible_instance_count = 0
	trails.multimesh = marks
	rubber.shader = preload("res://src/visual/skid.gdshader")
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
	if weather_step == step and weather_quality == quality:
		return
	weather_step = step
	if weather_quality != quality:
		weather_quality = quality
		low_quality = quality == 0
		env.glow_enabled = quality == 2
	var night := 0.5 - 0.5 * cos(seconds * TAU / 150)
	if track.index == 5:
		night = 0.72 + night * 0.28
	var sunset := sin(night * PI)
	var light := tone.lerp(Color("ffb480"), sunset * 0.48).lerp(Color("607bcc"), night * 0.84)
	var flash := 0.0
	if not snowy and not low_quality:
		var storm_time := fposmod(seconds + track.index * 72 / TAU, 72.0)
		flash = 1.0 - smoothstep(0.0, 0.45, absf(storm_time - 18.0))
	coverage = 0.0 if low_quality else intensity
	road_mat.set_shader_parameter("wet", 0.0 if snowy else coverage)
	road_mat.set_shader_parameter("snow", coverage if snowy else 0.0)
	sun.light_color = light
	sun.light_energy = daylight * (1.0 - 0.31 * intensity - 0.2 * night + 0.32 * flash)
	sun.rotation_degrees.x = -48 + 27 * night
	env.fog_light_color = Color(["a0cef1", "f29579", "5892d8", "eedbff", "ffe3bf", "335aba"][track.index]).lerp(light, 0.22)
	env.fog_density = [0.0025,0.0021,0.0033,0.0023,0.0023,0.0036][track.index] + 0.004 * intensity
	env.fog_sun_scatter = 0.045 * (1.0-night)
	env.ambient_light_color = Color("cadfff").lerp(Color("8299d0"), night)
	var sky_tint := light.lerp(Color("96aabf"), 0.25 * intensity)
	road_mat.set_shader_parameter("sky_tint", sky_tint)
	env.sky.sky_material.set_shader_parameter("tint", sky_tint)
	env.sky.sky_material.set_shader_parameter("night", night)
	env.sky.sky_material.set_shader_parameter("lightning", flash)


func attach_section(data: MultiMesh, cast_shadows: bool):
	var obj := MultiMeshInstance3D.new()
	obj.multimesh = data
	if not cast_shadows:
		obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not data.mesh.surface_get_material(0):
		obj.material_override = cliff if data.mesh == workshop("crag") else scenery
	add_child(obj)


func flush_scenery(road: Road = null):
	for key in batches:
		var data := MultiMesh.new()
		data.transform_format = MultiMesh.TRANSFORM_3D
		data.use_colors = true
		var foliage: bool = key in ["pine", "crown", "grove"]
		if foliage or key in ["boost", "firefly"]:
			data.mesh = pavilions.scenery_mesh(key)
		elif key in ["wheel", "cone", "ball", "shell", "box"]:
			data.mesh = mesh_for(key)
		else:
			data.mesh = workshop(key)
		data.instance_count = batches[key].size()
		for i in data.instance_count:
			data.set_instance_transform(i, batches[key][i][0])
			data.set_instance_color(i, batches[key][i][1])
		if road:
			road.sections.append(data)
		else:
			attach_section(data, not foliage and key not in ["ball", "cone", "shell"])
	batches.clear()


func v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


func near_tower(course, distance: float, side: int) -> bool:
	for site in course.towers:
		if site.y * side > 0 and fposmod(site.x - distance, course.length_m) < 64:
			return true
	return false


# Bake one existing 80 m culling section per menu frame. Only completed meshes are attached.
func bake_section(course, result: Road):
	var st := result.builder
	if not result.next_point:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var end_point := mini(course.points.size(), result.next_point + roundi(80.0 / course.step))
	for i in range(result.next_point, end_point):
		var s: float = i * course.step
		var mid: float = s + course.step / 2
		var y: float = course.height(mid)
		var rot := Vector3(atan(course.grade(mid)), -Vector2.UP.angle_to(course.tangent(mid)), 0)
		var seg_basis := Basis.from_euler(rot)
		st.set_normal(seg_basis * Vector3.UP)
		var a: Vector2 = course.points[i]
		var j: int = (i + 1) % course.points.size()
		var b: Vector2 = course.points[j]
		var edges := [-9.3, -8.15, -7.95, 7.95, 8.15, 9.3]
		var from: Vector2 = course.sections[i]
		var to: Vector2 = course.sections[j]
		var narrow: bool = minf(from.y, to.y) < course.WIDTH
		var curb: String = RAILS[course.index] if i % 4 < 2 else CAPS[course.index]
		if narrow:
			curb = "ff722e" if i % 2 == 0 else "fff1c7"
		var row_a := PackedVector3Array()
		var row_b := PackedVector3Array()
		for edge: float in edges:
			var offset_a: float = from.x + edge + signf(edge) * (from.y - course.WIDTH)
			var offset_b: float = to.x + edge + signf(edge) * (to.y - course.WIDTH)
			row_a.append(v3(a + course.sides[i] * offset_a, course.heights[i]))
			row_b.append(v3(b + course.sides[j] * offset_b, course.heights[j]))
		var colors := [curb, GOLD, ["899899", "ac9582", "829fc9", "bfaaa8", "cfbfac", "6080be"][course.index], GOLD, curb]
		for k in 5:
			st.set_color(Color(colors[k]))
			var corners := [row_a[k], row_b[k], row_b[k + 1], row_a[k + 1]]
			for corner in [0, 1, 2, 0, 2, 3]:
				st.set_uv(Vector2(edges[k + int(corner >= 2)], s + course.step if corner in [1, 2] else s))
				st.add_vertex(corners[corner])
		for marker in course.pads:
			if absf(marker - mid) < 4:
				boost_strip(v3(course.sample_at(mid), y), seg_basis, 15.0, course.step)
		if absf(course.shortcut.pad - mid) < 4:
			var pad_lat: float = course.shortcut.side * (course.WIDTH + 2.5)
			boost_strip(v3(course.sample_at(mid, pad_lat), y), seg_basis, 6.5, course.step)
		if course.in_shortcut(mid):
			var lim: Vector2 = course.lateral_limits(mid)
			var sc_side: int = course.shortcut.side
			var outer: float = (lim.y if sc_side > 0 else -lim.x) + course.KART_RADIUS
			var deck_w: float = maxf(0.5, outer - course.WIDTH)
			var deck_lat: float = sc_side * (course.WIDTH + deck_w * 0.5)
			part(
				v3(course.sample_at(mid, deck_lat), y - 0.03),
				Vector3(deck_w, 0.08, course.step + 0.15),
				"4b8677",
				"box",
				rot
			)
		if course.lip > 0 and mid < course.lip and mid > course.lip - 18:
			part(v3(course.sample_at(mid), y + 0.035), Vector3(15, 0.04, 0.62), GOLD, "box", rot)
		for side in [-1, 1]:
			var edge_index := int(side > 0)
			var margin: float = side * (course.KART_RADIUS + 0.48)
			var start: Vector2 = a + course.sides[i] * (course.lateral_limits(s)[edge_index] + margin)
			var end: Vector2 = b + course.sides[j] * (course.lateral_limits(s + course.step)[edge_index] + margin)
			var pt := (start + end) * 0.5
			var length := start.distance_to(end)
			var rail_rot := Vector3(rot.x, -Vector2.UP.angle_to(end - start), 0)
			part(v3(pt, y + 0.08), Vector3(0.85, 0.48, length + 0.09), CAPS[course.index], "box", rail_rot)
			part(v3(pt, y + 0.89), Vector3(0.36, 0.23, length + 0.13), RAILS[course.index], "box", rail_rot)
			part(v3(pt, y + 0.56), Vector3(0.24, 0.51, length + 0.04), RAILS[course.index], "balustrade", rail_rot)
			part(v3(pt, y + 0.82), Vector3(0.395, 0.051, length), "bca77b", "box", rail_rot)
			if i % 2 == 0:
				part(v3(pt, y + 0.76), Vector3(0.52, 1.43, 0.52), RAILS[course.index], "box", rot)
				part(v3(pt, y + 1.36), Vector3(0.61, 0.08, 0.61), GOLD, "box", rot)
				part(v3(pt, y + 1.55), Vector3.ONE, "ff812f" if narrow else "ffffff", "finial", rot)
			if i % 12 == (0 if side > 0 else 6) and not course.in_shortcut(mid) and not near_tower(course, mid, side):
				pavilions.roadside(self, course.index, v3(pt, y), seg_basis, side, i / 6)
			if i % 16 == 0 and not near_tower(course, mid, side):
				var pole: Vector3 = v3(pt, y) + seg_basis.x * side * 0.54
				part(pole + Vector3.UP * 3, Vector3(0.09, 6, 0.09), "643b25")
				part(pole + Vector3.UP * 6, Vector3.ONE * 0.28, GOLD, "ball")
				part(
					pole + Vector3.UP * 4.2,
					Vector3.ONE,
					"ffffff",
					"pennant",
					rot
				)
			if i % 5 != 0:
				continue
			var angle: float = course.tangent(s - 10).angle_to(course.tangent(s + 10))
			if angle * side < -0.29:
				part(v3(pt, y + 1.75), Vector3(0.2, 1.95, 3.2), DARK, "box", rot)
				for z in [-0.8, 0.45]:
					for h in [-1, 1]:
						var loc := (
							v3(pt, y + 1.75 + h * 0.35) + seg_basis * Vector3(-side * 0.15, 0, z)
						)
						part(loc, Vector3(0.09, 1, 0.32), GOLD, "box", rot + Vector3(0.68 * h, 0, 0))
	flush_scenery(result)
	result.next_point = end_point
	if end_point == course.points.size():
		result.surface = st.commit()
		result.builder = null


func prepare_road(course, incremental: bool) -> Road:
	var key := Vector2i(course.index, int(course.reversed))
	if not roads.has(key):
		roads[key] = Road.new()
	var geometry: Road = roads[key]
	while not geometry.surface:
		bake_section(course, geometry)
		if incremental:
			break
	return geometry


func build_road():
	var geometry := prepare_road(track, false)
	for section in geometry.sections:
		attach_section(section, false)
	var road := MeshInstance3D.new()
	road.mesh = geometry.surface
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
	road_mat.set_shader_parameter("surfaces", SURFACES)
	road_mat.set_shader_parameter("mountains", HORIZONS[track.index / 3])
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


func boost_strip(center: Vector3, frame: Basis, width: float, step: float):
	var rot := frame.get_euler()
	part(center + frame.y * 0.022, Vector3(width, 0.035, step), "18675d", "boost", rot)
	for side in [-1, 1]:
		var edge := center + frame * Vector3(side * (width / 2 - 0.14), 0.05, 0)
		part(edge, Vector3(0.22, 0.035, step), GOLD, "box", rot)
		var slope := (frame * Basis(Vector3.UP, -side * 0.36)).get_euler()
		for lane in ([-4.4, 0.0, 4.4] if width > 10 else [0.0]):
			var p := center + frame * Vector3(lane + side * 0.96, 0.06, 0)
			part(p, Vector3(2.15, 0.045, 0.56), "93f5dc", "boost", slope)
			part(p + frame.z * 0.37, Vector3(2.15, 0.035, 0.10), GOLD, "box", slope)


func gate(center: Vector3, rot: Vector3, sector: int):
	var axis := Basis.from_euler(rot)
	part(center, Vector3.ONE, "ffffff", "checkpoint", rot)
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
		var relic := MeshInstance3D.new()
		relic.mesh = workshop("relic")
		relic.material_override = scenery
		node.add_child(relic)
		crates.append(node)


func sync(race, active: bool, ghost: PackedVector4Array, dt: float):
	rubber.set_shader_parameter("elapsed", race.elapsed)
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
			side = (m.pos - track.sample_at(m.distance, track.road_at(m.distance).x)).dot(track.tangent(m.distance).rotated(PI / 2))
		k.drive(m, dt, active, side, d.slow > 0, d.unstable > 0, coverage, snowy)
		k.shield.visible = d.shield > 0 or d.safe > 0
		if active:
			if k.visible and m.drift and not m.airborne:
				trace_wheels(d.id, k, m.distance, race.elapsed)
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


func trace_wheels(id: int, kart: Node3D, distance: float, elapsed: float):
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
			var axes := Basis.looking_at(delta).scaled_local(Vector3(0.34 * KartView.Motor.KART_SCALE, 0.014, delta.length() + 0.08))
			marks.set_instance_transform(mark_cursor, Transform3D(axes, start + delta * 0.5))
			marks.set_instance_custom_data(mark_cursor, Color(elapsed,0,0))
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
