extends Node3D

const DRIVER_FILES := ["lingyun", "canglan", "chiyu", "shuanghua", "kaykit_rogue"]
const CROWN_FILES := ["jade_pin", "gold_crown"]
const HAIR_COLORS := ["363447", "253659", "813432", "d5daf4", "42304c"]
const TRIM_COLORS := ["f5f2eb", "d8e8f2", "f5dfd5", "e6f2f5", "fff1d7"]
const GOLD_COLOR := Color("d1a45c")
const LEATHER_COLOR := Color("211e2a")

# Keep imported scenes alive across grid rebuilds. Bones and materials stay per driver.
static var scenes: Dictionary[String, PackedScene] = {}
static var pending: Array[String] = []


static func warm_models():
	if scenes or pending:
		return
	for i in DRIVER_FILES.size():
		pending.append(driver_path(i))
	for i in CROWN_FILES.size():
		pending.append(crown_path(i))
	for path in pending:
		ResourceLoader.load_threaded_request(path)


static func collect_models():
	while pending and ResourceLoader.load_threaded_get_status(pending.back()) == ResourceLoader.THREAD_LOAD_LOADED:
		var path: String = pending.pop_back()
		scenes[path] = ResourceLoader.load_threaded_get(path)


static func instantiate_model(path: String) -> Node3D:
	if path in pending:
		pending.erase(path)
		scenes[path] = ResourceLoader.load_threaded_get(path)
	elif not scenes.has(path):
		scenes[path] = load(path)
	return scenes[path].instantiate()


var skeleton: Skeleton3D
var anim_player: AnimationPlayer
var anim_tree: AnimationTree
var root_node: Node3D
var crown_node: Node3D
var head_meshes: Array[MeshInstance3D] = []
var hair_bones: PackedInt32Array = []
var ribbon_bones: PackedInt32Array = []
var spine_idx := -1
var chest_idx := -1
var head_idx := -1
var l_upper_idx := -1
var l_lower_idx := -1
var l_hand_idx := -1
var r_upper_idx := -1
var r_lower_idx := -1
var r_hand_idx := -1
var base_poses := {}
var blink_timer := 2.4
var blink_phase := 0.0
var wind_phase := 0.0
var wind_side := 0.0
var flinch := 0.0
var has_tree := false
var identity := 0
var face: ShaderMaterial


static func driver_path(driver: int) -> String:
	return "res://assets/characters/drivers/%s.glb" % DRIVER_FILES[clampi(driver, 0, DRIVER_FILES.size() - 1)]


static func crown_path(helmet: int) -> String:
	return "res://assets/characters/crowns/%s.glb" % CROWN_FILES[clampi(helmet, 0, CROWN_FILES.size() - 1)]


func setup_from_scene(scene_root: Node3D, driver: int, helmet: int, paint: String, ghost: bool):
	identity = driver
	root_node = scene_root
	add_child(root_node)
	skeleton = root_node.find_child("*", true, false) as Skeleton3D
	if not skeleton:
		for child in root_node.find_children("*", "Skeleton3D", true, false):
			skeleton = child
			break
	anim_player = root_node.find_child("*", true, false) as AnimationPlayer
	if not anim_player:
		for child in root_node.find_children("*", "AnimationPlayer", true, false):
			anim_player = child
			break
	bind_skeleton()
	apply_materials(driver, paint, ghost)
	attach_crown(helmet, ghost)
	setup_animation_tree()


func bind_skeleton():
	if not skeleton:
		return
	spine_idx = skeleton.find_bone("Spine")
	chest_idx = skeleton.find_bone("Chest")
	head_idx = skeleton.find_bone("Head")
	l_upper_idx = skeleton.find_bone("LeftUpperArm")
	l_lower_idx = skeleton.find_bone("LeftLowerArm")
	l_hand_idx = skeleton.find_bone("LeftHand")
	r_upper_idx = skeleton.find_bone("RightUpperArm")
	r_lower_idx = skeleton.find_bone("RightLowerArm")
	r_hand_idx = skeleton.find_bone("RightHand")
	for i in skeleton.get_bone_count():
		var bone_name := skeleton.get_bone_name(i)
		base_poses[i] = skeleton.get_bone_pose_rotation(i)
		if bone_name.begins_with("Hair_Back"):
			hair_bones.append(i)
		elif bone_name.begins_with("Ribbon_"):
			ribbon_bones.append(i)


func apply_materials(driver: int, paint: String, ghost: bool):
	var d_idx := clampi(driver, 0, HAIR_COLORS.size() - 1)
	var fabrics := {
		"Mat_Hair": [1, Color(HAIR_COLORS[d_idx])],
		"Mat_Robe_Primary": [2, Color(paint)],
		"Mat_Robe_Trim": [2, Color(TRIM_COLORS[d_idx])],
		"Mat_Metal_Gold": [3, GOLD_COLOR],
		"Mat_Ink": [4, Color("303551")],
		"Mat_Leather": [4, LEATHER_COLOR]
	}
	for node in root_node.find_children("*", "MeshInstance3D", true, false):
		var mesh_inst := node as MeshInstance3D
		if mesh_inst.find_blend_shape_by_name("blink") >= 0:
			head_meshes.append(mesh_inst)
		for s in mesh_inst.mesh.get_surface_count():
			var mat := mesh_inst.mesh.surface_get_material(s) as BaseMaterial3D
			if not mat:
				continue
			var kind := mat.resource_name
			if kind == "Mat_Skin" and mat.albedo_texture:
				face = ShaderMaterial.new()
				face.shader = preload("res://src/visual/smile.gdshader")
				face.set_shader_parameter("skin", mat.albedo_texture)
				face.set_shader_parameter("eye_y", 0.44 if driver >= 3 else 0.407)
				mesh_inst.set_surface_override_material(s, face)
			elif fabrics.has(kind):
				var entry: Array = fabrics[kind]
				var coat := ShaderMaterial.new()
				coat.shader = preload("res://src/visual/silk.gdshader")
				coat.set_shader_parameter("fabric", entry[0])
				coat.set_shader_parameter("tint", entry[1])
				coat.set_shader_parameter("weave", mat.albedo_texture)
				mesh_inst.set_surface_override_material(s, coat)
		if ghost:
			mesh_inst.transparency = 0.72
			mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func attach_crown(helmet: int, ghost: bool):
	if not skeleton or head_idx < 0:
		return
	var socket := root_node.find_child("CrownSocket", true, false) as Node3D
	if not socket:
		var attachment := BoneAttachment3D.new()
		attachment.name = "CrownSocket"
		attachment.bone_name = "Head"
		skeleton.add_child(attachment)
		socket = attachment
	crown_node = instantiate_model(crown_path(helmet))
	socket.add_child(crown_node)
	crown_node.scale = Vector3.ONE * 0.73
	crown_node.position.y = 0.077
	if ghost:
		for node in crown_node.find_children("*", "MeshInstance3D", true, false):
			node.transparency = 0.72
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func setup_animation_tree():
	if not anim_player:
		return
	if not (
		anim_player.has_animation("steer_left")
		and anim_player.has_animation("steer_center")
		and anim_player.has_animation("steer_right")
	):
		if anim_player.has_animation("idle_breath"):
			anim_player.play("idle_breath")
		return
	anim_tree = AnimationTree.new()
	var tree := AnimationNodeBlendTree.new()
	var steer_space := AnimationNodeBlendSpace1D.new()
	for entry in [[-1.0, "steer_left"], [0.0, "steer_center"], [1.0, "steer_right"]]:
		var node := AnimationNodeAnimation.new()
		node.animation = entry[1]
		steer_space.add_blend_point(node, entry[0], -1, entry[1])
	tree.add_node("steer_space", steer_space)
	var last_node := "steer_space"
	if anim_player.has_animation("boost_lean"):
		var boost_anim := AnimationNodeAnimation.new()
		boost_anim.animation = "boost_lean"
		var boost_blend := AnimationNodeBlend2.new()
		tree.add_node("boost_anim", boost_anim)
		tree.add_node("boost_blend", boost_blend)
		tree.connect_node("boost_blend", 0, last_node)
		tree.connect_node("boost_blend", 1, "boost_anim")
		last_node = "boost_blend"
	if anim_player.has_animation("hit_stun"):
		var hit_anim := AnimationNodeAnimation.new()
		hit_anim.animation = "hit_stun"
		var hit_shot := AnimationNodeOneShot.new()
		tree.add_node("hit_anim", hit_anim)
		tree.add_node("hit_shot", hit_shot)
		tree.connect_node("hit_shot", 0, last_node)
		tree.connect_node("hit_shot", 1, "hit_anim")
		last_node = "hit_shot"
	tree.connect_node("output", 0, last_node)
	anim_tree.tree_root = tree
	root_node.add_child(anim_tree)
	anim_tree.anim_player = anim_tree.get_path_to(anim_player)
	anim_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	anim_tree.active = true
	has_tree = true


func solve_grips(grip_left: Vector3, grip_right: Vector3, wheel_angle := 0.0, standing := false):
	if not skeleton:
		return
	_aim_arm(l_upper_idx, l_lower_idx, l_hand_idx, grip_left, -1.0, wheel_angle, standing)
	_aim_arm(r_upper_idx, r_lower_idx, r_hand_idx, grip_right, 1.0, wheel_angle, standing)


func _aim_arm(upper: int, lower: int, hand: int, target_world: Vector3, side: float, wheel_angle: float, standing: bool):
	var target := skeleton.to_local(target_world)
	var shoulder := skeleton.get_bone_global_pose(upper).origin
	var arm := skeleton.get_bone_rest(lower).origin
	var wrist := skeleton.get_bone_rest(hand).origin
	var direction := (target - shoulder).normalized()
	var distance := clampf(shoulder.distance_to(target), absf(arm.length() - wrist.length()) + 0.001, arm.length() + wrist.length() - 0.001)
	var reach := (arm.length_squared() - wrist.length_squared() + distance * distance) / (2 * distance)
	var bend := Vector3(side * 0.55 + 0.34 * wheel_angle, -1, 0)
	if standing:
		bend = Vector3(side * 0.64, -0.64, 0.75)
	bend = bend.slide(direction).normalized()
	var elbow := direction * reach + bend * sqrt(maxf(0, arm.length_squared() - reach * reach))
	var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(upper)).basis.get_rotation_quaternion()
	var upper_rotation := Quaternion(arm.normalized(), elbow.normalized())
	var lower_rotation := Quaternion(wrist.normalized(), (direction * distance - elbow).normalized())
	skeleton.set_bone_pose_rotation(upper, parent.inverse() * upper_rotation)
	skeleton.set_bone_pose_rotation(lower, upper_rotation.inverse() * lower_rotation)
	skeleton.set_bone_pose_rotation(hand, lower_rotation.inverse() * Quaternion(Vector3.BACK, wheel_angle))


func trigger_hit():
	flinch = 0.28
	if has_tree and anim_tree.tree_root.has_node("hit_shot"):
		anim_tree.set("parameters/hit_shot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func update_pose(steer: float, speed: float, slip: float, nitro: bool, dt: float, grip_l := Vector3.ZERO, grip_r := Vector3.ZERO, display_time := -1.0):
	if has_tree:
		anim_tree.set("parameters/steer_space/blend_position", clampf(steer, -1.0, 1.0))
		if anim_tree.tree_root.has_node("boost_blend"):
			var target_boost := 0.75 if nitro else 0.0
			var cur := float(anim_tree.get("parameters/boost_blend/blend_amount"))
			anim_tree.set("parameters/boost_blend/blend_amount", move_toward(cur, target_boost, dt * 6.0))
		anim_tree.advance(dt)
	elif skeleton:
		if spine_idx >= 0:
			var lean := Quaternion.from_euler(Vector3(-0.12 if nitro else 0.0, -steer * 0.14, steer * 0.16))
			skeleton.set_bone_pose_rotation(spine_idx, base_poses[spine_idx] * lean)
		if head_idx >= 0:
			var look := Quaternion.from_euler(Vector3(0.0, -0.34 * steer + 0.48 * slip, 0.10 * steer))
			skeleton.set_bone_pose_rotation(head_idx, base_poses[head_idx] * look)
	# Pivot at the seat before solving the hands. A sliding kart leans into the corner.
	var blend := 1.0 - exp(-dt * 11.0) if dt > 0 else 1.0
	var lean_z := -clampf(slip * 0.19 + steer * 0.038, -0.15, 0.15) * smoothstep(4, 34, speed)
	rotation.z = lerpf(rotation.z, lean_z, blend)
	position.x = 0.74 * sin(rotation.z)
	var idle := display_time >= 0
	if face:
		face.set_shader_parameter("gaze", 0.011 * sin(display_time * 0.75) if idle else -steer * 0.013)
		face.set_shader_parameter("focus", 0.0 if idle else minf(1.0, absf(steer) * 0.62 + (0.72 if nitro else 0.0)))
	if idle:
		var breath := sin(display_time * 1.8)
		var glance := sin(display_time * 0.75)
		skeleton.set_bone_pose_rotation(chest_idx, base_poses[chest_idx] * Quaternion.from_euler(Vector3(0.034 * breath, -0.065 * glance, 0)))
		skeleton.set_bone_pose_rotation(head_idx, base_poses[head_idx] * Quaternion.from_euler(Vector3(0.045 + 0.025 * breath, -0.29 * glance, 0.042 * cos(display_time * 0.75))))
	if skeleton and skeleton.is_inside_tree() and grip_l != Vector3.ZERO and grip_r != Vector3.ZERO:
		var grip_axis := skeleton.global_basis.inverse() * (grip_r - grip_l)
		solve_grips(grip_l, grip_r, atan2(grip_axis.y, grip_axis.x))
	if skeleton and (hair_bones.size() or ribbon_bones.size()):
		var wind := clampf(speed / 50.0, 0.0, 1.0)
		if idle:
			wind = 0.21 + 0.09 * sin(display_time * 1.3)
		wind_phase = fmod(wind_phase + dt * (4.0 + 4.5 * wind), TAU * 10)
		var crosswind := 0.055 * cos(display_time * 1.6) if idle else (0.25 * steer - 0.52 * slip) * wind
		wind_side = lerpf(wind_side, crosswind, 1.0 - exp(-dt * 7.0))
		var t := wind_phase
		for k in hair_bones.size():
			var idx := hair_bones[k]
			var sway := Quaternion.from_euler(Vector3((-0.28 - 0.06 * sin(t + k)) * wind, 0.0, wind_side * (0.75 + k * 0.12)))
			skeleton.set_bone_pose_rotation(idx, base_poses[idx] * sway)
		for k in ribbon_bones.size():
			var idx := ribbon_bones[k]
			var wave := sin(t * 1.4 - k * 0.68)
			var sway := Quaternion.from_euler(Vector3((-0.34 - 0.11 * wave) * wind, wave * 0.08 * wind, wind_side + 0.06 * wave * wind))
			skeleton.set_bone_pose_rotation(idx, base_poses[idx] * sway)
	if head_meshes.size() and dt > 0.0:
		blink_timer -= dt
		if blink_timer <= 0.0:
			blink_phase = 0.18
			blink_timer = randf_range(2.6, 4.4)
		flinch = maxf(0, flinch - dt)
		var blink_val := maxf(flinch * 3.2, 0.18 if nitro else 0.0)
		if blink_phase > 0.0:
			blink_phase = maxf(0.0, blink_phase - dt)
			blink_val = maxf(blink_val, sin(PI * blink_phase / 0.18))
		for mesh_inst in head_meshes:
			var b_idx := mesh_inst.find_blend_shape_by_name("blink")
			if b_idx >= 0:
				mesh_inst.set_blend_shape_value(b_idx, blink_val)


func stand(time: float, spot: Vector3, dt: float):
	update_pose(0, 0, 0, false, dt, Vector3.ZERO, Vector3.ZERO, time)
	position = spot + Vector3.UP * 0.393 * scale.y
	rotation.y = -0.52
	var phase := time * (1.45 + identity * 0.08) + identity
	var wave := smoothstep(0.56, 0.94, sin(phase * 0.49))
	for leg in ["Left", "Right"]:
		var upper := skeleton.find_bone(leg + "UpperLeg")
		var lower := skeleton.find_bone(leg + "LowerLeg")
		var foot := skeleton.find_bone(leg + "Foot")
		var pitch := -1.69 if leg == "Left" else -1.57
		skeleton.set_bone_pose_rotation(upper, Quaternion(Vector3.RIGHT, pitch))
		skeleton.set_bone_pose_rotation(lower, Quaternion(Vector3.RIGHT, -0.82 - pitch))
		skeleton.set_bone_pose_rotation(foot, Quaternion(Vector3.RIGHT, 0.82))
	skeleton.set_bone_pose_rotation(spine_idx, Quaternion(Vector3.BACK, 0.018 * sin(phase)))
	var hand := Vector3(-0.38, 0.58, -0.035).lerp(Vector3(-0.51 + 0.105 * sin(phase * 5), 1.65, -0.21), wave)
	if identity in [1, 3]:
		hand = Vector3(-0.25, 0.82, -0.11).lerp(Vector3(0.12, 1.2, -0.18), wave)
	solve_grips(to_global(hand), to_global(Vector3(0.27, 0.83 + 0.015 * sin(phase), -0.16)), 0.0, true)
