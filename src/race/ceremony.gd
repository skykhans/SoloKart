extends Node3D

const DURATION := 5.5
var elapsed := 0.0
var places := []
var entries := []
var title := ""
var faces := {}


func build(game, client = null):
	var race = client.race if client else game.race
	var final: bool = race.mode == race.CUP and game.cfg.route == 2
	title = "巡回杯 · 总积分" if final else race.track.title() + " · 本站前三"
	for i in mini(3, race.order.size()):
		if client:
			var result = client.results[i]
			if not result[1]:
				break
			var slot: int = client.users.find(result[0])
			places.append({"rank": i + 1, "label": client.labels[slot], "id": slot})
			continue
		var id: int = game.profile.cup_table[i].id if final else race.order[i].id
		var rank: int = game.profile.cup_table[i].rank if final else i + 1
		if rank == 0 or (not final and not race.order[i].finish):
			break
		var label: String = game.cfg.nickname if id == 0 and game.cfg.nickname else race.NAMES[id]
		places.append({"rank": rank, "label": label, "id": id})
	if not places:
		return
	var world = game.world
	world.add_child(self)
	position = Vector3(0, 52, 0)
	for kart in world.karts:
		kart.visible = false
	for i in places.size():
		var place = places[i]
		var podium := Node3D.new()
		add_child(podium)
		podium.position.x = [0.0, -4.8, 4.8][i]
		var h: float = 2.45 - 0.6 * place.rank
		for layer in [[-0.2, 4.95, 0.3, world.GOLD], [h * 0.5, 4.8, h, "175747"], [h, 4.9, 0.13, world.GOLD], [h + 0.12, 4.7, 0.14, "99d9bd"]]:
			world.part(Vector3.UP * layer[0], Vector3(layer[1], layer[2], layer[1]), layer[3], "wheel", Vector3.ZERO, podium)
		world.combine(podium, "podium_%d" % place.rank)
		var kart = world.karts[place.id]
		entries.append(kart)
		kart.visible = true
		kart.shield.visible = false
		kart.fire.visible = false
		kart.tire_fx(false, false, true)
		if kart.name_tag:
			kart.name_tag.hide()
		kart.position = position + podium.position + Vector3.UP * (h + 0.2)
		kart.rotation = Vector3(0, PI + signf(podium.position.x) * 0.32, 0)
		kart.pose(0, 0, 0, 0, false, 0)
		kart.rig.anim_tree.active = false
		kart.rig.anim_player.play("celebrate" if place.rank == 1 else "idle_breath")
		kart.rig.anim_player.advance(0)
		kart.rig.anim_player.pause()
		for mesh in kart.rig.head_meshes:
			var skin = mesh.get_surface_override_material(0)
			if skin:
				faces[mesh] = skin
				var smile := ShaderMaterial.new()
				smile.shader = preload("res://src/visual/smile.gdshader")
				smile.set_shader_parameter("skin", skin.albedo_texture)
				mesh.set_surface_override_material(0, smile)


func celebrate(kart, rank: int):
	var t := elapsed - 0.14 * (rank - 1)
	var lift := smoothstep(0.0, 0.52, t)
	var wave := sin(t * 7.0)
	var rig = kart.rig
	var right := Vector3(0.45 + wave * 0.11, 1.83, -0.23)
	var left := Vector3(-0.46, 1.78 + wave * 0.07, -0.23)
	var hand: Vector3 = kart.grip_right.global_position.lerp(rig.to_global(right), lift)
	var other: Vector3 = kart.grip_left.global_position
	if rank == 1:
		other = other.lerp(rig.to_global(left), lift)
	rig.solve_grips(other, hand)
	for mesh in rig.head_meshes:
		mesh.set_blend_shape_value(0, lift * (0.28 + 0.12 * wave))
		if faces.has(mesh):
			mesh.get_surface_override_material(0).set_shader_parameter("joy", lift * (1.0 if rank == 1 else 0.72))


func frame(camera: Camera3D, dt: float):
	elapsed += dt
	entries[0].chassis.rotation.y = sin(elapsed * 4.0) * 0.09
	for i in entries.size():
		celebrate(entries[i], places[i].rank)
	var wide := smoothstep(1.35, 2.8, elapsed)
	var focus: Vector3 = entries[0].position + Vector3.UP * 1.53
	camera.fov = 40
	camera.position = (focus + Vector3(0.10, 0.22, 2.15)).lerp(
		position + Vector3(1.6 * cos(elapsed * 0.56), 5.9, 14.5), wide
	)
	camera.look_at(focus.lerp(position + Vector3.UP * 2.15, wide))


func dismiss():
	for mesh in faces:
		mesh.set_surface_override_material(0, faces[mesh])
	for kart in entries:
		for mesh in kart.rig.head_meshes:
			mesh.set_blend_shape_value(0, 0)
		kart.chassis.rotation.y = 0
		kart.rig.anim_player.stop()
		kart.rig.anim_tree.active = true
		kart.pose(0, 0, 0, 0, false, 0)
		if kart.name_tag:
			kart.name_tag.show()
