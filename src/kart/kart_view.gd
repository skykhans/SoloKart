extends "res://src/visual/geometry.gd"

const Motor = preload("res://src/kart/motor.gd")
const MODELS = Motor.MODELS
const DriverRig = preload("res://src/kart/driver_rig.gd")
const ICE := "97ead3"
static var finish := ShaderMaterial.new()
static var tag_font: Font
var chassis := Node3D.new()
var aero := MeshInstance3D.new()
var tail := StandardMaterial3D.new()
var yoke := MeshInstance3D.new()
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
var droop := 0.0
var last_speed := 0.0
enum Impact { NONE, WALL, KART, SLOW, UNSTABLE }
var previous_hit := Impact.NONE
var low_quality := false
var last_steer := 99.0
var last_landing := -1.0
var name_tag: Label3D
var sparks: GPUParticles3D
var touchdown: GPUParticles3D
static var contact_mesh: PlaneMesh
var proxy: MeshInstance3D
var contact: MeshInstance3D
var casters: Array[Node] = []


func _init(paint: String, model: int, helmet: int, label: String, ghost := false, driver := 0):
	scale = Vector3.ONE * Motor.KART_SCALE
	if not finish.shader:
		finish.shader = preload("res://src/visual/jade.gdshader")
		finish.set_shader_parameter("mountains", preload("res://assets/world/clouds.png"))
	add_child(chassis)
	chassis.add_child(fire)
	fire.position.z = 1.61
	fire.visible = false
	build_shell(model, paint)
	build_aero(model, paint)
	build_yoke()
	var scene := load(DriverRig.driver_path(driver)) as PackedScene
	rig = DriverRig.new()
	chassis.add_child(rig)
	rig.setup_from_scene(scene.instantiate(), driver, helmet, paint, ghost)
	for side in [-1, 1]:
		for axle in [-1, 1]:
			build_wheel(side, axle, model)
		if not ghost:
			var tire := Vector3(side * 0.92, 0.15, 1.04)
			smoke.append(particles(tire, false))
			var streak := particles(tire, true)
			if not streak_fx:
				streak_fx = particle_fx[true].duplicate()
				streak_fx.particle_flag_align_y = true
				streak_fx.direction = Vector3(0, 0.55, 1).normalized()
				streak_fx.spread = 48
				streak_mesh = BoxMesh.new()
				streak_mesh.size = Vector3(0.45, 3.7, 0.45)
			streak.process_material = streak_fx
			streak.draw_pass_1 = streak_mesh
			streak.one_shot = false
			streak.explosiveness = 0
			streak.amount = 18
			streak.lifetime = 0.19
			embers.append(streak)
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
		name_tag.scale = Vector3.ONE / Motor.KART_SCALE
		name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(name_tag)
	if not assemblies.has("boost"):
		for side in [-1, 1]:
			part(Vector3(0.55 * side, 0.4, 1.0), Vector3(0.36, 2.0, 0.36), ICE, "jet", Vector3(PI / 2, 0, 0), fire)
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


static func contact_texture() -> ImageTexture:
	var image := Image.create(96, 128, false, Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			var p := (Vector2(x + 0.5, y + 0.5) / Vector2(image.get_size()) - Vector2.ONE * 0.5).abs() * contact_mesh.size
			var body := 1.0 - smoothstep(0.36, 1.0, (p / Vector2(1.46, 2.12)).length())
			var tire := 1.0 - smoothstep(0.28, 1.0, ((p - Vector2(0.92, 0.94)) / Vector2(0.44, 0.52)).length())
			image.set_pixel(x, y, Color(0.025, 0.03, 0.06, maxf(body * 0.71, tire * 0.94)))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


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
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			contact_mesh = PlaneMesh.new()
			contact_mesh.size = Vector2(3.2, 4.6)
			mat.albedo_texture = contact_texture()
			contact_mesh.material = mat
		contact = MeshInstance3D.new()
		contact.mesh = contact_mesh
		contact.position.y = 0.055
		contact.transparency = 0.0 if quality == 0 else 0.26
		contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(contact)


# Pigment's white panels take the selected livery. All drivers share the same mesh per finish.
func painted_mesh(source: String, key: String, paint: String) -> ArrayMesh:
	if not assemblies.has(key):
		var data := workshop(source).surface_get_arrays(0)
		var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
		var lacquer := Color(paint)
		for i in colors.size():
			if colors[i] == Color.WHITE:
				colors[i] = lacquer
		data[Mesh.ARRAY_COLOR] = colors
		var body := ArrayMesh.new()
		body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		body.surface_set_material(0, finish)
		assemblies[key] = body
	return assemblies[key]


func build_shell(model: int, paint: String):
	var shell := MeshInstance3D.new()
	shell.mesh = painted_mesh("body%d" % model, "shell_%d_%s" % [model, paint], paint)
	chassis.add_child(shell)
	var slope := atan2(0.23, 0.57)
	var seat := Vector3(0, 0.735, -1.035)
	var normal := Vector3.UP.rotated(Vector3.RIGHT, -slope)
	var crest := Sprite3D.new()
	crest.texture = preload("res://assets/branding/icon.png")
	crest.pixel_size = 0.0015
	crest.position = seat + normal * 0.046
	crest.rotation.x = -PI / 2 - slope
	chassis.add_child(crest)


func build_aero(model: int, paint: String):
	aero.mesh = painted_mesh("wing%d" % model, "wing_%d_%s" % [model, paint], paint)
	aero.position = Vector3(0, MODELS[model].wing_height, 1.21)
	chassis.add_child(aero)
	var lights := MeshInstance3D.new()
	lights.mesh = workshop("stop%d" % model)
	tail.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tail.albedo_color = Color("c52c31")
	lights.material_override = tail
	aero.add_child(lights)


func build_wheel(side: int, axle: int, model: int):
	var hub := Node3D.new()
	var wheel := MeshInstance3D.new()
	wheel.mesh = workshop("wheel%d_%d" % [model, 0 if side < 0 else 1])
	wheel.material_override = finish
	add_child(hub)
	hub.position = Vector3(side * 0.92, 0.4, axle * 0.94)
	hub.add_child(wheel)
	hubs.append(hub)
	wheels.append(wheel)


func make_shape(kind: String) -> PrimitiveMesh:
	if kind == "jet":
		var jet := CylinderMesh.new()
		jet.height = 1
		jet.top_radius = 0.01
		jet.radial_segments = 12
		jet.rings = 20
		return jet
	return super.make_shape(kind)


func build_yoke():
	chassis.add_child(yoke)
	yoke.position = Vector3(0, 1.05, -0.46)
	grip_left.position = Vector3(-0.28, 0, 0)
	grip_right.position = Vector3(0.28, 0, 0)
	yoke.add_child(grip_left)
	yoke.add_child(grip_right)
	yoke.mesh = workshop("steering")
	yoke.material_override = finish


static var particle_fx := {}
static var particle_mesh := {}
static var spray_fx := {}
static var spray_mesh := {}
static var streak_fx: ParticleProcessMaterial
static var streak_mesh: BoxMesh
static var spark_colors := {}
static var dust_fx: ParticleProcessMaterial
static var dust_mesh: QuadMesh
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
	puff.visibility_aabb = AABB(Vector3(-5, -3, -5), Vector3(10, 8, 25))
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puff.amount = 20 if impact else 28
	puff.fixed_fps = 60
	puff.lifetime = 0.34 if impact else 0.45
	puff.position = origin
	puff.emitting = false
	puff.one_shot = impact
	puff.explosiveness = 1 if impact else 0
	add_child(puff)
	return puff


func land(coverage: float, snow: bool):
	if low_quality:
		return
	if not dust_fx:
		dust_fx = particle_fx[false].duplicate()
		dust_fx.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		dust_fx.emission_ring_axis = Vector3.UP
		dust_fx.emission_ring_radius = 1.14
		dust_fx.emission_ring_inner_radius = 0.86
		dust_fx.emission_ring_height = 0.08
		dust_fx.radial_velocity_min = 2.5
		dust_fx.radial_velocity_max = 5.0
		dust_fx.spread = 85
		dust_fx.initial_velocity_min = 1.8
		dust_fx.initial_velocity_max = 4.2
		dust_fx.gravity = Vector3(0, -4, 0)
		dust_fx.scale_min = 0.8
		dust_fx.scale_max = 1.5
		dust_mesh = particle_mesh[false].duplicate()
		dust_mesh.size = Vector2(1.5, 0.7)
		dust_mesh.material = dust_mesh.material.duplicate()
		dust_mesh.material.albedo_color = Color("ffcd93")
	if not touchdown:
		touchdown = particles(Vector3(0, 0.14, 0.2), false)
		touchdown.one_shot = true
		touchdown.explosiveness = 1.0
		touchdown.process_material = dust_fx
	touchdown.draw_pass_1 = particle_mesh[false] if snow or coverage > 0.05 else dust_mesh
	touchdown.restart()


func tire_fx(sliding: bool, charged: bool, active: bool, optimal := false, spray := 0.0, snow := false):
	# Reuse both rear emitters. Shared rain and snow materials never mutate the dry smoke.
	if touchdown:
		touchdown.speed_scale = 1 if active else 0
	var mist := not low_quality and spray > 0.05
	if mist and not spray_fx.has(snow):
		var fx: ParticleProcessMaterial = particle_fx[false].duplicate()
		fx.direction = Vector3(0, 0.84, 1).normalized()
		fx.spread = 56
		fx.initial_velocity_min = 1.5
		fx.initial_velocity_max = 4.0 if snow else 6.0
		fx.gravity = Vector3(0, -3 if snow else -9, 0)
		fx.scale_min = 0.27 if snow else 0.18
		fx.scale_max = 0.68 if snow else 0.52
		spray_fx[snow] = fx
		var spray_particle: QuadMesh = particle_mesh[false].duplicate()
		spray_particle.size = Vector2(0.23, 0.21) if snow else Vector2(0.10, 0.52)
		var coat: StandardMaterial3D = spray_particle.material.duplicate()
		var drop: GradientTexture2D = coat.albedo_texture.duplicate()
		drop.gradient = Gradient.new()
		drop.gradient.colors = PackedColorArray([Color.WHITE, Color("e9faffef" if snow else "b6eeffd4"), Color("c2def200")])
		drop.gradient.offsets = PackedFloat32Array([0.0, 0.37, 1.0])
		coat.albedo_texture = drop
		fx.angle_min = -50
		fx.angle_max = 50
		spray_particle.material = coat
		spray_mesh[snow] = spray_particle
	for i in smoke.size():
		var material_fx: ParticleProcessMaterial = spray_fx[snow] if mist else particle_fx[false]
		if smoke[i].process_material != material_fx:
			smoke[i].process_material = material_fx
			smoke[i].draw_passes = 2 if mist else 1
			if mist:
				smoke[i].draw_pass_2 = spray_mesh[snow]
		if sliding or mist:
			smoke[i].amount_ratio = 1.0 if sliding else spray
		smoke[i].emitting = (sliding or mist) and not low_quality
		embers[i].emitting = sliding and charged and not low_quality
		if embers[i].emitting:
			embers[i].amount_ratio = 1.0 if optimal else 0.52
			if not spark_colors.has(optimal):
				var glow := StandardMaterial3D.new()
				glow.albedo_color = Color("64ffe9" if optimal else "ffba42")
				glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				spark_colors[optimal] = glow
			embers[i].material_override = spark_colors[optimal]
		smoke[i].speed_scale = 1 if active else 0
		embers[i].speed_scale = 1 if active else 0


func drive(m, dt: float, active: bool, side: float, slow := false, unstable := false, coverage := 0.0, snow := false):
	if contact:
		contact.visible = not m.airborne
	fire.visible = active and (m.nitro > 0 or m.mini > 0 or m.pad > 0)
	var grounded: bool = active and not m.airborne
	var spray := coverage * smoothstep(12, 50, m.speed) if grounded else 0.0
	tire_fx(grounded and m.drift != 0, m.drift_age >= 0.23, active, m.drift_quality() >= 0.8, spray, snow)
	sparks.speed_scale = 1 if active else 0
	if not active:
		return
	if m.landing > 0 and last_landing <= 0:
		land(coverage, snow)
	var hit := Impact.NONE
	if unstable:
		hit = Impact.UNSTABLE
	elif slow:
		hit = Impact.SLOW
	elif m.bump > 0:
		hit = Impact.KART
	elif m.wall > 0:
		hit = Impact.WALL
	if hit != Impact.NONE and hit != previous_hit:
		match hit:
			Impact.KART:
				sparks.position = Vector3(sin(m.bump_angle) * 1.1, 0.54, -cos(m.bump_angle) * 1.55)
				sparks.material_override = material("ff8543")
			Impact.WALL:
				sparks.position = Vector3(signf(side) * 1.1, 0.48, 0)
				sparks.material_override = material(GOLD)
			Impact.SLOW, Impact.UNSTABLE:
				sparks.position = Vector3.UP * (1.6 if unstable else 0.6)
				sparks.material_override = material("dc81ff" if unstable else "6deaff")
		sparks.draw_pass_1 = mesh_for("ball" if hit == Impact.SLOW else "box")
		sparks.restart()
		rig.trigger_hit()
	previous_hit = hit
	var impact := Vector2.ZERO
	if m.bump > 0:
		impact = Vector2(sin(m.bump_angle), cos(m.bump_angle)) * (m.bump / 0.16)
	elif m.wall > 0:
		impact.x = signf(side) * (m.wall / 0.18)
	pose(m.steer, m.speed, m.slip, m.landing, m.nitro > 0, dt, impact, m.airborne)
	if m.mini and m.spray in [m.Spray.DOUBLE, m.Spray.CHAIN, m.Spray.LAND, m.Spray.DRAG]:
		fire.scale.z += 0.42 * smoothstep(0.0, 0.5, m.mini)


func pose(steer: float, speed: float, slip: float, landing: float, nitro: bool, dt: float, impact := Vector2.ZERO, airborne := false, display_time := -1.0):
	spin = fmod(spin - speed * dt / (0.4 * Motor.KART_SCALE), TAU)
	if absf(steer - last_steer) > 0.002:
		last_steer = steer
		hubs[0].rotation.y = -steer * 0.4
		hubs[2].rotation.y = -steer * 0.4
		yoke.rotation.z = -steer * 0.64
	if landing > 0 or last_landing > 0:
		last_landing = landing
		var phase := PI * landing / Motor.LAND_WINDOW
		compression = sin(phase) * (0.12 - 0.055 * sin(phase * 2))
		chassis.position.y = -compression
	var acceleration := clampf((speed - last_speed) / dt, -35, 35) if dt > 0 else 0.0
	last_speed = speed
	var settle := 1.0 - exp(-dt * 13.0) if dt > 0 else 1.0
	var braking := clampf(-acceleration / 23.0, 0, 1)
	aero.rotation.x = lerpf(aero.rotation.x, -0.46 * braking + (0.16 if nitro else 0.0), settle)
	tail.albedo_color = Color("4efaff") if nitro or fire.visible else Color("a31d28").lerp(Color(1.65, 0.25, 0.12), braking)
	chassis.rotation.x = lerpf(chassis.rotation.x, acceleration * 0.0014 - impact.y * 0.08, settle)
	var roll := (steer * 0.045 + slip * 0.064) * speed / 45
	chassis.rotation.z = lerpf(chassis.rotation.z, roll + impact.x * 0.14, settle)
	# Keep the contact patch planted as the loaded side compresses.
	droop = lerpf(droop, 0.12, settle) if airborne else 0.0
	for i in 4:
		var hub := hubs[i]
		var load := compression + chassis.rotation.x * hub.position.z - chassis.rotation.z * hub.position.x
		var squash := clampf(load * 0.18, 0, 0.028) if not airborne else 0.0
		hub.position.y = 0.4 - squash - droop
		hub.scale.y = 1.0 - squash / 0.4
		hub.rotation.z = signf(hub.position.x) * (load - droop) * 0.35
		wheels[i].rotation.x = spin
	var gl := grip_left.global_position if is_inside_tree() else Vector3.ZERO
	var gr := grip_right.global_position if is_inside_tree() else Vector3.ZERO
	rig.update_pose(steer, speed, slip, nitro, dt, gl, gr, display_time)
	if fire.visible:
		fire.scale.z = (1.15 if nitro else 0.63) + 0.1 * sin(spin * 2)
