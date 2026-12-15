extends SceneTree

const DriverRig = preload("res://src/kart/driver_rig.gd")
const KartView = preload("res://src/kart/kart_view.gd")


func _make_test_rig_scene() -> Node3D:
	var root_node := Node3D.new()
	var skel := Skeleton3D.new()
	skel.name = "DriverRig"
	root_node.add_child(skel)

	for pair in [
		["Root", -1],
		["Hips", 0],
		["Spine", 1],
		["Chest", 2],
		["Head", 3],
		["LeftUpperArm", 3],
		["LeftLowerArm", 5],
		["LeftHand", 6],
		["RightUpperArm", 3],
		["RightLowerArm", 8],
		["RightHand", 9],
		["Hair_Back_01", 4],
		["Ribbon_L_01", 4]
	]:
		var idx := skel.add_bone(pair[0])
		if pair[1] >= 0:
			skel.set_bone_parent(idx, pair[1])
		skel.set_bone_rest(idx, Transform3D(Basis.IDENTITY, Vector3(0, 0.2 * idx, 0)))

	var mesh := ArrayMesh.new()
	mesh.add_blend_shape("blink")
	for mat_name in ["Mat_Robe_Primary", "Mat_Skin", "Mat_Hair"]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var mat := StandardMaterial3D.new()
		mat.resource_name = mat_name
		st.set_material(mat)
		for v in [Vector3.ZERO, Vector3(0.2, 0, 0), Vector3(0, 0.2, 0)]:
			st.add_vertex(v)
		var arr := st.commit_to_arrays()
		var blend_arr := []
		var delta := PackedVector3Array([Vector3.ZERO, Vector3(0, 0.01, 0), Vector3.ZERO])
		blend_arr.append([delta, null, null])
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, blend_arr)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.mesh = mesh
	skel.add_child(mesh_inst)

	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	var lib := AnimationLibrary.new()
	for anim_name in ["steer_left", "steer_center", "steer_right", "boost_lean", "hit_stun"]:
		var anim := Animation.new()
		anim.length = 1.0
		lib.add_animation(anim_name, anim)
	ap.add_animation_library("", lib)
	root_node.add_child(ap)
	return root_node


func _initialize():
	var rig := DriverRig.new()
	root.add_child(rig)
	rig.setup_from_scene(_make_test_rig_scene(), 2, 1, "a34030", true)
	assert(rig.has_tree and rig.head_meshes.size() == 1)
	assert(rig.hair_bones.size() == 1 and rig.ribbon_bones.size() == 1)
	var mesh_inst: MeshInstance3D = rig.head_meshes[0]
	assert(mesh_inst.transparency > 0.7)
	var robe_mat := mesh_inst.get_surface_override_material(0) as StandardMaterial3D
	assert(robe_mat != null and robe_mat.albedo_color.is_equal_approx(Color("a34030")))
	rig.update_pose(0.8, 45.0, 0.2, true, 0.05, Vector3(-0.28, 1.03, -0.57), Vector3(0.28, 1.03, -0.57))
	assert(is_equal_approx(rig.anim_tree.get("parameters/steer_space/blend_position"), 0.8))
	assert(rig.skeleton.get_bone_pose_rotation(rig.hair_bones[0]) != Quaternion.IDENTITY)
	rig.trigger_hit()
	rig.blink_timer = 0.0
	rig.update_pose(0.0, 0.0, 0.0, false, 0.05)
	assert(mesh_inst.get_blend_shape_value(0) > 0.0)
	rig.free()
	var kart := KartView.new("438d7b", 0, 0, "", false, 0)
	root.add_child(kart)
	kart.pose(0.5, 30.0, 0.1, 0.0, false, 1.0 / 60)
	assert(kart.arms.size() == 2 and kart.forearms.size() == 2 and kart.gloves.size() == 2)
	kart.free()
	print("DRIVER RIG PASS")
	quit()
