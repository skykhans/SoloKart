extends "res://src/visual/geometry.gd"

var fire := Node3D.new()
var smoke := []
var shield: MeshInstance3D


func _init(paint: String, model: int, helmet: int, label: String, ghost := false):
	add_child(fire)
	fire.visible = false
	var zero := Vector3.ZERO
	part(Vector3(0, 0.42, 0), Vector3(1.85, 0.39, 2.65), DARK, "box", zero, self)
	part(Vector3(0, 0.68, 0), Vector3(1.75, 0.68, 2.92), paint, "ball", zero, self)
	part(Vector3(0, 0.66, 1.19), Vector3(1.59, 0.44, 0.49), paint, "box", zero, self)
	part(Vector3(0, 0.69, 1.45), Vector3(0.66, 0.25, 0.06), GOLD, "box", zero, self)
	part(Vector3(0, 1.19 + 0.1 * model, 1.23), Vector3(2.22, 0.12, 0.43), paint, "box", zero, self)
	part(Vector3(0, 1.21 + 0.1 * model, 1.24), Vector3(0.33, 0.12, 0.44), WHITE, "box", zero, self)
	for side in [-1, 1]:
		for end in [-1, 1]:
			part(
				Vector3(side * 0.92, 0.4, end * 0.91),
				Vector3(0.81, 0.5, 0.81),
				"101524",
				"wheel",
				Vector3(0, 0, PI / 2),
				self
			)
			part(
				Vector3(side * 1.18, 0.4, end * 0.91),
				Vector3(0.47, 0.04, 0.47),
				GOLD,
				"wheel",
				Vector3(0, 0, PI / 2),
				self
			)
		part(Vector3(side * 0.95, 0.53, 0), Vector3(0.45, 0.4, 1.18), paint, "box", zero, self)
		part(Vector3(side * 0.59, 0.97, 1.2), Vector3(0.12, 0.5 + 0.2 * model, 0.18), DARK, "box", zero, self)
		part(
			Vector3(side * 1.08, 1.2 + 0.1 * model, 1.23), Vector3(0.08, 0.32, 0.55), DARK, "box", zero, self
		)
		part(Vector3(side * 0.56, 0.71, 1.45), Vector3(0.33, 0.13, 0.07), "ff7851", "box", zero, self)
		part(
			Vector3(side * 0.51, 0.4, 1.43),
			Vector3(0.31, 0.35, 0.31),
			"697496",
			"wheel",
			Vector3(PI / 2, 0, 0),
			self
		)
		part(
			Vector3(side * 0.51, 0.4, 1.62),
			Vector3(0.24, 0.04, 0.24),
			DARK,
			"wheel",
			Vector3(PI / 2, 0, 0),
			self
		)
		part(
			Vector3(side * 0.51, 0.4, 2.44),
			Vector3(0.33, 1.8, 0.33),
			"00caff",
			"cone",
			Vector3(PI / 2, 0, 0),
			fire
		)
		part(
			Vector3(side * 0.51, 0.4, 2),
			Vector3(0.36, 0.95, 0.36),
			"bfffff",
			"cone",
			Vector3(PI / 2, 0, 0),
			fire
		)
		if ghost:
			continue
		var puff := GPUParticles3D.new()
		var fx := ParticleProcessMaterial.new()
		fx.gravity = Vector3(0, 1.6, 0)
		fx.scale_min = 0.16
		fx.scale_max = 0.56
		var curve := CurveTexture.new()
		curve.curve = Curve.new()
		curve.curve.add_point(Vector2(0, 1))
		curve.curve.add_point(Vector2(1, 0))
		fx.scale_curve = curve
		puff.process_material = fx
		puff.draw_pass_1 = mesh_for("ball")
		puff.draw_pass_1.material = material("dce9fa")
		puff.amount = 36
		puff.lifetime = 0.44
		puff.position = Vector3(side * 0.92, 0.2, 1)
		puff.emitting = false
		add_child(puff)
		smoke.append(puff)
	part(Vector3(0, 1, 0.12), Vector3(0.95, 1, 0.72), DARK, "ball", zero, self)
	part(
		Vector3(0, 1.68, 0.02), Vector3(1.24, 1.21, 1.26), WHITE if helmet == 0 else GOLD, "ball", zero, self
	)
	part(Vector3(0, 1.68, 0.02), Vector3(0.43, 1.24, 1.3), paint, "ball", zero, self)
	part(Vector3(0, 1.58, -0.19), Vector3(1.3, 0.78, 1.12), "102949", "ball", zero, self)
	part(Vector3(0, 1.65, 0.64), Vector3(0.45, 0.2, 0.06), DARK, "box", zero, self)
	if label:
		var tag := Label3D.new()
		tag.text = label
		var font := SystemFont.new()
		font.font_names = ["Microsoft YaHei UI"]
		tag.font = font
		tag.font_size = 36
		tag.pixel_size = 0.018
		tag.outline_size = 11
		tag.position.y = 2.94
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.visibility_range_end = 42
		add_child(tag)
	if ghost:
		for node in get_children():
			if node is MeshInstance3D:
				node.transparency = 0.68
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shield = MeshInstance3D.new()
	shield.mesh = mesh_for("ball")
	shield.position.y = 1
	shield.scale = Vector3(3.6, 3.6, 3.6)
	shield.material_override = material("00ffff")
	shield.transparency = 0.72
	shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shield.visible = false
	add_child(shield)
