extends RefCounted

const GOLD := "e1b467"
const JADE := "68bba6"
const WOOD := "753923"
const TILE := ["ffffff", "ffbf96", "bcdafa", "ffc9e1", "ffe6a6", "97bffc"]
var rotors: Array[Node3D] = []
static var variants := {}
static var leaves: ShaderMaterial
const Geometry = preload("res://src/visual/geometry.gd")


static func leaf_material() -> ShaderMaterial:
	var image := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 184
	for i in 340:
		var origin := Vector2i(rng.randi_range(0, 127), rng.randi_range(0, 127))
		if origin.distance_to(Vector2i(64,64)) > 61.0:
			continue
		var value := rng.randf_range(0.44, 1.0)
		var tilt := rng.randf_range(-0.8, 0.8)
		for x in range(-9, 10):
			var half_width := 4 - absi(x) / 2
			for y in range(-half_width, half_width + 1):
				var p := origin + Vector2i(x, y + roundi(tilt * x))
				image.set_pixel(posmod(p.x, 128), posmod(p.y, 128), Color(value, value, value))
	image.fill_rect(Rect2i(58, 58, 12, 12), Color.WHITE)
	image.generate_mipmaps()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/visual/leaves.gdshader")
	mat.set_shader_parameter("clusters", ImageTexture.create_from_image(image))
	return mat


# Reuse one lobed silhouette per species across all scenery batches.
static func scenery_mesh(kind: String) -> Mesh:
	if variants.has(kind):
		return variants[kind]
	if kind == "grove":
		var tree := QuadMesh.new()
		var canopy := ShaderMaterial.new()
		canopy.shader = preload("res://src/visual/grove.gdshader")
		canopy.set_shader_parameter("trees", preload("res://assets/world/grove.png"))
		tree.material = canopy
		variants[kind] = tree
		return tree
	if kind == "firefly":
		var bug := QuadMesh.new()
		var glow := ShaderMaterial.new()
		glow.shader = preload("res://src/visual/firefly.gdshader")
		bug.material = glow
		variants[kind] = bug
		return bug
	if kind == "boost":
		var strip := BoxMesh.new()
		var energy := ShaderMaterial.new()
		energy.shader = preload("res://src/visual/boost.gdshader")
		strip.material = energy
		variants[kind] = strip
		return strip
	if not leaves:
		leaves = leaf_material()
	var crown := Geometry.workshop(kind)
	crown.surface_set_material(0, leaves)
	variants[kind] = crown
	return variants[kind]


func build(world, track):
	for site: Vector3 in track.towers:
		var p: Vector2 = track.sample_at(site.x, site.y)
		var base := Vector3(p.x, track.height(site.x) - 3, p.y)
		var facing := -Vector2.UP.angle_to(track.tangent(site.x - 36))
		var levels := int(site.z)
		var axis := Basis(Vector3.UP, facing)
		var yaw := Vector3(0, facing, 0)
		world.part(base - Vector3.UP * 15, Vector3(13, 30, 13), "576965", "crag")
		for j in 7:
			var angle := TAU * j / 7
			var rock := base + Vector3(4.7, -8.5 - j % 3, 0).rotated(Vector3.UP, angle)
			world.part(
				rock,
				Vector3(4.6, 14 + j % 4, 4.6),
				["61716c", "475f59", "77847a"][j % 3],
				"crag",
				Vector3(0, angle, -0.17)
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
					world.part(tip, Vector3(size, 2.7, size), ["154a47", "27655b", "47826c"][tier], "pine")
					if world.snowy:
						world.part(tip + Vector3.UP * 0.52, Vector3(size * 0.76, 2.0, size * 0.76), "d5ecff", "pine")
		if track.index in [0, 1, 2, 3]:
			var cascade := MeshInstance3D.new()
			cascade.mesh = QuadMesh.new()
			cascade.mesh.size = Vector2(3.6, 30)
			cascade.material_override = ShaderMaterial.new()
			cascade.material_override.shader = preload("res://src/visual/waterfall.gdshader")
			cascade.material_override.set_shader_parameter("frozen", track.index == 2)
			cascade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cascade.position = base + axis.z * 7.6 - Vector3.UP * 14.4
			cascade.rotation = yaw
			world.add_child(cascade)
		for floor_index in levels:
			var origin := base + Vector3.UP * (0.7 + floor_index * 5.8)
			var radius := 5.1 - floor_index * 0.58
			world.part(origin, Vector3(radius / 5, 1, radius / 5), TILE[track.index], "pavilion", yaw)
			if track.index in [1, 3, 4]:
				for corner in 4:
					var offset := Vector3(radius * 1.24, 1.3, radius * 1.24).rotated(Vector3.UP, corner * PI / 2)
					world.part(origin + axis * offset, Vector3(5.1, 4.6, 5.1), "ffffff", "lantern", yaw)
			world.part(origin + Vector3.UP * 4.25, Vector3(radius * 1.4, 1, radius * 1.4), TILE[track.index], "eaves", yaw)
		var peak := base + Vector3.UP * (levels * 5.8 + 1.5)
		world.part(peak, Vector3(1.2, 4.3, 1.2), GOLD, "cone")
		world.part(peak + Vector3.UP * 1.34, Vector3.ONE * 0.9, JADE, "ball")
		if track.index == 0:
			windmill(world, base, axis, yaw)
		elif track.index == 2:
			world.part(peak + Vector3.UP * 4, Vector3.ONE, "ffffff", "observatory", yaw)
		elif track.index == 3:
			peach_grove(world, base, axis)
		elif track.index == 4:
			world.part(peak, Vector3.ONE, "ffffff", "cloud_gate", yaw)
		elif track.index == 5:
			world.part(peak + Vector3.UP * 6, Vector3.ONE, "ffffff", "moon_wheel", yaw)
		world.flush_scenery()


func plant(world, base: Vector3, species: int, height: float, index: int):
	var cell := Color((species % 3) * 0.5, species / 3, (index / 2) % 2)
	var size := Vector3(height * (0.93 + 0.16 * cos(index * 3.9)), height, 1.0)
	world.part(base + Vector3.UP * height * 0.46, size, cell.to_html(false), "grove")


# Local X points away from the road. Keep decorations in the same culling batch as the rail.
func roadside(world, route: int, foot: Vector3, frame: Basis, side: int, index: int):
	var out := frame.x * side
	var yaw := frame.get_euler()
	var high := 5.0 + 1.8 * sin(index * 1.79)
	var base := foot + out * 2.8 - Vector3.UP * 0.6
	match route:
		0, 3:
			var blossom := route == 3
			garden(world,base,out,frame.z,index,blossom)
			if blossom and index%3 == 1:
				var arch := base + out * 5.2
				world.part(arch, Vector3.ONE, "ffffff", "bridge", yaw)
				for end in [-1,1]:
					world.part(arch+frame.z*end*6-Vector3.UP*5,Vector3(5,10,6),"716261","crag")
			world.part(base - Vector3.UP * 3.8, Vector3(5, 8, 6), "45655a", "crag", yaw)
			plant(world, base, 3 if blossom else int(index % 3 == 1), high + 2.6, index)
			if index % 3 != 1:
				plant(world, base + frame.z * 2.3 - out * 0.9, 3 if blossom else 1, high * 0.85, index+2)
		1:
			var shore := base + out * 5.5
			if index % 3 == 1:
				world.part(shore-Vector3.UP*6, Vector3(9,12,9), "684f4b", "crag", yaw)
				world.part(shore, Vector3.ONE, "ffffff", "beacon")
			else:
				shore.y = -3.7
				world.part(shore, Vector3.ONE, "ffffff", "junk", Vector3.UP*(yaw.y+0.24*sin(index)))
			var post := foot + out * 0.9
			world.part(post + Vector3.UP * 2.7, Vector3(0.32, 6, 0.32), WOOD, "wheel")
			world.part(post + Vector3.UP * 5.3, Vector3(3.6, 0.28, 0.35), WOOD, "box", yaw)
			for j in [-1, 1]:
				var lamp: Vector3 = post + out * j * 1.35 + Vector3.UP * 4.15
				world.part(lamp, Vector3(0.24, 2.4, 0.24), GOLD, "wheel")
				world.part(lamp, Vector3(1.14, 1.56, 1.14), "ed4824", "ball")
				world.part(lamp, Vector3(1.16, 0.18, 1.16), "ffce60", "wheel")
		2:
			world.part(base - Vector3.UP * 5, Vector3(5.8, 10, 6), "46628a", "crag", yaw)
			plant(world, base, 2, high + 4.3, index)
			plant(world, base + frame.z * 1.9 - out, 2, high + 0.5, index + 2)
		4:
			plant(world, base + out * 2.0, 4, high + 1.7, index)
			world.part(base, Vector3.ONE, "ffffff", "dragon", Vector3.UP*(yaw.y + (PI if side<0 else 0.0)))
		5:
			for j in 19:
				var bug := base + frame.z*5.0*cos(j*2.6) - out*(1.7+sin(j*1.64)) + Vector3.UP*(1.5+j*0.22)
				world.part(bug,Vector3.ONE,"aeffff","firefly")
			if index%3 != 0:
				world.part(base + out * 2.5, Vector3.ONE, "ffffff", "ruin", yaw)
			world.part(base - Vector3.UP * 4, Vector3(6.4, 9, 7.4), "394f8b", "crag", yaw)
			plant(world, base, 5, high + 3.6, index)
			plant(world, base + frame.z * 2.1 - out, 5, high * 0.9, index + 2)


func windmill(world, base: Vector3, axis: Basis, yaw: Vector3):
	var hub := base + Vector3.UP * 9.0
	world.part(hub + axis.z * 6, Vector3(1.1, 1.1, 6), WOOD, "wheel", yaw + Vector3(PI / 2, 0, 0))
	var rotor := MeshInstance3D.new()
	rotor.mesh = world.workshop("rotor")
	rotor.material_override = world.scenery
	rotor.transform = Transform3D(axis, hub + axis.z * 9)
	world.add_child(rotor)
	rotors.append(rotor)


func peach_grove(world, base: Vector3, axis: Basis):
	for i in 5:
		var tree := base + axis * Vector3(6.1, 0.7, 0).rotated(Vector3.UP, TAU * i / 5)
		plant(world, tree, 3, 5.7 + i % 3, i)


func garden(world, p: Vector3, out: Vector3, along: Vector3, i: int, peach: bool):
	for k in 4:
		var root := p - out*1.62 + along*(k-2)*0.84
		world.part(root+Vector3.UP*0.56, Vector3(1.18,1.08,1.4), "508358", "crown", Vector3.UP*k)
		world.part(root+Vector3.UP*1.06, Vector3(0.49,0.44,0.64), "fdaeb9" if peach else "ffdd80", "crown")
		var vine := root - out * 0.77
		for j in 3:
			vine += Vector3.DOWN*(0.6+0.29*sin(k+i)) + along*(0.12*sin(j+k))
			world.part(vine, Vector3(0.34,1.3,0.36), "476d4d", "crown")
	var lamp := p - out*1.6 + along*2.4
	world.part(lamp, Vector3.ONE, "ffffff", "stone_lamp")
	if peach:
		var tip := p + along*2.35 + Vector3.UP*3.4
		world.part(tip, Vector3.ONE, "ffffff" if i%3 else "ffc594", "parasol", Vector3(0.1,i,0.11))
		return
	if i % 3:
		world.part(p + out*5.7, Vector3.ONE*(0.92+0.13*sin(i)), "ffffff", "paddies", Vector3.UP*i)
