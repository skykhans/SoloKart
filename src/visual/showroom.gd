extends "res://src/visual/geometry.gd"

const CENTER := Vector3(0, 100, 9)
const RIDER := Vector3(-1.18, 0, -0.82)
var backdrop := Environment.new()
var stone := ShaderMaterial.new()
var petals := MultiMeshInstance3D.new()
var pulse := 0.0


func _init():
	position = CENTER
	var horizon := MeshInstance3D.new()
	horizon.mesh = QuadMesh.new()
	horizon.extra_cull_margin = 8
	horizon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sky := ShaderMaterial.new()
	sky.shader = preload("res://src/visual/palace.gdshader")
	sky.set_shader_parameter("panorama", preload("res://assets/world/palace.png"))
	horizon.material_override = sky
	add_child(horizon)
	backdrop.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	backdrop.ambient_light_color = Color("ffece0")
	backdrop.ambient_light_energy = 0.57
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-48, -38, 0)
	key.light_color = Color("fffaf3")
	key.light_energy = 0.39
	add_child(key)
	var disk := CylinderMesh.new()
	disk.radial_segments = 96
	disk.top_radius = 2.75
	disk.bottom_radius = 2.62
	disk.height = 0.18
	var platform := MeshInstance3D.new()
	platform.mesh = disk
	platform.position.y = -0.09
	stone.shader = preload("res://src/visual/terrace.gdshader")
	platform.material_override = stone
	add_child(platform)
	var lamps := MultiMesh.new()
	lamps.transform_format = MultiMesh.TRANSFORM_3D
	lamps.mesh = workshop("lantern")
	lamps.instance_count = 9
	for i in lamps.instance_count:
		var a := TAU * i / lamps.instance_count
		lamps.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(sin(a), 0, cos(a)) * 3.65))
	var lanterns := MultiMeshInstance3D.new()
	lanterns.multimesh = lamps
	var silk := StandardMaterial3D.new()
	silk.vertex_color_use_as_albedo = true
	silk.vertex_color_is_srgb = true
	lanterns.material_override = silk
	add_child(lanterns)
	var flakes := MultiMesh.new()
	flakes.transform_format = MultiMesh.TRANSFORM_3D
	flakes.mesh = QuadMesh.new()
	flakes.instance_count = 112
	for i in flakes.instance_count:
		flakes.set_instance_transform(i, Transform3D.IDENTITY)
	petals.multimesh = flakes
	var drift := ShaderMaterial.new()
	drift.shader = preload("res://src/visual/petals.gdshader")
	petals.material_override = drift
	petals.custom_aabb = AABB(Vector3(-4,-1,-4), Vector3(8,5,8))
	petals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(petals)
	hide()


func frame(dt: float, standing: bool, quality: int, effects: bool):
	pulse = minf(1.0, pulse + dt * 1.5)
	stone.set_shader_parameter("pulse", pulse)
	stone.set_shader_parameter("standing", standing)
	petals.visible = effects
	petals.multimesh.visible_instance_count = [40, 78, 112][quality]
	petals.material_override.set_shader_parameter("pulse", pulse)
