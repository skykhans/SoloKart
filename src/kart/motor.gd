extends RefCounted

const MODELS := [
	preload("res://src/kart/gale.tres"),
	preload("res://src/kart/blaze.tres"),
	preload("res://src/kart/aero.tres")
]
const DEFAULTS := [1.0, 1.0, 1.0, 1.0, 1.0]
const LABELS := ["普通转向", "漂移转向", "车尾滑角", "反打回正", "集气速度"]
var tune := DEFAULTS.duplicate()
var model := 0:
	set(value):
		model = value
		spec = MODELS[value]
const Spec = preload("res://src/kart/spec.gd")
var spec: Spec = MODELS[0]
var pos := Vector2.ZERO
var travel := 0.0
var slip := 0.0
var steer := 0.0
var speed := 0.0
var drift := 0
var drift_age := 0.0
var counter_time := 0.0
var charge := 0.0
var tanks := 0
var mini_window := 0.0
enum Spray { NORMAL, CUT, DOUBLE, AIR, LAND, CHAIN }
const SPRAY_NAMES := ["小喷", "断位喷", "双喷", "空喷", "落地喷", "连喷"]
var spray := Spray.NORMAL
var follow_up := 0.0
var pedal_buffer := 0.0
var cut := false
var chained := false
var sprayed := false
var mini := 0.0
var nitro := 0.0
var wall := 0.0
var bump := 0.0
var bump_angle := 0.0
var distance := 0.0
var altitude := 0.0
var vertical_speed := 0.0
var pitch := 0.0
var airborne := false
var landing := 0.0
var pad := 0.0
var automatic := false
var throttle_last := false
var shift_used := false
var nitro_last := false


func recover(track):
	pos = track.sample_at(distance)
	altitude = track.height(distance)
	pitch = atan(track.grade(distance))
	vertical_speed = 0
	airborne = false
	landing = 0
	travel = Vector2.UP.angle_to(track.tangent(distance))
	speed = 0
	steer = 0
	wall = 0
	bump = 0
	cancel_slide()


func clear_windows():
	mini_window = 0
	follow_up = 0
	pedal_buffer = 0
	cut = false
	chained = false


func cancel_slide():
	sprayed = false
	spray = Spray.NORMAL
	drift = 0
	slip = 0
	clear_windows()
	mini = 0
	nitro = 0
	pad = 0


func forward() -> Vector2:
	return Vector2.UP.rotated(travel)


func tick(dt: float, track, turn: float, gas: bool, brake: bool, shift: bool, boost: bool):
	sprayed = false
	follow_up = maxf(0, follow_up - dt)
	landing = maxf(0, landing - dt)
	pad = maxf(0, pad - dt)
	wall = maxf(0, wall - dt)
	bump = maxf(0, bump - dt)
	mini_window = maxf(0, mini_window - dt)
	mini = maxf(0, mini - dt)
	nitro = maxf(0, nitro - dt)
	var response := 15.0 if not turn or turn * steer < 0 else lerpf(12, 8, smoothstep(20, 60, speed))
	steer = move_toward(steer, turn, dt * response * spec.response)
	if boost and not nitro_last and tanks > 0 and nitro == 0 and speed >= 0:
		tanks -= 1
		nitro = 2.45
	if not shift:
		shift_used = false
	if (
		not airborne
		and drift == 0
		and shift
		and not shift_used
		and absf(turn) > 0.45
		and speed > 13
		and wall == 0
	):
		shift_used = true
		drift = int(signf(turn))
		drift_age = 0
		counter_time = 0
		clear_windows()
		chained = mini > 0 and spray in [Spray.NORMAL, Spray.CUT, Spray.DOUBLE, Spray.CHAIN]
	if drift:
		drift_age += dt
		counter_time = counter_time + dt if turn * drift < -0.4 else 0.0
		if speed < 10 or counter_time * tune[3] >= 0.105 or (not shift and drift_age >= 0.24):
			if speed > 12 and drift_age >= 0.23:
				mini_window = 0.62
				cut = counter_time * tune[3] >= 0.105
			drift = 0
	# A fresh press just before the window opens counts only while the pedal stays down.
	if brake or not gas or automatic:
		pedal_buffer = 0
	elif not throttle_last:
		pedal_buffer = 0.075 if drift or follow_up or (airborne and vertical_speed < 0) else 0.0
	else:
		pedal_buffer = maxf(0, pedal_buffer - dt)
	if gas and not brake and (automatic or not throttle_last or pedal_buffer > 0):
		if mini_window > 0:
			sprayed = true
			if airborne:
				spray = Spray.AIR
			elif landing > 0:
				spray = Spray.LAND
			elif chained:
				spray = Spray.CHAIN
			else:
				spray = Spray.CUT if cut else Spray.NORMAL
			if cut and not automatic:
				follow_up = 0.46
			mini = 0.68 if chained else 0.56
			mini_window = 0
		elif follow_up > 0 and follow_up <= 0.31:
			sprayed = true
			spray = Spray.DOUBLE
			mini = 0.62
			follow_up = 0
		if sprayed:
			pedal_buffer = 0
	throttle_last = gas
	nitro_last = boost
	# Travel heading controls the racing line. The chassis yaws into the slide.
	if drift:
		var input := steer * drift
		var grip := 0.65 + input * (0.35 if input >= 0 else 0.47)
		travel += (
			dt
			* drift
			* grip
			* (0.75 + 0.25 * absf(slip) / 0.59)
			* tune[1]
			* spec.drift_turn
			* clampf(66.0 / maxf(speed, 27), 1.38, 2.22)
		)
		slip = move_toward(slip, drift * 0.59 * tune[2] * grip, dt * 3.8 * spec.response)
		if tanks < 2:
			charge += dt * minf(1.0, absf(slip) * 2.2) * minf(speed / 35, 1.0) * 0.95 * tune[4]
			if charge >= 1:
				tanks += 1
				charge = 0 if tanks == 2 else charge - 1
	else:
		slip = move_toward(slip, 0, dt * 3.25 * tune[3] * spec.response)
		var rate := (0.32 if airborne else 1.0) * lerpf(1.72, 0.91, clampf(absf(speed) / 47, 0, 1))
		rate *= 1.0 - 0.45 * smoothstep(0, 0.55, absf(slip))
		travel += dt * rate * spec.steering * steer * clampf(speed / 10, -1, 1) * tune[0]
	var top := 63.0 if nitro else (54.0 if mini or pad else 45.0)
	var acceleration := 39.0 if nitro or mini or pad else lerpf(19, 5, clampf(speed / 45, 0, 1))
	if speed < 36:
		acceleration *= spec.acceleration
	if airborne:
		if mini and spray == Spray.AIR and speed < 54:
			speed = move_toward(speed, 54, dt * 15)
		else:
			speed = move_toward(speed, 0, dt * 0.55)
	elif brake:
		speed = move_toward(speed, -10, dt * (30 if speed > 0 else 7))
	elif gas or nitro or mini or pad:
		speed = move_toward(speed, top, dt * (acceleration if speed < top else 10.0))
	else:
		speed = move_toward(speed, 0, dt * 6.5)
	if drift:
		speed = move_toward(speed, 0, dt * (8.5 + absf(slip) * 4))
	var previous := distance
	if not airborne and absf(speed) > 1.0:
		speed -= 9.81 * track.grade(distance) * forward().dot(track.tangent(distance)) * dt
	pos += forward() * speed * dt
	distance = track.project(pos, distance)
	var center: Vector2 = track.sample_at(distance)
	var delta := pos - center
	var limit: float = track.WIDTH - 1.16
	var hit_wall := false
	var normal := Vector2.ZERO
	if track.in_shortcut(distance):
		var limits: Vector2 = track.lateral_limits(distance)
		var side_vec: Vector2 = track.tangent(distance).rotated(PI / 2)
		var lateral := delta.dot(side_vec)
		if lateral < limits.x or lateral > limits.y:
			hit_wall = true
			normal = side_vec * (-1.0 if lateral < limits.x else 1.0)
			pos = center + side_vec * clampf(lateral, limits.x, limits.y)
	elif delta.length() > limit:
		hit_wall = true
		normal = delta.normalized()
		pos = center + normal * limit
	if hit_wall:
		if normal.dot(forward()) * speed > 0:
			var hit := absf(normal.dot(forward()))
			if wall == 0:
				speed *= 0.98 - 0.71 * pow(hit, 1.35)
				wall = 0.18
			var along: Vector2 = track.tangent(distance)
			if along.dot(forward()) < 0:
				along = -along
			travel = Vector2.UP.angle_to(along - normal * signf(speed) * (0.04 + 0.12 * hit))
			steer *= 0.25
			cancel_slide()

	update_ground(track, previous, dt)


func update_ground(track, previous: float, dt: float):
	var floor_y: float = track.height(distance)
	if not airborne:
		for marker in track.pads:
			if track.crossed(previous, distance, marker):
				pad = 0.85
		if track.shortcut.has("pad") and track.crossed(previous, distance, track.shortcut.pad):
			var sc_lat: float = (pos - track.sample_at(distance)).dot(track.tangent(distance).rotated(PI / 2))
			if sc_lat * track.shortcut.side > track.WIDTH - 1.5:
				pad = 0.85
		if track.lip > 0 and track.crossed(previous, distance, track.lip) and speed > 18:
			airborne = true
			vertical_speed = speed * track.terrain.incline
			altitude = track.height(track.lip)
			drift = 0
			clear_windows()
			mini_window = 0.42
	if airborne:
		vertical_speed -= 18.0 * dt
		altitude += vertical_speed * dt
		pitch = move_toward(pitch, atan2(vertical_speed, maxf(speed, 10)), dt * 1.4)
		if altitude > floor_y:
			return
		airborne = false
		landing = 0.22
		mini_window = landing if not wall and speed > 12 else 0.0
		vertical_speed = 0
	altitude = floor_y
	var slope: float = track.grade(distance) * forward().dot(track.tangent(distance))
	pitch = move_toward(pitch, atan(slope), dt * 2.6)
