extends Node3D

const DRIVER_FILES := ["lingyun", "canglan", "chiyu", "shuanghua", "kaykit_rogue"]
const CROWN_FILES := ["jade_pin", "gold_crown"]
const HAIR_COLORS := ["262124", "1d283b", "45211d", "ccd7e2", "30223e"]
const TRIM_COLORS := ["f5f2eb", "d8e8f2", "f5dfd5", "e6f2f5", "fff1d7"]
const GOLD_COLOR := Color("d1a45c")
const SKIN_COLOR := Color("f4c7a1")
const LEATHER_COLOR := Color("3d271c")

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


static func driver_path(driver: int) -> String:
	return "res://assets/characters/drivers/%s.glb" % DRIVER_FILES[clampi(driver, 0, DRIVER_FILES.size() - 1)]


static func crown_path(helmet: int) -> String:
	return "res://assets/characters/crowns/%s.glb" % CROWN_FILES[clampi(helmet, 0, CROWN_FILES.size() - 1)]


func setup_from_scene(scene_root: Node3D, driver: int, helmet: int, paint: String, ghost: bool):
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
	var specs := {
		"Mat_Robe_Primary": [Color(paint), 0.50, 0.0, true],
		"Mat_Robe_Trim": [Color(TRIM_COLORS[d_idx]), 0.52, 0.0, true],
		"Mat_Skin": [SKIN_COLOR, 0.62, 0.0, false],
		"Mat_Hair": [Color(HAIR_COLORS[d_idx]), 0.36, 0.0, true],
		"Mat_Metal_Gold": [GOLD_COLOR, 0.24, 0.56, true],
		"Mat_Leather": [LEATHER_COLOR, 0.58, 0.0, false]
	}
	for node in root_node.find_children("*", "MeshInstance3D", true, false):
		var mesh_inst := node as MeshInstance3D
		if mesh_inst.mesh:
			if mesh_inst.find_blend_shape_by_name("blink") >= 0:
				head_meshes.append(mesh_inst)
			for s in mesh_inst.mesh.get_surface_count():
				var surf_mat := mesh_inst.mesh.surface_get_material(s)
				var mat_name := surf_mat.resource_name if surf_mat else ""
				if specs.has(mat_name):
					var entry: Array = specs[mat_name]
					var tex: Texture2D = surf_mat.albedo_texture if surf_mat is BaseMaterial3D else null
					var tint: Color = Color.WHITE if (tex != null and not entry[3]) else entry[0]
					var coat := _make_mat(tint, entry[1], entry[2], tex)
					if mat_name.begins_with("Mat_Robe"):
						coat.rim_enabled = true
						coat.rim = 0.24
						coat.rim_tint = 0.68
					elif mat_name == "Mat_Hair":
						coat.rim_enabled = true
						coat.rim = 0.34
						coat.rim_tint = 0.54
						coat.metallic_specular = 0.36
					elif mat_name == "Mat_Metal_Gold":
						coat.emission_enabled = true
						coat.emission = GOLD_COLOR * 0.26
					mesh_inst.set_surface_override_material(s, coat)
		if ghost:
			mesh_inst.transparency = 0.72
			mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _make_mat(albedo: Color, rough: float, metal: float, tex: Texture2D = null) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.albedo_texture = tex
	mat.roughness = rough
	mat.metallic = metal
	mat.metallic_specular = 0.14 if metal == 0.0 else 0.5
	return mat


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
	var path := crown_path(helmet)
	if not ResourceLoader.exists(path):
		return
	var packed := load(path) as PackedScene
	if not packed:
		return
	crown_node = packed.instantiate()
	socket.add_child(crown_node)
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


func solve_grips(grip_left: Vector3, grip_right: Vector3):
	if not skeleton:
		return
	_aim_arm(l_upper_idx, l_lower_idx, l_hand_idx, grip_left, -1.0)
	_aim_arm(r_upper_idx, r_lower_idx, r_hand_idx, grip_right, 1.0)


func _aim_arm(upper: int, lower: int, hand: int, target_world: Vector3, side: float):
	var target := skeleton.to_local(target_world)
	var shoulder := skeleton.get_bone_global_pose(upper).origin
	var arm := skeleton.get_bone_rest(lower).origin
	var wrist := skeleton.get_bone_rest(hand).origin
	var direction := (target - shoulder).normalized()
	var distance := clampf(shoulder.distance_to(target), absf(arm.length() - wrist.length()) + 0.001, arm.length() + wrist.length() - 0.001)
	var reach := (arm.length_squared() - wrist.length_squared() + distance * distance) / (2 * distance)
	var bend := Vector3(side * 0.55, -1, 0).slide(direction).normalized()
	var elbow := direction * reach + bend * sqrt(maxf(0, arm.length_squared() - reach * reach))
	var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(upper)).basis.get_rotation_quaternion()
	var upper_rotation := Quaternion(arm.normalized(), elbow.normalized())
	var lower_rotation := Quaternion(wrist.normalized(), (direction * distance - elbow).normalized())
	skeleton.set_bone_pose_rotation(upper, parent.inverse() * upper_rotation)
	skeleton.set_bone_pose_rotation(lower, upper_rotation.inverse() * lower_rotation)
	skeleton.set_bone_pose_rotation(hand, lower_rotation.inverse())


func trigger_hit():
	flinch = 0.28
	if has_tree and anim_tree.tree_root.has_node("hit_shot"):
		anim_tree.set("parameters/hit_shot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func update_pose(steer: float, speed: float, slip: float, nitro: bool, dt: float, grip_l := Vector3.ZERO, grip_r := Vector3.ZERO):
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
	if skeleton and skeleton.is_inside_tree() and grip_l != Vector3.ZERO and grip_r != Vector3.ZERO:
		solve_grips(grip_l, grip_r)
	if skeleton and (hair_bones.size() or ribbon_bones.size()):
		var wind := clampf(speed / 50.0, 0.0, 1.0)
		wind_phase = fmod(wind_phase + dt * (4.0 + 4.5 * wind), TAU * 10)
		wind_side = lerpf(wind_side, (0.25 * steer - 0.52 * slip) * wind, 1.0 - exp(-dt * 7.0))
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
