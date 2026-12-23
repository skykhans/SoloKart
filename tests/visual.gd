extends SceneTree

const Circuit = preload("res://src/track/circuit.gd")
const World = preload("res://src/track/world.gd")
const Session = preload("res://src/race/session.gd")
const Motor = preload("res://src/kart/motor.gd")
const DT := 1.0 / 60


func _initialize():
	call_deferred("run")


func run():
	for route in Circuit.NAMES.size():
		var model := route % 3
		var track := Circuit.new(route)
		var world := World.new()
		root.add_child(world)
		world.build(track)
		assert(world.road_mat.get_shader_parameter("route") == route)
		assert(world.env.sky.sky_material.get_shader_parameter("route") == route)
		var peak := 90.0 - route * 72.0 / TAU
		world.weather(peak, 0)
		assert(not world.precipitation)
		assert(world.road_mat.get_shader_parameter("wet") == 0.0 and world.road_mat.get_shader_parameter("snow") == 0.0)
		world.weather(peak, 2)
		assert(world.env.glow_enabled)
		assert(world.road_mat.get_shader_parameter("sky_tint") == world.env.sky.sky_material.get_shader_parameter("tint"))
		assert(world.road_mat.get_shader_parameter("snow" if world.snowy else "wet") > 0.99)
		assert(world.precipitation.visible and world.precipitation.multimesh.visible_instance_count > 1490)
		assert(world.precipitation.material_override.get_shader_parameter("snow") == (route in [2, 5]))
		world.weather(0, 1)
		assert(not world.env.glow_enabled)
		assert((world.env.sky.sky_material.get_shader_parameter("night") > 0.7) == (route == 5))
		assert(not world.precipitation.visible)
		assert(world.batches.is_empty())
		var chunks := 0
		for node in world.get_children():
			if node is MultiMeshInstance3D and (node.material_override == world.scenery or node.multimesh.mesh is ArrayMesh):
				var bounds: AABB = node.multimesh.get_aabb()
				assert(bounds.size.x < 110 and bounds.size.z < 110)
				chunks += 1
		assert(chunks >= ceili(track.length_m / 82))
		for site in track.terrain.towers:
			var center := track.sample_at(site.x, site.y)
			var clearance := INF
			for i in track.points.size():
				var closest := Geometry2D.get_closest_point_to_segment(
					center, track.points[i - 1], track.points[i]
				)
				clearance = minf(clearance, center.distance_to(closest))
			assert(clearance > track.WIDTH + 14.0, "Tower overlaps route %d at %s" % [route, site])
		assert(world.pavilions.rotors.size() == (track.terrain.towers.size() if route == 0 else 0))
		var race := Session.new(track, Session.TRIAL, 3, 0, 1, model, Motor.DEFAULTS)
		for helmet in 2:
			world.prepare_grid(race, [Vector4i(model, 0, helmet, 0)], true)
			assert(world.contacts.is_empty() and world.marks.visible_instance_count == 0)
			var kart = world.karts[0]
			var ghost = world.karts[1]
			world.set_shadows(1)
			assert(world.sun.shadow_enabled and kart.proxy and not ghost.proxy)
			assert(kart.proxy.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
			assert(kart.casters[0].cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			world.set_shadows(2)
			assert(kart.contact and not kart.proxy and kart.casters[0].cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
			world.set_shadows(-1)
			assert(not world.sun.shadow_enabled and not kart.proxy and not kart.contact)
			world.set_shadows(0)
			assert(not world.sun.shadow_enabled and kart.contact and not ghost.contact)
			assert(ghost.smoke.is_empty() and ghost.rig.head_meshes[0].transparency > 0.7)
			var m = race.drivers[0].car
			m.distance = 20
			m.recover(track)
			m.speed = 40
			world.weather(peak, 2)
			world.sync(race, true, [], DT)
			assert(kart.smoke[0].emitting and kart.smoke[0].process_material == kart.spray_fx[world.snowy])
			assert(kart.smoke[0].draw_passes == 2 and kart.smoke[0].draw_pass_2 == kart.spray_mesh[world.snowy])
			m.airborne = true
			world.sync(race, true, [], DT)
			assert(not kart.smoke[0].emitting and kart.hubs[0].position.y < 0.4)
			m.airborne = false
			world.weather(peak, 0)
			m.landing = 0.11
			world.sync(race, true, [], DT)
			assert(not kart.smoke[0].emitting and kart.smoke[0].draw_passes == 1 and not kart.touchdown)
			m.landing = 0
			world.weather(0, 1)
			m.drift = 1
			m.drift_age = 0.3
			m.slip = 0.4
			m.steer = 1
			m.nitro = 1
			race.elapsed = 1.0
			world.sync(race, true, [], DT)
			for rotor in world.pavilions.rotors:
				assert(is_equal_approx(rotor.rotation.z, 0.48))
			var rig = kart.rig
			var hair = rig.hair_bones[0]
			assert(rig.skeleton.get_bone_pose_rotation(hair) != rig.base_poses[hair])
			assert(rig.crown_node.scene_file_path == rig.crown_path(helmet))
			assert(kart.fire.visible and kart.smoke[0].emitting and kart.embers[0].emitting)
			assert(kart.embers[0].material_override.albedo_color == Color("64ffe9"))
			var replay := Session.Replay.new()
			replay.capture(race)
			assert(replay.frames[0].effects[0] & 128)
			assert(kart.wheels.size() == 4 and kart.wheels[3].rotation.x < 0)
			assert(kart.hubs[0].rotation.y < 0 and kart.hubs[1].rotation.y == 0)
			assert(kart.hubs[1].scale.y < kart.hubs[3].scale.y)
			assert(kart.yoke.rotation.z < 0 and rig.anim_tree.get("parameters/steer_space/blend_position") == 1.0)
			for i in 520:
				m.distance += 1
				m.pos = track.sample_at(m.distance)
				m.altitude = track.height(m.distance)
				world.sync(race, true, [], DT)
				if i == 0:
					assert(world.marks.visible_instance_count == 2)
			assert(world.marks.visible_instance_count == world.marks.instance_count)
			m.airborne = true
			world.sync(race, true, [], DT)
			assert(world.contacts.is_empty() and not kart.smoke[0].emitting and not kart.embers[0].emitting and not kart.contact.visible)
			m.airborne = false
			m.landing = 0.11
			world.sync(race, true, [], DT)
			assert(kart.chassis.position.y < -0.11 and kart.contact.visible)
			assert(kart.touchdown.one_shot and kart.touchdown.draw_pass_1 is QuadMesh)
			assert(kart.touchdown.draw_pass_1 == (kart.particle_mesh[false] if world.snowy else kart.dust_mesh))
			m.recover(track)
			world.sync(race, true, [], DT)
			assert(world.contacts.is_empty() and kart.chassis.position.y == 0)
			m.pos = track.sample_at(m.distance, 7)
			m.wall = 0.18
			world.sync(race, true, [], DT)
			assert(kart.sparks.position.x > 0)
			m.wall = 0
			m.bump = 0.16
			m.bump_angle = PI
			var pitch: float = kart.chassis.rotation.x
			world.sync(race, true, [], DT)
			assert(kart.sparks.position.z > 1.5 and kart.chassis.rotation.x > pitch)
			m.bump = 0
			kart.drive(m, DT, true, 0, true)
			assert(kart.sparks.draw_pass_1 is SphereMesh)
			kart.drive(m, DT, true, 0, false, true)
			assert(kart.sparks.draw_pass_1 is BoxMesh)
			m.airborne = true
			race.elapsed += DT
			replay.capture(race)
			m.airborne = false
			for frame in 2:
				race.elapsed += DT
				replay.capture(race)
			replay.begin(false)
			replay.play(world, DT)
			assert(kart.droop > 0 and not kart.contact.visible)
			replay.cut = false
			replay.play(world, DT)
			assert(kart.droop == 0 and kart.last_landing > 0 and kart.contact.visible)
		world.free()
	print("VISUAL PASS")
	quit()
