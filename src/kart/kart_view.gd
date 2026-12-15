extends "res://src/visual/geometry.gd"

const MODELS = preload("res://src/kart/motor.gd").MODELS
const DriverRig = preload("res://src/kart/driver_rig.gd")
const RUBBER := "101627"
const STEEL := "916135"
const ICE := "97ead3"
static var finish := ShaderMaterial.new()
static var tag_font: SystemFont
var chassis := Node3D.new()
var locks := MeshInstance3D.new()
var head := Node3D.new()
var yoke := Node3D.new()
var grip_left := Marker3D.new()
var grip_right := Marker3D.new()
var rig: DriverRig
var fire := Node3D.new()
var wheels: Array[Node3D] = []
var hubs: Array[Node3D] = []
var arms: Array[MeshInstance3D] = []
var forearms: Array[MeshInstance3D] = []
var gloves: Array[MeshInstance3D] = []
var smoke := []
var shield: MeshInstance3D
var spin := 0.0
var compression := 0.0
var previous_hit := false
var last_steer := 99.0
var last_landing := -1.0
var name_tag: Label3D
var sparks: GPUParticles3D


const DRIVER_HAIR := ["201c1b", "1b2433", "3b1d1a", "c9d4de"]
const DRIVER_COLLAR := ["f5f2eb", "d8e8f2", "f5dfd5", "e6f2f5"]
const DRIVER_GEM := ["a5ded8", "78b8e6", "f29157", "d8ecff"]


func _init(paint: String, model: int, helmet: int, label: String, ghost := false, driver := 0):
	if not finish.shader:
		finish.shader = preload("res://src/visual/jade.gdshader")
	for tint in [GOLD, STEEL, "f1cf81", "c79954", "d6c397"]:
		material(tint).metallic = 0.56
		material(tint).roughness = 0.24
	for tint in [paint, ICE, "66b29b", "91d7bc", "48c3ad"]:
		material(tint).roughness = 0.25
	material(DRIVER_HAIR[driver]).roughness = 0.39
	material(DRIVER_GEM[driver]).roughness = 0.25
	material("f4c7a1").roughness = 0.62
	material("4a3225").roughness = 0.78
	material("241c1a").roughness = 0.78
	add_child(chassis)
	chassis.add_child(fire)
	fire.position.z = 1.61
	fire.visible = false
	build_shell(model, paint)
	var use_rig := DriverRig.available(driver)
	if use_rig:
		build_yoke()
		chassis.add_child(head)
		head.add_child(locks)
		locks.mesh = mesh_for("box" if helmet == 0 else "ball")
		locks.visible = false
		var scene := load(DriverRig.driver_path(driver)) as PackedScene
		if scene:
			rig = DriverRig.new()
			chassis.add_child(rig)
			rig.setup_from_scene(scene.instantiate(), driver, helmet, paint, ghost)
		combine(chassis, "shell_%d_%s" % [model, paint], [], finish)
	else:
		build_driver(helmet, paint, driver)
		combine(chassis, "body_%d_%s_%d" % [model, paint, driver], arms + forearms + gloves, finish)
		combine(head, "head_%d_%d" % [helmet, driver], [locks], finish)
	for side in [-1, 1]:
		for axle in [-1, 1]:
			build_wheel(side, axle, model)
		if not ghost:
			smoke.append(particles(Vector3(side * 0.92, 0.15, 1.04), false))
	combine(yoke, "steering", [], finish)
	combine(fire, "boost", [], finish)
	for i in wheels.size():
		combine(wheels[i], "tire_%d_%d" % [model, i / 2], [], finish)
	if not ghost:
		sparks = particles(Vector3.ZERO, true)
	if label:
		if not tag_font:
			tag_font = SystemFont.new()
			tag_font.font_names = ["Microsoft YaHei UI"]
		name_tag = Label3D.new()
		name_tag.text = label
		name_tag.font = tag_font
		name_tag.font_size = 48
		name_tag.pixel_size = 0.011
		name_tag.outline_size = 14
		name_tag.position.y = 2.94
		name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		name_tag.visibility_range_end = 42
		add_child(name_tag)
	if ghost:
		for node in find_children("*", "MeshInstance3D", true, false):
			node.transparency = 0.72
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shield = MeshInstance3D.new()
	shield.mesh = mesh_for("ball")
	shield.position.y = 1
	shield.scale = Vector3(3.6, 3.6, 3.9)
	shield.material_override = material("69dcc1")
	shield.transparency = 0.78
	shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shield.visible = false
	add_child(shield)


# Cross sections are (longitudinal position, half width, roof height).
func fairing(sections: Array, paint: String):
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := PackedVector3Array()
	for section in sections:
		var ring := PackedVector3Array()
		for point in [
			Vector2(-0.78, 0),
			Vector2(-1, 0.36),
			Vector2(-0.7, 0.87),
			Vector2(-0.18, 1),
			Vector2(0.18, 1),
			Vector2(0.7, 0.87),
			Vector2(1, 0.36),
			Vector2(0.78, 0)
		]:
			ring.append(Vector3(section.y * point.x, lerpf(0.25, section.z, point.y), section.x))
		if not last.is_empty():
			for i in ring.size():
				var j := (i + 1) % ring.size()
				var tint := DARK if i in [0, 6, 7] else (GOLD if i == 3 else paint)
				surface.set_color(Color(tint))
				surface.set_uv(Vector2(material(tint).roughness, material(tint).metallic))
				for vertex in [last[i], ring[j], ring[i], last[i], last[j], ring[j]]:
					surface.add_vertex(vertex)
		last = ring
	var panel := MeshInstance3D.new()
	surface.generate_normals()
	panel.mesh = surface.commit()
	panel.material_override = finish
	chassis.add_child(panel)


func build_shell(model: int, paint: String):
	var zero := Vector3.ZERO
	var nose: float = MODELS[model].nose_width
	fairing(
		[
			Vector3(-1.61, nose, 0.43),
			Vector3(-1.32, 0.84, 0.61),
			Vector3(-0.75, 0.64, 0.84),
			Vector3(-0.29, 0.94, 0.69),
			Vector3(0.3, 1.05, 0.67),
			Vector3(0.74, 0.78, 0.78),
			Vector3(1.35, 0.85, 0.81)
		],
		paint
	)
	# Layered jade splitter with a bronze lip and swept tips.
	for layer in [
		[0.23, 1.99, 0.17, STEEL],
		[0.275, 1.97, 0.15, GOLD],
		[0.32, 1.91, 0.18, DARK],
		[0.38, 1.85, 0.16, ICE]
	]:
		part(Vector3(0, layer[0], -1.55), Vector3(layer[1], layer[2], 0.58), layer[3], "ball", zero, chassis)
	for side in [-1, 1]:
		var sweep := Vector3(-0.12, -side * 0.35, side * 0.34)
		var tip := Vector3(side * 0.72, 0.34, -1.54)
		part(tip, Vector3(0.63, 0.22, 0.41), GOLD, "ball", sweep, chassis)
		part(tip + Vector3.UP * 0.05, Vector3(0.59, 0.22, 0.39), paint, "ball", sweep, chassis)
		part(tip + Vector3.UP * 0.096, Vector3(0.57, 0.18, 0.36), ICE, "ball", sweep, chassis)
		var ridge := Vector3(side * 0.29, 0.598, -1.14)
		var angle := Vector3(-0.412, side * 0.14, side * 0.14)
		part(ridge, Vector3(0.225, 0.115, 1.19), GOLD, "ball", angle, chassis)
		part(ridge + Vector3.UP * 0.029, Vector3(0.203, 0.102, 1.17), ICE, "ball", angle, chassis)
	# Seat, belt and rear diffuser.
	part(Vector3(0, 0.87, 0.43), Vector3(1.04, 1.02, 0.37), RUBBER, "shell", Vector3(0.26, 0, 0), chassis)
	for i in 5:
		part(
			Vector3((i - 2) * 0.145, 0.29, 1.46),
			Vector3(0.052, 0.22, 0.26),
			STEEL,
			"box",
			Vector3(-0.34, 0, 0),
			chassis
		)
	part(Vector3(0, 0.53, 1.33), Vector3(1.72, 0.57, 0.2), RUBBER, "box", zero, chassis)
	part(Vector3(0, 0.6, 1.45), Vector3(0.64, 0.203, 0.05), paint, "box", zero, chassis)
	for i in 3:
		part(
			Vector3((i - 1) * 0.19, 0.6, 1.49),
			Vector3(0.117, 0.117, 0.032),
			GOLD,
			"box",
			Vector3(0, 0, PI / 4),
			chassis
		)
	var wing_height: float = MODELS[model].wing_height
	for side in [-1, 1]:
		var lamp := Vector3(side * 0.516, 0.473, -1.495)
		var tilt := Vector3(-0.34, -side * 0.14, side * 0.25)
		part(lamp, Vector3(0.52, 0.22, 0.39), GOLD, "ball", tilt, chassis)
		part(lamp + Vector3(0, 0.022, -0.025), Vector3(0.46, 0.185, 0.39), DARK, "ball", tilt, chassis)
		part(lamp + Vector3(0, 0.042, -0.068), Vector3(0.39, 0.143, 0.36), ICE, "ball", tilt, chassis)
		part(Vector3(side * 0.83, 0.245, 0), Vector3(0.69, 0.14, 1.28), DARK, "box", zero, chassis)
		part(Vector3(side * 1.14, 0.34, 0), Vector3(0.086, 0.095, 1.02), WHITE, "box", zero, chassis)
		for i in 3:
			part(
				Vector3(side * 1.14, 0.48, 0.08 + i * 0.116),
				Vector3(0.046, 0.165, 0.06),
				RUBBER,
				"box",
				Vector3(-0.38, 0, 0),
				chassis
			)
		part(
			Vector3(0.55 * side, 0.4, 1.598),
			Vector3(0.395, 0.058, 0.395),
			"f1cf81",
			"wheel",
			Vector3(PI / 2, 0, 0),
			chassis
		)
		part(
			Vector3(0.55 * side, 0.4, 1.655),
			Vector3(0.19, 0.02, 0.19),
			"02081a",
			"wheel",
			Vector3(PI / 2, 0, 0),
			chassis
		)
		part(
			Vector3(side * 0.56, 0.72, 1.49),
			Vector3(0.29, 0.046, 0.018),
			"ffd4a3",
			"box",
			Vector3(0, 0, side * 0.18),
			chassis
		)
		part(Vector3(0.93 * side, 0.47, 0), Vector3(0.49, 0.48, 1.22), paint, "shell", zero, chassis)
		part(
			Vector3(0.56 * side, 0.71, 1.459),
			Vector3(0.38, 0.12, 0.06),
			"bf502e",
			"box",
			Vector3(0, 0, side * 0.18),
			chassis
		)
		part(
			Vector3(0.55 * side, 0.4, 1.45),
			Vector3(0.36, 0.34, 0.36),
			STEEL,
			"wheel",
			Vector3(PI / 2, 0, 0),
			chassis
		)
		part(
			Vector3(0.55 * side, 0.4, 1.63),
			Vector3(0.27, 0.04, 0.27),
			RUBBER,
			"wheel",
			Vector3(PI / 2, 0, 0),
			chassis
		)
		if not assemblies.has("boost"):
			part(
				Vector3(0.55 * side, 0.4, 0.91),
				Vector3(0.33, 1.8, 0.33),
				"48c3ad",
				"cone",
				Vector3(PI / 2, 0, 0),
				fire
			)
			part(
				Vector3(0.55 * side, 0.4, 0.48),
				Vector3(0.36, 0.95, 0.36),
				ICE,
				"cone",
				Vector3(PI / 2, 0, 0),
				fire
			)
		part(
			Vector3(side * 0.58, (0.7 + wing_height) / 2, 1.16),
			Vector3(0.1, wing_height - 0.65, 0.22),
			DARK,
			"box",
			zero,
			chassis
		)
		match model:
			0:
				part(
					Vector3(side * 1.02, wing_height, 1.22),
					Vector3(0.09, 0.33, 0.53),
					DARK,
					"box",
					zero,
					chassis
				)
			1:
				part(
					Vector3(side * 0.89, 0.83, 0.79),
					Vector3(0.46, 0.46, 1.25),
					paint,
					"wheel",
					Vector3(PI / 2, 0, 0),
					chassis
				)
				part(
					Vector3(side * 0.89, 0.83, 1.43),
					Vector3(0.33, 0.05, 0.33),
					GOLD,
					"wheel",
					Vector3(PI / 2, 0, 0),
					chassis
				)
				for i in 3:
					part(
						Vector3(side * 1.12, 0.53, 0.22 - i * 0.19),
						Vector3(0.04, 0.25, 0.08),
						DARK,
						"box",
						Vector3(0.4, 0, 0),
						chassis
					)
			2:
				part(
					Vector3(side * 0.75, 1.31, 1.23),
					Vector3(0.89, 0.105, 0.42),
					paint,
					"box",
					Vector3(0, side * -0.35, side * 0.16),
					chassis
				)
				part(
					Vector3(side * 1.09, 1.41, 1.35),
					Vector3(0.075, 0.43, 0.51),
					ICE,
					"box",
					Vector3(0.38, 0, -side * 0.27),
					chassis
				)
				part(
					Vector3(side * 0.8, 0.34, -1.4),
					Vector3(0.8, 0.12, 0.42),
					paint,
					"box",
					Vector3(0, -side * 0.34, 0),
					chassis
				)
	var span: float = [2.1, 1.38, 1.16][model]
	part(Vector3(0, wing_height - 0.075, 1.24), Vector3(span, 0.053, 0.48), RUBBER, "box", zero, chassis)
	for side in [-1, 1]:
		part(
			Vector3(side * span * 0.42, wing_height, 1.216),
			Vector3(0.053, 0.148, 0.42),
			WHITE,
			"box",
			Vector3(0, -side * 0.18, 0),
			chassis
		)
	part(Vector3(0, wing_height, 1.21), Vector3(span, 0.13, 0.4), paint, "box", zero, chassis)
	part(Vector3(0, wing_height + 0.06, 1.225), Vector3(span, 0.043, 0.425), GOLD, "box", zero, chassis)
	var censer := Vector3(0, wing_height, 1.18)
	part(censer + Vector3.UP * 0.25, Vector3(0.66, 0.46, 0.64), paint, "shell", zero, chassis)
	for band in [[0.11, 0.51, 0.07], [0.18, 0.66, 0.03], [0.37, 0.62, 0.035], [0.43, 0.69, 0.066]]:
		part(censer + Vector3.UP * band[0], Vector3(band[1], band[2], band[1]), GOLD, "wheel", zero, chassis)
	part(censer + Vector3.UP * 0.46, Vector3(0.56, 0.04, 0.56), DARK, "wheel", zero, chassis)
	part(censer + Vector3.UP * 0.49, Vector3(0.42, 0.26, 0.42), ICE, "ball", zero, chassis)
	for i in 8:
		var angle := TAU * i / 8
		var clasp := censer + Vector3(0, 0.27, 0.32).rotated(Vector3.UP, angle)
		part(clasp, Vector3(0.14, 0.14, 0.04), GOLD, "box", Vector3(0, angle, PI / 4), chassis)
	for side in [-1, 1]:
		for i in 3:
			var offset := Vector3(side * (0.39 + i * 0.159), wing_height + 0.21, 1.2)
			var tilt := Vector3(0.52, 0, -side * (0.44 + i * 0.24))
			var axis := Basis.from_euler(tilt).y
			part(offset, Vector3(0.105, 0.43, 0.105), STEEL, "wheel", tilt, chassis)
			part(offset + axis * 0.16, Vector3(0.23, 0.074, 0.14), GOLD, "wheel", tilt, chassis)
			part(offset + axis * 0.22, Vector3(0.185, 0.07, 0.114), DARK, "wheel", tilt, chassis)
			part(offset + axis * 0.52, Vector3(0.17, 0.63, 0.09), ICE, "cone", tilt, chassis)
			part(offset + axis * 0.44, Vector3(0.044, 0.48, 0.11), GOLD, "cone", tilt, chassis)
		for i in 4:
			part(
				Vector3(side * 1.166, 0.49, 0.32 - i * 0.21),
				Vector3(0.04, 0.122, 0.122),
				GOLD,
				"box",
				Vector3(PI / 4, 0, 0),
				chassis
			)
	var slope := atan2(0.23, 0.57)
	var seat := Vector3(0, 0.735, -1.035)
	var normal := Vector3.UP.rotated(Vector3.RIGHT, -slope)
	part(seat, Vector3(0.49, 0.06, 0.49), GOLD, "wheel", Vector3(-slope, 0, 0), chassis)
	part(seat + normal * 0.033, Vector3(0.44, 0.018, 0.44), DARK, "wheel", Vector3(-slope, 0, 0), chassis)
	var crest := Sprite3D.new()
	crest.texture = preload("res://assets/branding/icon.svg")
	crest.pixel_size = 0.0015
	crest.position = seat + normal * 0.046
	crest.rotation.x = -PI / 2 - slope
	chassis.add_child(crest)


func build_wheel(side: int, axle: int, model: int):
	var hub := Node3D.new()
	var wheel := Node3D.new()
	add_child(hub)
	hub.position = Vector3(side * 0.92, 0.4, axle * 0.94)
	hub.add_child(wheel)
	hubs.append(hub)
	wheels.append(wheel)
	if assemblies.has("tire_%d_%d" % [model, 0 if side < 0 else 1]):
		return
	var axis := Vector3(0, 0, PI / 2)
	for offset in [-0.15, 0.0, 0.15]:
		part(Vector3(offset, 0, 0), Vector3(0.8, 0.143, 0.8), "212738", "groove", axis, wheel)
	part(Vector3.ZERO, Vector3(0.78, 0.472, 0.78), RUBBER, "tread", axis, wheel)
	var tint: String = MODELS[model].hub_color
	for ring in [
		[0.24, 0.702, STEEL],
		[0.251, 0.648, tint],
		[0.263, 0.598, DARK],
		[0.274, 0.342, GOLD],
		[0.288, 0.282, RUBBER],
		[0.303, 0.205, tint],
		[0.316, 0.144, ICE]
	]:
		part(
			Vector3(side * ring[0], 0, 0),
			Vector3(ring[1], 0.022, ring[1]),
			ring[2],
			"wheel" if ring[1] < 0.4 else "tread",
			axis,
			wheel
		)
	# Eight trigrams around the inset hub. Read the three lines from the center outward.
	for i in 8:
		var angle := TAU * i / 8
		var code: int = [7, 3, 5, 1, 0, 4, 2, 6][i]
		for line in 3:
			var solid := (code & (1 << line)) != 0
			for offset in [0.0] if solid else [-0.04, 0.04]:
				var mark := Vector3(side * 0.28, 0.193 + line * 0.039, offset).rotated(Vector3.RIGHT, angle)
				part(
					mark,
					Vector3(0.018, 0.023, 0.134 if solid else 0.054),
					GOLD,
					"box",
					Vector3(angle, 0, 0),
					wheel
				)


func make_shape(kind: String) -> PrimitiveMesh:
	if kind == "jewel":
		var gem := SphereMesh.new()
		gem.radial_segments = 10
		gem.rings = 4
		return gem
	if kind in ["tread", "groove"]:
		var cylinder := CylinderMesh.new()
		cylinder.height = 1
		cylinder.rings = 0
		cylinder.radial_segments = 24
		cylinder.cap_bottom = kind != "groove"
		cylinder.cap_top = kind != "groove"
		return cylinder
	return super.make_shape(kind)


func cloth_material(c: String):
	var key := "silk_" + c
	if not materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(c)
		mat.metallic_specular = 0.14
		mat.roughness = 0.50
		materials[key] = mat
	return materials[key]


func cloth_part(p: Vector3, size: Vector3, c: String, kind := "box", rot := Vector3.ZERO, parent: Node3D = null):
	var node := MeshInstance3D.new()
	node.mesh = mesh_for(kind)
	node.material_override = cloth_material(c)
	node.transform = Transform3D(Basis.from_euler(rot) * Basis.from_scale(size), p)
	parent.add_child(node)


func build_locks(trim: String, hair: String):
	locks.position = Vector3(0, 0.03, 0.17)
	head.add_child(locks)
	var key := "locks_v2_" + trim + hair
	if not assemblies.has(key):
		var strands := SurfaceTool.new()
		strands.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(-4, 5):
			var silk := absi(i) == 4
			var lane := signi(i) * 1.9 if silk else float(i)
			var length := 0.78 if silk else 0.74 - 0.052 * absf(lane)
			strands.set_uv(Vector2(0.50, 0.0) if silk else Vector2(0.39, 0.0))
			strands.set_color(Color(trim if silk else hair))
			for j in 11:
				var t := j * 0.1
				var spread := 0.028 + 0.042 * sin(t * 2.4)
				var depth := 0.18 * t + 0.05 * sin(PI * t) - 0.008 * lane * lane
				var center := Vector3(lane * spread, -length * t, depth + (0.09 if silk else 0.0))
				var width := (0.028 if silk else 0.052) * (1.0 - pow(t, 4))
				var start := ((i + 4) * 11 + j) * 8
				for k in 8:
					var angle := TAU * k / 8
					var thick := 0.16 if silk else 1.25
					strands.set_normal(Vector3(cos(angle), 0, sin(angle) / thick).normalized())
					strands.add_vertex(center + width * Vector3(cos(angle), 0, sin(angle) * thick))
					if j:
						var a := start + k
						var b := start + (k + 1) % 8
						for idx in [a - 8, a, b - 8, b - 8, a, b]:
							strands.add_index(idx)
		strands.set_material(finish)
		assemblies[key] = strands.commit()
	locks.mesh = assemblies[key]


func build_driver(helmet: int, paint: String, driver := 0):
	var zero := Vector3.ZERO
	var d_idx := clampi(driver, 0, DRIVER_HAIR.size() - 1)
	var hair: String = DRIVER_HAIR[d_idx]
	var collar: String = DRIVER_COLLAR[d_idx]
	var gem: String = DRIVER_GEM[d_idx]
	var trim := "66b29b" if helmet == 0 else GOLD
	var skin := "f4c7a1"
	var leather := "4a3225"
	# Seated pelvis, legs toward pedals, tapered waist and forward-leaning torso.
	cloth_part(Vector3(0, 0.72, 0.11), Vector3(0.46, 0.28, 0.36), collar, "shell", Vector3(-0.08, 0, 0), chassis)
	cloth_part(Vector3(0, 0.95, 0.13), Vector3(0.42, 0.36, 0.32), paint, "shell", Vector3(-0.14, 0, 0), chassis)
	cloth_part(Vector3(0, 1.21, 0.09), Vector3(0.56, 0.44, 0.38), paint, "shell", Vector3(-0.18, 0, 0), chassis)
	cloth_part(Vector3(0, 1.35, 0.05), Vector3(0.48, 0.22, 0.33), collar, "shell", Vector3(-0.18, 0, 0), chassis)
	part(Vector3(0, 0.84, 0.13), Vector3(0.45, 0.11, 0.35), leather, "wheel", Vector3(-0.12, 0, 0), chassis)
	part(Vector3(0, 0.85, -0.045), Vector3(0.11, 0.11, 0.04), GOLD, "jewel", zero, chassis)
	part(Vector3(0, 0.85, -0.058), Vector3(0.072, 0.072, 0.03), gem, "jewel", zero, chassis)
	part(Vector3(0, 1.45, 0.04), Vector3(0.16, 0.22, 0.16), skin, "wheel", Vector3(-0.12, 0, 0), chassis)
	for side in [-1, 1]:
		# Seated thighs, knee guards and boots reaching the footwell.
		cloth_part(Vector3(side * 0.16, 0.66, -0.14), Vector3(0.19, 0.18, 0.46), collar, "jewel", Vector3(0.12, side * 0.14, 0), chassis)
		part(Vector3(side * 0.19, 0.58, -0.42), Vector3(0.16, 0.26, 0.17), leather, "wheel", Vector3(0.45, side * 0.08, 0), chassis)
		# Layered cross-collar lapels and sleek shoulder armor.
		part(Vector3(side * 0.075, 1.26, -0.085), Vector3(0.06, 0.34, 0.06), GOLD, "box", Vector3(-0.18, 0, -side * 0.48), chassis)
		cloth_part(Vector3(side * 0.045, 1.26, -0.105), Vector3(0.07, 0.30, 0.055), collar, "box", Vector3(-0.18, 0, -side * 0.48), chassis)
		var shoulder := Vector3(side * 0.27, 1.33, 0.05)
		var slope := Vector3(-0.14, 0, -side * 0.30)
		part(shoulder, Vector3(0.24, 0.12, 0.32), GOLD, "jewel", slope, chassis)
		part(shoulder + Vector3.UP * 0.026, Vector3(0.20, 0.11, 0.28), DARK, "jewel", slope, chassis)
		part(shoulder + Vector3.UP * 0.044, Vector3(0.16, 0.09, 0.24), gem, "jewel", slope, chassis)
	# Heroic 6.5-head proportion sculpted face & jawline.
	chassis.add_child(head)
	head.position = Vector3(0, 1.58, 0.02)
	part(Vector3(0, 0.02, 0), Vector3(0.32, 0.35, 0.34), skin, "shell", zero, head)
	part(Vector3(0, -0.09, -0.025), Vector3(0.22, 0.21, 0.24), skin, "shell", Vector3(0.18, 0, 0), head)
	part(Vector3(0, 0.07, 0.045), Vector3(0.36, 0.34, 0.37), hair, "shell", zero, head)
	build_locks(trim, hair)
	# Topknot and driver-specific hair crown/ornaments.
	part(Vector3(0, 0.27, 0.075), Vector3(0.17, 0.19, 0.17), hair, "shell", zero, head)
	part(Vector3(0, 0.23, 0.075), Vector3(0.185, 0.058, 0.185), trim, "wheel", zero, head)
	part(Vector3(0, 0.21, 0.075), Vector3(0.192, 0.018, 0.192), GOLD, "wheel", zero, head)
	part(Vector3(0, 0.252, 0.075), Vector3(0.195, 0.018, 0.195), GOLD, "wheel", zero, head)
	part(Vector3(0, 0.265, 0.065), Vector3(0.024, 0.44, 0.024), GOLD, "wheel", Vector3(0, 0, -1.41), head)
	part(Vector3(0.20, 0.295, 0.065), Vector3.ONE * 0.075, GOLD, "jewel", zero, head)
	part(Vector3(0.215, 0.298, 0.065), Vector3.ONE * 0.062, gem, "jewel", zero, head)
	part(Vector3(0, 0.238, -0.025), Vector3(0.09, 0.088, 0.045), GOLD, "jewel", zero, head)
	part(Vector3(0, 0.238, -0.036), Vector3(0.062, 0.062, 0.04), gem, "jewel", zero, head)
	# Subtle sculpted nose bridge and confident mouth line.
	part(Vector3(0, -0.055, -0.174), Vector3(0.024, 0.058, 0.044), skin, "box", Vector3(-0.22, 0, 0), head)
	part(Vector3(0, -0.105, -0.158), Vector3(0.056, 0.012, 0.016), "a85e4b", "jewel", zero, head)
	for side in [-1, 1]:
		var tilt := Vector3(0, -side * 0.28, side * 0.10)
		var eye := Vector3(side * 0.060, -0.018, -0.154)
		part(eye, Vector3(0.068, 0.030, 0.014), WHITE, "jewel", tilt, head)
		part(eye + Vector3(-side * 0.003, 0, -0.004), Vector3(0.038, 0.032, 0.014), "2e1b12", "jewel", tilt, head)
		part(eye + Vector3(-side * 0.006, 0.004, -0.008), Vector3.ONE * 0.011, WHITE, "jewel", zero, head)
		part(eye + Vector3(0, 0.016, -0.005), Vector3(0.076, 0.010, 0.014), hair, "jewel", Vector3(0, -side * 0.28, side * 0.18), head)
		part(Vector3(side * 0.064, 0.022, -0.158), Vector3(0.088, 0.014, 0.018), hair, "jewel", Vector3(0, -side * 0.28, side * 0.22), head)
		# Ears, cheek-framing hair locks and swept bangs.
		part(Vector3(side * 0.158, -0.035, 0.0), Vector3(0.045, 0.078, 0.048), skin, "jewel", zero, head)
		part(Vector3(side * 0.142, -0.025, -0.078), Vector3(0.048, 0.26, 0.082), hair, "jewel", tilt, head)
		for j in 3:
			var lock := Vector3(side * (0.065 + j * 0.028), 0.148 - j * 0.024, -0.108 + j * 0.015)
			part(lock, Vector3(0.088, 0.22, 0.098), hair, "jewel", Vector3(0.44, 0, side * (0.72 - j * 0.18)), head)
		if helmet:
			part(Vector3(side * 0.088, 0.275, 0.072), Vector3(0.082, 0.24, 0.096), GOLD, "cone", Vector3(0, 0, -side * 0.45), head)
		if d_idx == 2:
			part(Vector3(side * 0.13, 0.12, -0.11), Vector3(0.06, 0.18, 0.04), RED, "cone", Vector3(0.2, 0, -side * 0.55), head)
		elif d_idx == 3:
			part(Vector3(0, 0.07, -0.172), Vector3(0.036, 0.048, 0.016), gem, "jewel", zero, head)
	build_yoke()
	for side in [-1, 1]:
		var upper := MeshInstance3D.new()
		upper.mesh = mesh_for("jewel")
		upper.material_override = cloth_material(paint)
		chassis.add_child(upper)
		arms.append(upper)
		var lower := MeshInstance3D.new()
		lower.mesh = mesh_for("wheel")
		lower.material_override = material(leather)
		chassis.add_child(lower)
		forearms.append(lower)
		var fist := MeshInstance3D.new()
		fist.mesh = mesh_for("jewel")
		fist.material_override = material(leather)
		chassis.add_child(fist)
		gloves.append(fist)
	steer_driver(0)


func build_yoke():
	chassis.add_child(yoke)
	yoke.position = Vector3(0, 1.03, -0.57)
	grip_left.position = Vector3(-0.28, 0, 0)
	grip_right.position = Vector3(0.28, 0, 0)
	yoke.add_child(grip_left)
	yoke.add_child(grip_right)
	if not assemblies.has("steering"):
		var ring := TorusMesh.new()
		ring.inner_radius = 0.24
		ring.outer_radius = 0.32
		ring.rings = 20
		ring.ring_segments = 8
		var rim := MeshInstance3D.new()
		rim.mesh = ring
		rim.rotation.x = PI / 2
		rim.material_override = material(RUBBER)
		yoke.add_child(rim)
		part(Vector3.ZERO, Vector3(0.55, 0.08, 0.08), STEEL, "box", Vector3.ZERO, yoke)
		for side in [-1, 1]:
			part(Vector3(side * 0.28, 0, 0), Vector3(0.24, 0.23, 0.25), "67412d", "jewel", Vector3.ZERO, yoke)
			part(Vector3(side * 0.28, 0, -0.111), Vector3(0.117, 0.117, 0.044), GOLD, "jewel", Vector3.ZERO, yoke)
			part(Vector3(side * 0.28, 0, -0.126), Vector3(0.084, 0.084, 0.043), ICE, "jewel", Vector3.ZERO, yoke)


func steer_driver(turn: float):
	yoke.rotation.z = -turn * 0.64
	if arms.size() < 2:
		return
	for i in 2:
		var side := 2 * i - 1
		var shoulder := Vector3(side * 0.28, 1.30, 0.05)
		var grip := yoke.transform * Vector3(side * 0.28, 0, 0)
		var elbow := (shoulder + grip) * 0.5 + Vector3(side * 0.10, -0.16, 0.08)
		var upper_b := Basis.looking_at(elbow - shoulder) * Basis.from_scale(Vector3(0.17, 0.18, shoulder.distance_to(elbow) + 0.08))
		arms[i].transform = Transform3D(upper_b, (shoulder + elbow) * 0.5)
		var lower_b := Basis.looking_at(grip - elbow) * Basis.from_euler(Vector3(PI / 2, 0, 0)) * Basis.from_scale(Vector3(0.13, elbow.distance_to(grip) + 0.04, 0.13))
		forearms[i].transform = Transform3D(lower_b, (elbow + grip) * 0.5)
		var fist_b := Basis.looking_at(grip - elbow) * Basis.from_scale(Vector3(0.11, 0.10, 0.12))
		gloves[i].transform = Transform3D(fist_b, grip)


static var particle_fx := {}
static var particle_mesh := {}


func particles(origin: Vector3, impact: bool) -> GPUParticles3D:
	var puff := GPUParticles3D.new()
	if not particle_fx.has(impact):
		var fx := ParticleProcessMaterial.new()
		fx.gravity = Vector3(0, -9 if impact else 1.6, 0)
		fx.scale_min = 0.05 if impact else 0.12
		fx.scale_max = 0.12 if impact else 0.46
		fx.direction = Vector3.UP
		fx.spread = 68
		fx.initial_velocity_min = 3 if impact else 0.25
		fx.initial_velocity_max = 6 if impact else 0.9
		var curve := CurveTexture.new()
		curve.curve = Curve.new()
		curve.curve.add_point(Vector2(0, 1))
		curve.curve.add_point(Vector2(1, 0))
		fx.scale_curve = curve
		particle_fx[impact] = fx
		var mesh := make_shape("box" if impact else "ball")
		mesh.material = material(GOLD if impact else "c4e7dc")
		if not impact:
			mesh.radial_segments = 7
			mesh.rings = 3
		particle_mesh[impact] = mesh
	puff.process_material = particle_fx[impact]
	puff.draw_pass_1 = particle_mesh[impact]
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puff.amount = 14 if impact else 22
	puff.lifetime = 0.34
	puff.position = origin
	puff.emitting = false
	puff.one_shot = impact
	puff.explosiveness = 1 if impact else 0
	add_child(puff)
	return puff


func drive(m, dt: float, active: bool, side: float):
	var speed_fx: bool = active and (m.nitro > 0 or m.mini > 0 or m.pad > 0)
	fire.visible = speed_fx
	for puff in smoke:
		puff.emitting = active and m.drift != 0 and not m.airborne
		puff.speed_scale = 1 if active else 0
	sparks.speed_scale = 1 if active else 0
	if not active:
		return
	if m.wall > 0 and not previous_hit:
		sparks.position = Vector3(signf(side) * 1.1, 0.48, 0)
		sparks.restart()
	previous_hit = m.wall > 0
	pose(m.steer, m.speed, m.slip, m.landing, m.nitro > 0, dt)
	if m.wall > 0 or m.speed < 0.0:
		return
	if rig and absf(m.slip) > 0.45 and m.wall > 0:
		rig.trigger_hit()


func pose(steer: float, speed: float, slip: float, landing: float, nitro: bool, dt: float):
	spin = fmod(spin - speed * dt / 0.4, TAU)
	for i in 4:
		wheels[i].rotation.x = spin
	if absf(steer - last_steer) > 0.002:
		last_steer = steer
		hubs[0].rotation.y = -steer * 0.4
		hubs[2].rotation.y = -steer * 0.4
		steer_driver(steer)
	if landing > 0 or last_landing > 0:
		last_landing = landing
		compression = sin(PI * landing / 0.22) * 0.12
		chassis.position.y = -compression
	chassis.rotation.z = steer * 0.055 * speed / 45
	if rig:
		var gl := grip_left.global_position if is_inside_tree() else Vector3.ZERO
		var gr := grip_right.global_position if is_inside_tree() else Vector3.ZERO
		rig.update_pose(steer, speed, slip, nitro, dt, gl, gr)
	head.rotation = Vector3(-compression * 1.4 + (-0.06 if nitro else 0.0), -0.34 * steer + 0.48 * slip, 0.13 * steer)
	var wind := clampf(speed / 50.0, 0, 1)
	var sweep := Vector3(-0.41 - sin(spin) * 0.035, 0, 0.38 * steer - 0.46 * slip)
	locks.rotation = locks.rotation.lerp(sweep * wind, 1.0 - exp(-dt * 8.0))
	if fire.visible:
		fire.scale.z = (1.15 if nitro else 0.63) + 0.1 * sin(spin * 2)
