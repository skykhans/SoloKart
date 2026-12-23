extends RefCounted

const GOLD := "e1b467"
const JADE := "68bba6"
const WOOD := "753923"
const TILE := ["23564f", "463e3a", "243958", "734256", "86723e", "295874"]
var rotors: Array[Node3D] = []
var roofs := SurfaceTool.new()


func build(world, track):
	roofs.begin(Mesh.PRIMITIVE_TRIANGLES)
	for site: Vector3 in track.towers:
		var p: Vector2 = track.sample_at(site.x, site.y)
		var base := Vector3(p.x, track.height(site.x) - 3, p.y)
		var facing := -Vector2.UP.angle_to(track.tangent(site.x - 36))
		var levels := int(site.z)
		var axis := Basis(Vector3.UP, facing)
		var yaw := Vector3(0, facing, 0)
		world.part(base - Vector3.UP * 15, Vector3(13, 30, 13), "576965", "cone", Vector3(PI, 0, 0))
		for j in 7:
			var angle := TAU * j / 7
			var rock := base + Vector3(4.7, -8.5 - j % 3, 0).rotated(Vector3.UP, angle)
			world.part(
				rock,
				Vector3(4.6, 14 + j % 4, 4.6),
				["61716c", "475f59", "77847a"][j % 3],
				"cone",
				Vector3(PI, angle, -0.17)
			)
		world.part(base, Vector3(15, 1.3, 15), "a2aaa0", "wheel")
		world.part(base + Vector3.UP * 0.65, Vector3(14, 0.22, 14), GOLD, "wheel")
		if track.index != 3:
			for side in [-1, 1]:
				var pine: Vector3 = base + axis.x * side * 6.3
				world.part(pine + Vector3.UP * 2.3, Vector3(0.44, 5, 0.44), "503731", "wheel")
				for tier in 3:
					var size := 3.9 - tier * 0.76
					var tip: Vector3 = pine + Vector3.UP * (2.7 + tier * 1.26 + side * 0.38)
					world.part(tip, Vector3(size, 2.7, size), ["154a47", "27655b", "47826c"][tier], "cone")
					if world.snowy:
						world.part(tip + Vector3.UP * 0.52, Vector3(size * 0.76, 2.0, size * 0.76), "d5ecff", "cone")
		if track.index in [1, 3]:
			var cascade := MeshInstance3D.new()
			cascade.mesh = QuadMesh.new()
			cascade.mesh.size = Vector2(3.6, 30)
			cascade.material_override = ShaderMaterial.new()
			cascade.material_override.shader = preload("res://src/visual/waterfall.gdshader")
			cascade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cascade.position = base + axis.z * 7.6 - Vector3.UP * 14.4
			cascade.rotation = yaw
			world.add_child(cascade)
		for floor_index in levels:
			var origin := base + Vector3.UP * (0.7 + floor_index * 5.8)
			var radius := 5.1 - floor_index * 0.58
			world.part(
				origin + Vector3.UP * 2.2, Vector3(radius * 1.64, 4.4, radius * 1.64), WOOD, "box", yaw
			)
			for j in 4:
				var wall := axis.rotated(Vector3.UP, j * PI / 2)
				var rot := yaw + Vector3.UP * j * PI / 2
				var center := origin + wall.z * radius * 0.83
				world.part(center + Vector3.UP * 2.3, Vector3(radius * 1.38, 2.3, 0.12), "ffcd83", "box", rot)
				for k in range(-3, 4):
					world.part(
						center + wall * Vector3(radius * k * 0.2, 2.3, 0.1),
						Vector3(0.14, 2.42, 0.15),
						WOOD,
						"box",
						rot
					)
				for h in [1.2, 3.1]:
					world.part(
						center + Vector3.UP * h + wall.z * 0.16,
						Vector3(radius * 1.53, 0.14, 0.14),
						GOLD,
						"box",
						rot
					)
				var corner := origin + (wall.x + wall.z) * radius * 0.92
				world.part(corner + Vector3.UP * 2.3, Vector3(0.63, 4.6, 0.63), WOOD, "wheel")
				world.part(corner + Vector3.UP * 3.9, Vector3(1, 0.48, 1), GOLD, "box", rot)
				if track.index == 1:
					var lamp := origin + (wall.x + wall.z) * radius * 1.24 + Vector3.UP * 4.05
					world.part(lamp, Vector3(0.65, 2.6, 0.65), GOLD, "wheel")
					world.part(lamp, Vector3(1.35, 1.95, 1.35), "e34c26", "ball")
				roof_face(origin + Vector3.UP * 4.25, wall, radius * 1.4, track.index)
		var peak := base + Vector3.UP * (levels * 5.8 + 1.5)
		world.part(peak, Vector3(1.2, 4.3, 1.2), GOLD, "cone")
		world.part(peak + Vector3.UP * 1.34, Vector3.ONE * 0.9, JADE, "ball")
		if track.index == 0:
			windmill(world, base, axis, yaw)
		elif track.index == 2:
			observatory(world, peak + Vector3.UP * 4, yaw)
		elif track.index == 3:
			peach_grove(world, base, axis)
		elif track.index == 4:
			cloud_gate(world, peak, axis, yaw)
		elif track.index == 5:
			moon_wheel(world, peak + Vector3.UP * 6, yaw)
		world.flush_scenery()
	var roof := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	roofs.generate_normals()
	roofs.set_material(mat)
	roof.mesh = roofs.commit()
	world.add_child(roof)
	roofs.clear()


# Local X points away from the road. Keep decorations in the same culling batch as the rail.
func roadside(world, route: int, foot: Vector3, frame: Basis, side: int, index: int):
	var out := frame.x * side
	var yaw := frame.get_euler()
	var high := 5.0 + 1.8 * sin(index * 1.79)
	var base := foot + out * 2.8 - Vector3.UP * 0.6
	match route:
		0, 3:
			var blossom := route == 3
			var leaves := ["ffddde", "ee90a9", "dc6082"] if blossom else ["a0c863", "60994c", "337561"]
			world.part(base - Vector3.UP * 3.8, Vector3(5, 8, 6), "45655a", "cone", Vector3(PI, 0, 0))
			world.part(base, Vector3(5.6, 1.2, 7), "71935d", "ball")
			world.part(base + Vector3.UP * high * 0.42, Vector3(0.48, high, 0.48), "623f36", "wheel", yaw + Vector3(0, 0, side * 0.07))
			for j in 3:
				var crown := base + frame.z * (j - 1) * 1.8 + Vector3.UP * (high + (1.5 if j == 1 else 0.0))
				var branch := crown - (base + Vector3.UP * high * 0.55)
				world.part(crown - branch * 0.5, Vector3(0.24, branch.length(), 0.24), "573330", "wheel", Quaternion(Vector3.UP, branch.normalized()).get_euler())
				var spread := 1.1 + 0.35 * sin(index + j)
				for k in 4:
					var angle := k * PI * 0.5 + index + j
					var offset := (out * cos(angle) + frame.z * sin(angle)) * spread
					var bud := crown + offset + Vector3.UP * (0.64 * sin(angle * 2.4))
					var size := Vector3(3.5, 2.3 if blossom else 1.65, 3.1)
					world.part(bud, size, leaves[(index + j + k) % 3], "ball", yaw)
		1:
			var post := foot + out * 0.9
			world.part(post + Vector3.UP * 2.7, Vector3(0.32, 6, 0.32), WOOD, "wheel")
			world.part(post + Vector3.UP * 5.3, Vector3(3.6, 0.28, 0.35), WOOD, "box", yaw)
			for j in [-1, 1]:
				var lamp: Vector3 = post + out * j * 1.35 + Vector3.UP * 4.15
				world.part(lamp, Vector3(0.24, 2.4, 0.24), GOLD, "wheel")
				world.part(lamp, Vector3(1.14, 1.56, 1.14), "ed4824", "ball")
				world.part(lamp, Vector3(1.16, 0.18, 1.16), "ffce60", "wheel")
		2:
			world.part(base - Vector3.UP * 5, Vector3(5.8, 10, 6), "46628a", "cone", Vector3(PI, 0, 0))
			world.part(base + Vector3.UP * 1.4, Vector3(0.5, 3.2, 0.5), "483740", "wheel")
			for j in 4:
				var top := base + Vector3.UP * (2.6 + j * high * 0.27)
				var width := 5.8 - j * 1.08
				world.part(top, Vector3(width, 3.2, width), "244766", "cone")
				world.part(top + Vector3.UP * 0.58, Vector3(width * 0.84, 2.6, width * 0.84), "e1f9ff", "cone")
		4:
			world.part(base, Vector3(1.6, 24, 1.6), "ecd6a5", "wheel")
			world.part(base - Vector3.UP * 14, Vector3(2.5, 4, 2.5), GOLD, "cone", Vector3(PI, 0, 0))
			for h in [-12, -10, 2, 9, 11]:
				world.part(base + Vector3.UP * h, Vector3(2.14, 0.62, 2.14), GOLD, "wheel")
			world.part(base + Vector3.UP * 12, Vector3(4.4, 0.58, 4.4), "875123", "box", yaw)
			world.part(base + Vector3.UP * 13.4, Vector3(4.3, 2.7, 4.3), "428674", "cone")
			world.part(base + Vector3.UP * 15, Vector3.ONE * 1.1, "ffe79b", "ball")
		5:
			world.part(base - Vector3.UP * 4, Vector3(6.4, 9, 7.4), "394f8b", "cone", Vector3(PI, 0, 0))
			world.part(base, Vector3(6.6, 1.5, 7.6), "a2cfea", "ball")
			for j in 5:
				var angle := j * TAU / 5 + index
				var radius := 0.0 if j == 0 else 1.8
				var offset := (out * cos(angle) + frame.z * sin(angle)) * radius
				var shard := base + offset
				var size := high * (1.48 if j == 0 else 0.65 + 0.24 * cos(angle))
				var axis := (Vector3.UP + offset * 0.22).normalized()
				var tilt := Quaternion(Vector3.UP, axis).get_euler()
				var width := 3.2 if j == 0 else 2.1
				var color: String = ["66deff", "8175cf", "94bdff", "47acdf", "a7ecff"][j]
				world.part(shard + axis * (size * 0.45), Vector3(width, size, width), color, "cone", tilt)


# A concave tiled slope with a raised lip at both ends of the eave.
func roof_face(center: Vector3, wall: Basis, radius: float, route: int):
	var last := PackedVector3Array()
	for j in 13:
		var u := (j - 6) / 6.0
		var row := PackedVector3Array()
		for v in [1.0, 1.0, 0.78, 0.48, 0.0]:
			var y: float = 2.55 * (1 - v) * (1 - v) + 1.32 * pow(absf(u) * v, 3)
			row.append(
				center + wall * Vector3(radius * u * v, y + (0.0 if row.is_empty() else 0.34), radius * v)
			)
		if j:
			for k in 4:
				roofs.set_color(Color(GOLD if k == 0 else TILE[route]))
				for vertex in [last[k], last[k + 1], row[k]]:
					roofs.add_vertex(vertex)
				if k < 3:
					for vertex in [row[k], last[k + 1], row[k + 1]]:
						roofs.add_vertex(vertex)
		last = row


func windmill(world, base: Vector3, axis: Basis, yaw: Vector3):
	var hub := base + Vector3.UP * 9.0
	world.part(hub + axis.z * 6, Vector3(1.1, 1.1, 6), WOOD, "wheel", yaw + Vector3(PI / 2, 0, 0))
	var rotor := Node3D.new()
	rotor.transform = Transform3D(axis, hub + axis.z * 9)
	world.add_child(rotor)
	rotors.append(rotor)
	for blade in 6:
		var angle := blade * TAU / 6
		var rot := Vector3(0, 0, angle)
		var radial := Basis(Vector3.BACK, angle)
		world.part(radial.y * 4.3, Vector3(0.22, 8.6, 0.32), GOLD, "box", rot, rotor)
		world.part(radial * Vector3(0.95, 5.55, 0), Vector3(1.8, 5.6, 0.14), "256959", "box", rot, rotor)
		for h in [3.0, 5.55, 8.1]:
			world.part(radial * Vector3(0.92, h, 0), Vector3(2, 0.15, 0.22), GOLD, "box", rot, rotor)
	world.part(Vector3.ZERO, Vector3(2.7, 2.7, 1.6), GOLD, "ball", Vector3.ZERO, rotor)
	world.part(Vector3.BACK * 0.6, Vector3(1.8, 1.8, 1.1), JADE, "ball", Vector3.ZERO, rotor)
	world.combine(rotor, "windmill")


func observatory(world, center: Vector3, yaw: Vector3):
	world.part(center, Vector3.ONE * 3.9, "bafff2", "shell")
	for angle in [-0.6, 0.6]:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 5.6
		torus.outer_radius = 6.0
		torus.rings = 40
		torus.ring_segments = 6
		ring.mesh = torus
		ring.position = center
		ring.rotation = yaw + Vector3(0.68, 0, angle)
		ring.material_override = world.material(GOLD)
		world.add_child(ring)


func peach_grove(world, base: Vector3, axis: Basis):
	for i in 5:
		var tree := base + axis * Vector3(6.1, 0.7, 0).rotated(Vector3.UP, TAU * i / 5)
		var high := 4.8 + i % 3
		world.part(tree + Vector3.UP * high / 2, Vector3(0.68, high, 0.68), "522e35", "wheel")
		for j in 5:
			var angle := TAU * j / 5 + i
			var twig := Vector3(1.95, 1.9 + 0.65 * sin(angle * 3), 0).rotated(Vector3.UP, angle)
			var fork := tree + Vector3.UP * (high - 1.6)
			var tilt := Quaternion(Vector3.UP, twig.normalized()).get_euler()
			world.part(fork + twig * 0.5, Vector3(0.25, twig.length(), 0.25), "64373c", "wheel", tilt)
			var blossom := fork + twig
			world.part(blossom, Vector3(3.8, 2.5, 3.2), "c35b78", "ball")
			world.part(blossom + Vector3.UP * 0.8, Vector3(3.5, 2.0, 3.3), "ffb1be" if j % 2 else "ffe1dd", "ball")


func cloud_gate(world, peak: Vector3, axis: Basis, yaw: Vector3):
	for side in [-1, 1]:
		var foot: Vector3 = peak + axis.x * side * 6.5 - Vector3.UP * 13
		world.part(foot + Vector3.UP * 8, Vector3(1.3, 19, 1.3), "c7ebd7", "wheel")
		for h in [2, 11, 15, 17]:
			world.part(foot + Vector3.UP * h, Vector3(1.8, 0.65, 1.8), GOLD, "wheel")
		world.part(foot + Vector3.UP * 19, Vector3(2.2, 3.9, 2.2), JADE, "cone")
		world.part(peak + axis.x * side * 5.1, Vector3(1.9, 8, 0.17), "993329", "box", yaw)
	for h in [2, 4]:
		world.part(peak + Vector3.UP * h, Vector3(17, 0.65, 1.3), GOLD, "box", yaw)
	world.part(peak + Vector3.UP * 3, Vector3(4.8, 2.4, 1.55), "326358", "box", yaw)


func moon_wheel(world, center: Vector3, yaw: Vector3):
	var axis := Basis.from_euler(yaw)
	for i in 36:
		var angle := TAU * i / 36
		var radial := axis * Vector3(cos(angle), sin(angle), 0)
		var rot := (axis * Basis(Vector3.BACK, angle)).get_euler()
		world.part(center + radial * 6, Vector3(0.52, 1.12, 0.55), GOLD, "box", rot)
		world.part(center + radial * 5.45, Vector3(0.68, 1.03, 0.48), "a5f2ec", "box", rot)
		if i % 3 == 0:
			world.part(center + radial * 7, Vector3(2.4, 0.58, 0.58), "d5efff", "shell", rot)
	world.part(center, Vector3.ONE * 5.9, "c2fff6", "ball")
