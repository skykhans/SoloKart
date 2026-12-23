extends "res://src/visual/geometry.gd"

const MODELS = preload("res://src/kart/motor.gd").MODELS
const DriverRig = preload("res://src/kart/driver_rig.gd")
const RUBBER := "101627"
const STEEL := "916135"
const ICE := "97ead3"
static var finish := ShaderMaterial.new()
static var tag_font: Font
var chassis := Node3D.new()
var yoke := Node3D.new()
var grip_left := Marker3D.new()
var grip_right := Marker3D.new()
var rig: DriverRig
var fire := Node3D.new()
var wheels: Array[Node3D] = []
var hubs: Array[Node3D] = []
var smoke := []
var embers := []
var shield: MeshInstance3D
var spin := 0.0
var compression := 0.0
var last_speed := 0.0
enum Impact { NONE, WALL, KART, SLOW, UNSTABLE, LAND }
var previous_hit := Impact.NONE
var low_quality := false
var last_steer := 99.0
var last_landing := -1.0
var name_tag: Label3D
var sparks: GPUParticles3D
static var contact_mesh: PlaneMesh
var proxy: MeshInstance3D
var contact: MeshInstance3D
var casters: Array[Node] = []


func _init(paint: String, model: int, helmet: int, label: String, ghost := false, driver := 0):
	if not finish.shader:
		finish.shader = preload("res://src/visual/jade.gdshader")
	for tint in [GOLD, STEEL, "f1cf81", "c79954", "d6c397"]:
		material(tint).metallic = 0.56
		material(tint).roughness = 0.24
	for tint in [paint, ICE, "66b29b", "91d7bc", "48c3ad"]:
		material(tint).roughness = 0.25
	for tint in [RUBBER, "212738"]:
		material(tint).roughness = 0.91
	add_child(chassis)
	chassis.add_child(fire)
	fire.position.z = 1.61
	fire.visible = false
	build_shell(model, paint)
	build_yoke()
	var scene := load(DriverRig.driver_path(driver)) as PackedScene
	rig = DriverRig.new()
	chassis.add_child(rig)
	rig.setup_from_scene(scene.instantiate(), driver, helmet, paint, ghost)
	combine(chassis, "shell_%d_%s" % [model, paint], [], finish)
	for side in [-1, 1]:
		for axle in [-1, 1]:
			build_wheel(side, axle, model)
		if not ghost:
			var tire := Vector3(side * 0.92, 0.15, 1.04)
			smoke.append(particles(tire, false))
			var streak := particles(tire, true)
			streak.one_shot = false
			streak.explosiveness = 0
			streak.amount = 10
			streak.lifetime = 0.19
			embers.append(streak)
	combine(yoke, "steering", [], finish)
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
		name_tag.pixel_size = 0.006
		name_tag.outline_size = 9
		name_tag.position.y = 2.65
		name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(name_tag)
	var jets: MeshInstance3D = combine(fire, "boost")
	jets.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	casters = find_children("*", "MeshInstance3D", true, false)
	casters.erase(jets)
	if ghost:
		for node in casters:
			node.transparency = 0.72
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		casters.clear()
	shield = MeshInstance3D.new()
	shield.mesh = mesh_for("ball")
	shield.position.y = 1
	shield.scale = Vector3(3.6, 3.6, 3.9)
	shield.material_override = material("69dcc1")
	shield.transparency = 0.78
	shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shield.visible = false
	add_child(shield)


func set_shadows(quality: int):
	if casters.is_empty():
		return
	var mode := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if quality == 2:
		mode = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for node in casters:
		node.cast_shadow = mode
	if proxy:
		proxy.free()
	if contact:
		contact.free()
	if quality == 1:
		if not assemblies.has("kart_shadow"):
			part(Vector3(0, 0.45, 0), Vector3(2.2, 0.6, 3.1), DARK, "box", Vector3.ZERO, self)
			part(Vector3(0, 1.2, 0.18), Vector3(1.1, 1.65, 1.05), DARK, "ball", Vector3.ZERO, self)
		proxy = combine(self, "kart_shadow", [shield])
		proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if quality >= 0:
		if not contact_mesh:
			var fade := GradientTexture2D.new()
			fade.fill = GradientTexture2D.FILL_RADIAL
			fade.fill_from = Vector2(0.5, 0.5)
			fade.fill_to = Vector2(1, 0.5)
			fade.gradient = Gradient.new()
			fade.gradient.colors = PackedColorArray([Color(0, 0, 0, 0.72), Color(0, 0, 0, 0)])
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_texture = fade
			contact_mesh = PlaneMesh.new()
			contact_mesh.size = Vector2(3.2, 4.6)
			contact_mesh.material = mat
		contact = MeshInstance3D.new()
		contact.mesh = contact_mesh
		contact.position.y = 0.055
		contact.transparency = 0.0 if quality == 0 else 0.44
		contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(contact)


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
		# Swept wheel arches, inset intake and a fine gold edge on each side pod.
		var rake := Vector3(-0.09, -side * 0.08, side * 0.18)
		var pod := Vector3(side * 0.91, 0.59, -0.04)
		part(pod, Vector3(0.53, 0.34, 1.37), GOLD, "ball", rake, chassis)
		part(pod + Vector3.UP * 0.035, Vector3(0.50, 0.34, 1.33), paint, "ball", rake, chassis)
		part(pod + Vector3(side * 0.12, 0.15, 0), Vector3(0.14, 0.047, 0.68), DARK, "ball", rake, chassis)
		for axle in [-1, 1]:
			var arch := Vector3(side * 0.90, 0.84, axle * 0.94)
			var lean := Vector3(axle * 0.11, 0, side * 0.08)
			part(arch, Vector3(0.62, 0.09, 0.81), GOLD, "ball", lean, chassis)
			part(arch + Vector3.UP * 0.035, Vector3(0.59, 0.115, 0.78), paint, "ball", lean, chassis)
			part(arch + Vector3.UP * 0.086, Vector3(0.09, 0.023, 0.58), ICE, "ball", lean, chassis)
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
		for i in 6:
			var a := TAU * i / 6
			var vent := Vector3(0.55 * side + 0.113 * sin(a), 0.4 + 0.113 * cos(a), 1.654)
			part(vent, Vector3(0.041, 0.036, 0.018), ICE, "box", Vector3(0, 0, -a), chassis)
		if not assemblies.has("boost"):
			part(
				Vector3(0.55 * side, 0.4, 1.0),
				Vector3(0.36, 2.0, 0.36),
				ICE,
				"jet",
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
	crest.texture = preload("res://assets/branding/icon.png")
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
	var spokes: int = [10, 6, 8][model]
	for i in spokes:
		var angle := TAU * i / spokes
		var spoke := Vector3(side * 0.28, 0.232, 0).rotated(Vector3.RIGHT, angle)
		part(spoke, Vector3(0.032, 0.155, 0.045), GOLD, "box", Vector3(angle + side * 0.26, 0, 0), wheel)
		var bolt := Vector3(side * 0.296, 0.141, 0).rotated(Vector3.RIGHT, angle)
		part(bolt, Vector3.ONE * 0.035, ICE, "box", Vector3(angle, 0, 0), wheel)


func make_shape(kind: String) -> PrimitiveMesh:
	if kind == "jet":
		var jet := CylinderMesh.new()
		jet.height = 1
		jet.top_radius = 0.01
		jet.radial_segments = 12
		jet.rings = 20
		return jet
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


func build_yoke():
	chassis.add_child(yoke)
	yoke.position = Vector3(0, 1.05, -0.46)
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


static var particle_fx := {}
static var particle_mesh := {}


static var flames := {}


func set_flame(style: int):
	if not flames.has(style):
		var coat := ShaderMaterial.new()
		coat.shader = preload("res://src/visual/flame.gdshader")
		coat.set_shader_parameter("style", style)
		coat.set_shader_parameter("tint", Color(["25e9de", "ff8a1a", "bc63ff"][style]))
		flames[style] = coat
	fire.get_child(0).material_override = flames[style]


func particles(origin: Vector3, impact: bool) -> GPUParticles3D:
	var puff := GPUParticles3D.new()
	if not particle_fx.has(impact):
		var fx := ParticleProcessMaterial.new()
		fx.gravity = Vector3(0, -9 if impact else 1.6, 0)
		fx.scale_min = 0.05 if impact else 0.38
		fx.scale_max = 0.12 if impact else 0.82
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
		var mesh := make_shape("box") if impact else QuadMesh.new()
		if impact:
			mesh.material = material(GOLD)
		else:
			var haze := StandardMaterial3D.new()
			haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			haze.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			var cloud := GradientTexture2D.new()
			cloud.fill = GradientTexture2D.FILL_RADIAL
			cloud.fill_from = Vector2(0.5, 0.5)
			cloud.fill_to = Vector2(1, 0.5)
			cloud.gradient = Gradient.new()
			cloud.gradient.colors = PackedColorArray([Color("e3f3ff9a"), Color("c2def200")])
			haze.albedo_texture = cloud
			mesh.material = haze
		particle_mesh[impact] = mesh
	puff.process_material = particle_fx[impact]
	puff.draw_pass_1 = particle_mesh[impact]
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puff.amount = 20 if impact else 28
	puff.lifetime = 0.34 if impact else 0.45
	puff.position = origin
	puff.emitting = false
	puff.one_shot = impact
	puff.explosiveness = 1 if impact else 0
	add_child(puff)
	return puff


func tire_fx(sliding: bool, charged: bool, active: bool, optimal := false):
	for i in smoke.size():
		smoke[i].emitting = sliding and not low_quality
		embers[i].emitting = sliding and charged and not low_quality
		if embers[i].emitting:
			embers[i].material_override = material("64ffe9" if optimal else "ffba42")
		smoke[i].speed_scale = 1 if active else 0
		embers[i].speed_scale = 1 if active else 0


func drive(m, dt: float, active: bool, side: float, slow := false, unstable := false):
	if contact:
		contact.visible = not m.airborne
	fire.visible = active and (m.nitro > 0 or m.mini > 0 or m.pad > 0)
	tire_fx(active and m.drift != 0 and not m.airborne, m.drift_age >= 0.23, active, m.drift_quality() >= 0.8)
	sparks.speed_scale = 1 if active else 0
	if not active:
		return
	var hit := Impact.NONE
	if unstable:
		hit = Impact.UNSTABLE
	elif slow:
		hit = Impact.SLOW
	elif m.bump > 0:
		hit = Impact.KART
	elif m.wall > 0:
		hit = Impact.WALL
	elif m.landing > 0 and not low_quality:
		hit = Impact.LAND
	if hit != Impact.NONE and hit != previous_hit:
		match hit:
			Impact.KART:
				sparks.position = Vector3(sin(m.bump_angle) * 1.1, 0.54, -cos(m.bump_angle) * 1.55)
				sparks.material_override = material("ff8543")
			Impact.WALL:
				sparks.position = Vector3(signf(side) * 1.1, 0.48, 0)
				sparks.material_override = material(GOLD)
			Impact.LAND:
				sparks.position = Vector3(0, 0.12, 1.1)
				sparks.material_override = material("caeee5")
			Impact.SLOW, Impact.UNSTABLE:
				sparks.position = Vector3.UP * (1.6 if unstable else 0.6)
				sparks.material_override = material("dc81ff" if unstable else "6deaff")
		sparks.draw_pass_1 = mesh_for("ball" if hit == Impact.SLOW else "box")
		sparks.restart()
		if hit != Impact.LAND:
			rig.trigger_hit()
	previous_hit = hit
	pose(m.steer, m.speed, m.slip, m.landing, m.nitro > 0, dt)
	if m.mini and m.spray in [m.Spray.DOUBLE, m.Spray.CHAIN, m.Spray.LAND, m.Spray.DRAG]:
		fire.scale.z += 0.42 * smoothstep(0.0, 0.5, m.mini)


func pose(steer: float, speed: float, slip: float, landing: float, nitro: bool, dt: float):
	spin = fmod(spin - speed * dt / 0.4, TAU)
	for i in 4:
		wheels[i].rotation.x = spin
	if absf(steer - last_steer) > 0.002:
		last_steer = steer
		hubs[0].rotation.y = -steer * 0.4
		hubs[2].rotation.y = -steer * 0.4
		yoke.rotation.z = -steer * 0.64
	if landing > 0 or last_landing > 0:
		last_landing = landing
		compression = sin(PI * landing / 0.22) * (0.12 - 0.055 * sin(TAU * landing / 0.22))
		chassis.position.y = -compression
	var acceleration := clampf((speed - last_speed) / dt, -35, 35) if dt > 0 else 0.0
	last_speed = speed
	var settle := 1.0 - exp(-dt * 13.0) if dt > 0 else 1.0
	chassis.rotation.x = lerpf(chassis.rotation.x, acceleration * 0.0014, settle)
	chassis.rotation.z = lerpf(chassis.rotation.z, (steer * 0.045 + slip * 0.064) * speed / 45, settle)
	var gl := grip_left.global_position if is_inside_tree() else Vector3.ZERO
	var gr := grip_right.global_position if is_inside_tree() else Vector3.ZERO
	rig.update_pose(steer, speed, slip, nitro, dt, gl, gr)
	if fire.visible:
		fire.scale.z = (1.15 if nitro else 0.63) + 0.1 * sin(spin * 2)
