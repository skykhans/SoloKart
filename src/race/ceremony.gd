extends Node3D

const DURATION := 5.5
var elapsed := 0.0
var places := []
var entries := []
var title := ""


func build(game):
	var race = game.race
	var final: bool = race.mode == race.CUP and game.cfg.route == 2
	title = "巡回杯 · 总积分" if final else race.track.title() + " · 本站前三"
	for i in mini(3, race.order.size()):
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
		for puff in kart.smoke:
			puff.emitting = false
		if kart.name_tag:
			kart.name_tag.hide()
		kart.position = position + podium.position + Vector3.UP * (h + 0.2)
		kart.rotation = Vector3(0, PI + signf(podium.position.x) * 0.32, 0)
		kart.pose(0, 0, 0, 0, false, 0)
		kart.rig.anim_tree.active = false
		kart.rig.anim_player.play("celebrate" if place.rank == 1 else "idle_breath")


func frame(camera: Camera3D, dt: float):
	elapsed += dt
	camera.fov = 40
	camera.position = position + Vector3(1.6 * cos(elapsed * 0.56), 5.9, 14.5 + 1.5 * exp(-elapsed))
	camera.look_at(position + Vector3.UP * 2.15)


func dismiss():
	for kart in entries:
		kart.rig.anim_player.stop()
		kart.rig.anim_tree.active = true
		if kart.name_tag:
			kart.name_tag.show()
