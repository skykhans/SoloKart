extends RefCounted

const PHYSICS_VERSION := "physics9"
const KART_SCALE := 0.62
const RADIUS := 1.16 * KART_SCALE
const CONTACT_LENGTH := 2 * RADIUS + 0.47 * KART_SCALE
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
var brake_load := 0.0
var speed := 0.0
var drift := 0
var drift_age := 0.0
var counter_time := 0.0
var charge := 0.0
var tanks := 0
var mini_window := 0.0
enum Spray { NORMAL, CUT, DOUBLE, AIR, LAND, CHAIN, START, PERFECT_START, DRAG }
const SPRAY_NAMES := ["小喷", "断位喷", "双喷", "空喷", "落地喷", "连喷", "起步加速", "完美起步", "拖漂喷"]
const NITRO_TIME := 2.45
const DRIFT_WINDOW := 0.62
const FOLLOW_TIME := 0.46
const DOUBLE_WINDOW := 0.31
const PERFECT_TIME := 0.09
const AIR_WINDOW := 0.42
const LAND_WINDOW := 0.22
const DRAG_TIME := 0.20
var drag_hold := 0.0
var spray := Spray.NORMAL
var perfect := false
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
	pos = track.sample_at(distance, track.road_at(distance).x)
	altitude = track.height(distance)
	pitch = atan(track.grade(distance))
	vertical_speed = 0
	airborne = false
	landing = 0
	travel = Vector2.UP.angle_to(track.tangent(distance))
	speed = 0
	steer = 0
	brake_load = 0
	wall = 0
	bump = 0
	cancel_slide()


func clear_windows():
	drag_hold = 0
	mini_window = 0
	follow_up = 0
	pedal_buffer = 0
	cut = false
	chained = false


func cancel_slide():
	sprayed = false
	perfect = false
	spray = Spray.NORMAL
	drift = 0
	slip = 0
	clear_windows()
	mini = 0
	nitro = 0
	pad = 0


func forward() -> Vector2:
	return Vector2.UP.rotated(travel)


func stage_start(remaining: float, dt: float, pedal: bool, brake: bool):
	if not pedal or brake:
		spray = Spray.NORMAL
	elif not throttle_last and remaining <= 0.32:
		spray = Spray.PERFECT_START if remaining <= 0.14 else Spray.START
	throttle_last = pedal
	if remaining <= dt and spray in [Spray.START, Spray.PERFECT_START]:
		mini = 0.78 if spray == Spray.PERFECT_START else 0.65


func tick(dt: float, track, turn: float, gas: bool, brake: bool, shift: bool, boost: bool):
	sprayed = false
	follow_up = maxf(0, follow_up - dt)
	landing = maxf(0, landing - dt)
	pad = maxf(0, pad - dt)
	wall = maxf(0, wall - dt)
	bump = maxf(0, bump - dt)
	mini_window = maxf(0, mini_window - dt)
	mini = maxf(0, mini - dt)
	if not mini:
		perfect = false
	nitro = maxf(0, nitro - dt)
	update_steering(dt, turn, brake, shift)
	update_boost(dt, gas, brake, boost)
	update_speed(dt, gas, brake)
	move(dt, track)


func update_steering(dt: float, turn: float, brake: bool, shift: bool):
	var fast := smoothstep(22, 63, speed)
	var response := lerpf(9.5, 6.0, fast) + 5.0 * smoothstep(0, 0.6, absf(steer))
	if turn * steer < 0:
		response = 19.0 + 4.0 * fast * absf(slip)
	elif absf(turn) < absf(steer):
		response = 15.0
	steer = move_toward(steer, turn, dt * response * spec.response)
	# A short tap loads the front tires before full braking takes effect.
	brake_load = move_toward(brake_load, 1.0 if brake and not airborne else 0.0, dt * (5 if brake else 9))
	if not shift:
		shift_used = false
	if not airborne and not drift and shift and not shift_used and absf(turn) > 0.45 and speed > 13 and not wall:
		shift_used = true
		drift = int(signf(turn))
		# Re-enter the same slide before the rear tires straighten, spending the unused spray.
		if not mini_window or landing or slip * drift < 0.1:
			drift_age = 0
		counter_time = 0
		clear_windows()
		chained = mini > 0 and spray in [Spray.NORMAL, Spray.CUT, Spray.DOUBLE, Spray.CHAIN, Spray.DRAG]
	if drift:
		drift_age += dt
		var opposite := -turn * drift
		counter_time = counter_time + dt * opposite if opposite > 0.4 else 0.0
		var straightened: bool = counter_time * tune[3] >= 0.105
		var tap := drift_age < 0.14
		if speed < 10 or straightened or (not shift and (tap or drift_age >= 0.23)):
			if speed > 12 and drift_age >= 0.23:
				mini_window = DRIFT_WINDOW
				cut = straightened
			drift = 0

	var contact := 0.32 if airborne else 1.0 - 0.28 * smoothstep(0, LAND_WINDOW, landing)
	if drift:
		var input := steer * drift
		var grip := 0.65 + input * (0.35 if input >= 0 else 0.47)
		var flick := brake_load * maxf(0, input)
		var target: float = drift * (0.59 + 0.13 * flick) * tune[2] * grip
		# Relaxing the steering under load lets the rear tyres settle into a long arc.
		var relaxed := absf(turn) < 0.18 and not brake and speed >= 24.0 and not wall
		if relaxed:
			target = lerpf(target, drift * 0.4, smoothstep(0.10, 0.23, drift_age))
		var reversing := slip * drift < 0
		var response_rate := 5.6 if reversing else 3.8 + flick
		slip = move_toward(slip, target, dt * response_rate * spec.response)
		if drag_hold < DRAG_TIME:
			drag_hold = minf(DRAG_TIME, drag_hold + dt) if relaxed and drift_quality() >= 0.8 else 0.0
		var yaw := (0.75 + 0.25 * absf(slip) / 0.59) * (1.0 + 0.22 * flick)
		var rate := clampf(66.0 / maxf(speed, 27), 1.38, 2.22)
		travel += dt * drift * grip * yaw * tune[1] * spec.drift_turn * rate * contact
		if tanks < 2 and not wall:
			var efficiency := clampf(slip * drift * 2.2, 0, 1) + 0.25 * drift_quality()
			charge += dt * efficiency * minf(speed / 35, 1.0) * 0.95 * tune[4]
			if charge >= 1:
				tanks += 1
				charge = 0 if tanks == 2 else charge - 1
	else:
		if not mini_window:
			drag_hold = 0
		var recovery := 5.2 if cut or turn * slip < 0 else 3.25
		if not brake:
			recovery += 4.0 * smoothstep(0, 0.25, brake_load)
		slip = move_toward(slip, 0, dt * recovery * tune[3] * spec.response)
		var rate := lerpf(1.72, 0.91, clampf(absf(speed) / 47, 0, 1))
		rate *= 1.0 - 0.45 * smoothstep(0, 0.55, absf(slip))
		rate *= contact * (1.0 + 0.14 * brake_load - 0.1 * fast * (1.0 - absf(steer)))
		travel += dt * rate * spec.steering * steer * clampf(speed / 10, -1, 1) * tune[0]


func drift_quality() -> float:
	# Holding a moderate slip angle conserves momentum through a long corner.
	return smoothstep(0.12, 0.24, drift_age) * (1.0 - smoothstep(0.04, 0.16, absf(slip * drift - 0.4)))


func spray_window() -> float:
	return AIR_WINDOW if airborne else (LAND_WINDOW if landing else DRIFT_WINDOW)


func update_boost(dt: float, gas: bool, brake: bool, boost: bool):
	if boost and not nitro_last and tanks > 0 and nitro == 0 and speed >= 0:
		tanks -= 1
		nitro = NITRO_TIME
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
			perfect = not automatic and mini_window >= spray_window() - PERFECT_TIME
			if airborne:
				spray = Spray.AIR
			elif landing > 0:
				spray = Spray.LAND
			elif drag_hold >= DRAG_TIME and not cut:
				spray = Spray.DRAG
			elif chained:
				spray = Spray.CHAIN
			else:
				spray = Spray.CUT if cut else Spray.NORMAL
			if cut and not automatic:
				follow_up = FOLLOW_TIME
			mini = 0.74 if spray == Spray.DRAG else (0.68 if chained else 0.56)
			drag_hold = 0
			mini_window = 0
		elif follow_up > 0 and follow_up <= DOUBLE_WINDOW:
			sprayed = true
			perfect = follow_up >= DOUBLE_WINDOW - PERFECT_TIME
			spray = Spray.DOUBLE
			mini = 0.62
			follow_up = 0
		if sprayed:
			pedal_buffer = 0
	throttle_last = gas
	nitro_last = boost


func double_boost() -> bool:
	return nitro > 0 and mini > 0 and spray == Spray.DOUBLE


func update_speed(dt: float, gas: bool, brake: bool):
	var top := 45.0
	var acceleration := lerpf(19, 5, clampf(speed / top, 0, 1))
	if nitro:
		top = 63.0
		acceleration = 37.0 + 19.0 * smoothstep(NITRO_TIME - 0.28, NITRO_TIME, nitro)
		if double_boost():
			top = 66.0
			acceleration += 12.0
	elif mini:
		var strong := spray in [Spray.DOUBLE, Spray.CHAIN, Spray.PERFECT_START, Spray.DRAG]
		top = 56.0 if strong else 54.0
		acceleration = (36.0 if strong else 30.0) + 12.0 * smoothstep(0, 0.56, mini)
	elif pad:
		top = 54.0
		acceleration = 39.0
	if mini and perfect:
		acceleration += 5.0
		top = minf(66.0, top + 1.0)
	if speed < 36:
		acceleration *= spec.acceleration
	if airborne:
		if mini and spray == Spray.AIR and speed < 54:
			speed = move_toward(speed, 54, dt * 15)
		else:
			speed = move_toward(speed, 0, dt * 0.55)
	elif brake:
		speed = move_toward(speed, -10, dt * (16 + 20 * brake_load if speed > 0 else 7))
	elif gas or nitro or mini or pad:
		var decay := lerpf(6, 12, smoothstep(0, 18, speed - top))
		speed = move_toward(speed, top, dt * (acceleration if speed < top else decay))
	else:
		speed = move_toward(speed, 0, dt * 6.5)
	if drift:
		var drag := 8.5 + absf(slip) * 4 - 3.5 * drift_quality()
		speed = move_toward(speed, 0, dt * drag * lerpf(0.45, 1.0, smoothstep(0, 0.14, drift_age)))


func move(dt: float, track):
	var previous := distance
	if not airborne and absf(speed) > 1.0:
		speed -= 9.81 * track.grade(distance) * forward().dot(track.tangent(distance)) * dt
	pos += forward() * speed * dt
	distance = track.project(pos, distance)
	var excess: Vector2 = track.wall_excess(pos, distance)
	if not excess.is_zero_approx():
		pos -= excess
		var normal := excess.normalized()
		if normal.dot(forward()) * speed > 0:
			var hit := absf(normal.dot(forward()))
			var graze := hit < 0.18 and not airborne and not landing
			if wall == 0 or not graze:
				speed *= 0.98 - 0.71 * pow(hit, 1.35)
			wall = 0.10 if graze else 0.18
			var along: Vector2 = track.tangent(distance)
			if along.dot(forward()) < 0:
				along = -along
			travel = Vector2.UP.angle_to(along - normal * signf(speed) * (0.04 + 0.12 * hit))
			if graze:
				steer *= 0.7
				slip *= 0.8
			else:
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
			mini_window = AIR_WINDOW
	if airborne:
		vertical_speed -= 18.0 * dt
		altitude += vertical_speed * dt
		pitch = move_toward(pitch, atan2(vertical_speed, maxf(speed, 10)), dt * 1.4)
		if altitude > floor_y:
			return
		airborne = false
		landing = LAND_WINDOW
		mini_window = landing if not wall and speed > 12 else 0.0
		vertical_speed = 0
	altitude = floor_y
	var slope: float = track.grade(distance) * forward().dot(track.tangent(distance))
	pitch = move_toward(pitch, atan(slope), dt * 2.6)
