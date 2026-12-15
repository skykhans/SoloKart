extends SceneTree

const Circuit = preload("res://src/track/circuit.gd")
const World = preload("res://src/track/world.gd")
const Session = preload("res://src/race/session.gd")
const Motor = preload("res://src/kart/motor.gd")
const DT := 1.0 / 60


func _initialize():
	call_deferred("run")


func run():
	for model in 3:
		var track := Circuit.new(model)
		var world := World.new()
		root.add_child(world)
		world.build(track)
		for site in track.terrain.towers:
			var center := track.sample_at(site.x, site.y)
			var clearance := INF
			for i in track.points.size():
				var closest := Geometry2D.get_closest_point_to_segment(
					center, track.points[i - 1], track.points[i]
				)
				clearance = minf(clearance, center.distance_to(closest))
			assert(clearance > track.WIDTH + 14.0, "Tower overlaps route %d at %s" % [model, site])
		assert(world.pavilions.rotors.size() == (track.terrain.towers.size() if model == 0 else 0))
		var race := Session.new(track, Session.TRIAL, 3, 0, 1, model, Motor.DEFAULTS)
		for helmet in 2:
			world.prepare_grid(race, [Vector4i(model, 0, helmet, 0)], true)
			assert(world.contacts.is_empty() and world.marks.visible_instance_count == 0)
			var kart = world.karts[0]
			var ghost = world.karts[1]
			assert(ghost.smoke.is_empty() and ghost.head.get_child(0).transparency > 0.7)
			var m = race.drivers[0].car
			m.distance = 20
			m.recover(track)
			m.speed = 40
			m.drift = 1
			m.steer = 1
			m.nitro = 1
			race.elapsed = 1.0
			world.sync(race, true, [], DT)
			for rotor in world.pavilions.rotors:
				assert(is_equal_approx(rotor.rotation.z, 0.48))
			assert(kart.locks.rotation.x < 0 and kart.locks.rotation.z > 0)
			assert(
				kart.locks.mesh == ghost.locks.mesh if helmet == 0 else kart.locks.mesh != ghost.locks.mesh
			)
			assert(kart.fire.visible and kart.smoke[0].emitting)
			assert(kart.wheels.size() == 4 and kart.wheels[3].rotation.x < 0)
			assert(kart.hubs[0].rotation.y < 0 and kart.hubs[1].rotation.y == 0)
			assert(kart.yoke.rotation.z < 0 and kart.head.rotation.y < 0)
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
			assert(world.contacts.is_empty() and not kart.smoke[0].emitting)
			m.airborne = false
			m.landing = 0.11
			world.sync(race, true, [], DT)
			assert(kart.chassis.position.y < -0.11)
			m.recover(track)
			world.sync(race, true, [], DT)
			assert(world.contacts.is_empty() and kart.chassis.position.y == 0)
			m.pos = track.sample_at(m.distance, 7)
			m.wall = 0.18
			world.sync(race, true, [], DT)
			assert(kart.sparks.position.x > 0)
		world.free()
	print("VISUAL PASS")
	quit()
