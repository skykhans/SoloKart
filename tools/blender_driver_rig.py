"""SoloKart Blender 4.x character rig & cockpit benchmark generator.

Run inside Blender GUI Scripting workspace or headless:
    blender -b -P tools/blender_driver_rig.py -- --out assets/characters/base_rig.glb

Coordinate note:
- Godot uses +Y up, -Z forward.
- Blender uses +Z up, -Y forward (glTF exporter converts automatically to Y-up, -Z forward).
- All measurements below are in Blender world coordinates aligned to SoloKart's cockpit in src/kart/kart_view.gd.
"""

import math
import os
import sys

import bpy
from mathutils import Euler, Vector

MATERIALS = [
    ("Mat_Robe_Primary", (0.263, 0.553, 0.482, 1.0), 0.50, 0.0),
    ("Mat_Robe_Trim", (0.961, 0.949, 0.922, 1.0), 0.52, 0.0),
    ("Mat_Skin", (0.957, 0.780, 0.631, 1.0), 0.62, 0.0),
    ("Mat_Hair", (0.125, 0.110, 0.106, 1.0), 0.39, 0.0),
    ("Mat_Metal_Gold", (0.820, 0.643, 0.361, 1.0), 0.24, 0.56),
]


def g2b(x: float, y: float, z: float) -> Vector:
    return Vector((x, -z, y))


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for block in (bpy.data.meshes, bpy.data.armatures, bpy.data.materials, bpy.data.actions):
        for item in list(block):
            if item.users == 0:
                block.remove(item)


def ensure_materials() -> dict:
    mats = {}
    for name, rgba, rough, metal in MATERIALS:
        mat = bpy.data.materials.new(name=name)
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        if bsdf:
            bsdf.inputs["Base Color"].default_value = rgba
            bsdf.inputs["Roughness"].default_value = rough
            bsdf.inputs["Metallic"].default_value = metal
        mats[name] = mat
    return mats


def create_cockpit_reference():
    col = bpy.data.collections.new("Cockpit_Reference")
    bpy.context.scene.collection.children.link(col)

    bpy.ops.mesh.primitive_torus_add(
        major_radius=0.28,
        minor_radius=0.04,
        location=g2b(0.0, 1.03, -0.57),
        rotation=(math.radians(90), 0.0, 0.0),
    )
    yoke = bpy.context.active_object
    yoke.name = "REF_Steering_Yoke"
    yoke.display_type = "WIRE"
    col.objects.link(yoke)
    bpy.context.scene.collection.objects.unlink(yoke)

    bpy.ops.mesh.primitive_cube_add(
        size=1.0,
        location=g2b(0.0, 0.87, 0.43),
        rotation=(math.radians(-15), 0.0, 0.0),
    )
    seat = bpy.context.active_object
    seat.name = "REF_Seat_Backrest"
    seat.scale = (0.52, 0.14, 0.64)
    seat.display_type = "WIRE"
    col.objects.link(seat)
    bpy.context.scene.collection.objects.unlink(seat)


def add_bone(edit_bones, name: str, head: Vector, tail: Vector, parent=None, connect=False):
    b = edit_bones.new(name)
    b.head = head
    b.tail = tail
    if parent:
        b.parent = parent
        b.use_connect = connect
    return b


def build_armature():
    arm_data = bpy.data.armatures.new("DriverArmature")
    arm_obj = bpy.data.objects.new("DriverRig", arm_data)
    bpy.context.scene.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")

    eb = arm_data.edit_bones
    root = add_bone(eb, "Root", g2b(0, 0, 0), g2b(0, 0.2, 0))
    hips = add_bone(eb, "Hips", g2b(0, 0.64, 0.14), g2b(0, 0.84, 0.13), root)
    spine = add_bone(eb, "Spine", g2b(0, 0.84, 0.13), g2b(0, 1.08, 0.10), hips, True)
    chest = add_bone(eb, "Chest", g2b(0, 1.08, 0.10), g2b(0, 1.36, 0.05), spine, True)
    neck = add_bone(eb, "Neck", g2b(0, 1.36, 0.05), g2b(0, 1.46, 0.03), chest, True)
    head = add_bone(eb, "Head", g2b(0, 1.46, 0.03), g2b(0, 1.80, 0.03), neck, True)

    crown_socket = bpy.data.objects.new("CrownSocket", None)
    crown_socket.empty_display_type = "PLAIN_AXES"
    crown_socket.empty_display_size = 0.08
    bpy.context.scene.collection.objects.link(crown_socket)
    crown_socket.parent = arm_obj
    crown_socket.parent_type = "BONE"
    crown_socket.parent_bone = "Head"
    crown_socket.location = (0.0, 0.24, 0.0)

    for side_name, sx in (("Left", -1.0), ("Right", 1.0)):
        clav = add_bone(
            eb,
            f"{side_name}Shoulder",
            g2b(sx * 0.06, 1.32, 0.05),
            g2b(sx * 0.27, 1.31, 0.05),
            chest,
        )
        u_arm = add_bone(
            eb,
            f"{side_name}UpperArm",
            g2b(sx * 0.27, 1.31, 0.05),
            g2b(sx * 0.35, 1.04, -0.22),
            clav,
            True,
        )
        l_arm = add_bone(
            eb,
            f"{side_name}LowerArm",
            g2b(sx * 0.35, 1.04, -0.22),
            g2b(sx * 0.28, 1.03, -0.57),
            u_arm,
            True,
        )
        add_bone(
            eb,
            f"{side_name}Hand",
            g2b(sx * 0.28, 1.03, -0.57),
            g2b(sx * 0.28, 1.03, -0.68),
            l_arm,
            True,
        )
        u_leg = add_bone(
            eb,
            f"{side_name}UpperLeg",
            g2b(sx * 0.14, 0.64, 0.10),
            g2b(sx * 0.19, 0.66, -0.26),
            hips,
        )
        l_leg = add_bone(
            eb,
            f"{side_name}LowerLeg",
            g2b(sx * 0.19, 0.66, -0.26),
            g2b(sx * 0.20, 0.44, -0.52),
            u_leg,
            True,
        )
        add_bone(
            eb,
            f"{side_name}Foot",
            g2b(sx * 0.20, 0.44, -0.52),
            g2b(sx * 0.20, 0.42, -0.66),
            l_leg,
            True,
        )

    prev = head
    for i in range(4):
        z0 = 0.16 + i * 0.14
        prev = add_bone(
            eb,
            f"Hair_Back_0{i + 1}",
            g2b(0.0, 1.68 - i * 0.15, z0),
            g2b(0.0, 1.53 - i * 0.15, z0 + 0.14),
            prev,
            i > 0,
        )
    for side_name, sx in (("L", -1.0), ("R", 1.0)):
        prev_r = head
        for i in range(3):
            z0 = 0.20 + i * 0.16
            prev_r = add_bone(
                eb,
                f"Ribbon_{side_name}_0{i + 1}",
                g2b(sx * (0.10 + i * 0.04), 1.70 - i * 0.16, z0),
                g2b(sx * (0.14 + i * 0.04), 1.54 - i * 0.16, z0 + 0.16),
                prev_r,
                i > 0,
            )

    bpy.ops.object.mode_set(mode="OBJECT")
    return arm_obj


def _make_part_mesh(name: str, kind: str, loc: Vector, scale: Vector, rot_deg: tuple, mat_idx: int, bone_name: str, mats: dict):
    if kind == "sphere":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=12, radius=0.5, location=loc)
    elif kind == "cylinder":
        bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.5, depth=1.0, location=loc)
    else:
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    obj.rotation_euler = Euler(tuple(math.radians(a) for a in rot_deg), "XYZ")
    bpy.ops.object.transform_apply(scale=True, rotation=True)
    for m_name, _, _, _ in MATERIALS:
        obj.data.materials.append(mats[m_name])
    for poly in obj.data.polygons:
        poly.material_index = mat_idx
    vg = obj.vertex_groups.new(name=bone_name)
    vg.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")
    return obj


def add_mannequin_mesh(arm_obj, mats: dict):
    """Build a full-body 6.5-head seated Xianxia mannequin weighted to DriverRig with 5 material slots & Shape Keys."""
    parts = [
        _make_part_mesh("Part_Head", "sphere", g2b(0, 1.60, 0.02), Vector((0.30, 0.32, 0.34)), (0, 0, 0), 2, "Head", mats),
        _make_part_mesh("Part_HairCap", "sphere", g2b(0, 1.65, 0.06), Vector((0.34, 0.35, 0.33)), (0, 0, 0), 3, "Head", mats),
        _make_part_mesh("Part_Topknot", "sphere", g2b(0, 1.84, 0.09), Vector((0.16, 0.16, 0.18)), (0, 0, 0), 3, "Head", mats),
        _make_part_mesh("Part_Neck", "cylinder", g2b(0, 1.43, 0.04), Vector((0.14, 0.14, 0.18)), (8, 0, 0), 2, "Neck", mats),
        _make_part_mesh("Part_Chest", "sphere", g2b(0, 1.21, 0.09), Vector((0.52, 0.36, 0.42)), (12, 0, 0), 0, "Chest", mats),
        _make_part_mesh("Part_Collar", "sphere", g2b(0, 1.34, 0.05), Vector((0.44, 0.31, 0.20)), (12, 0, 0), 1, "Chest", mats),
        _make_part_mesh("Part_Waist", "sphere", g2b(0, 0.94, 0.13), Vector((0.40, 0.31, 0.34)), (10, 0, 0), 0, "Spine", mats),
        _make_part_mesh("Part_Belt", "cylinder", g2b(0, 0.84, 0.13), Vector((0.43, 0.34, 0.10)), (8, 0, 0), 4, "Hips", mats),
        _make_part_mesh("Part_Pelvis", "sphere", g2b(0, 0.72, 0.12), Vector((0.44, 0.34, 0.26)), (6, 0, 0), 1, "Hips", mats),
        _make_part_mesh("Part_HairTail", "cylinder", g2b(0, 1.42, 0.34), Vector((0.14, 0.12, 0.56)), (-36, 0, 0), 3, "Hair_Back_01", mats),
    ]
    for side_name, sx in (("Left", -1.0), ("Right", 1.0)):
        parts.extend([
            _make_part_mesh(f"Part_{side_name}UpperArm", "cylinder", g2b(sx * 0.31, 1.18, -0.08), Vector((0.16, 0.16, 0.36)), (48, 0, sx * -16), 0, f"{side_name}UpperArm", mats),
            _make_part_mesh(f"Part_{side_name}LowerArm", "cylinder", g2b(sx * 0.31, 1.03, -0.39), Vector((0.12, 0.12, 0.36)), (88, 0, sx * 12), 4, f"{side_name}LowerArm", mats),
            _make_part_mesh(f"Part_{side_name}Hand", "sphere", g2b(sx * 0.28, 1.03, -0.57), Vector((0.11, 0.12, 0.10)), (0, 0, 0), 2, f"{side_name}Hand", mats),
            _make_part_mesh(f"Part_{side_name}UpperLeg", "cylinder", g2b(sx * 0.16, 0.65, -0.10), Vector((0.18, 0.18, 0.42)), (84, 0, sx * -10), 1, f"{side_name}UpperLeg", mats),
            _make_part_mesh(f"Part_{side_name}LowerLeg", "cylinder", g2b(sx * 0.19, 0.54, -0.39), Vector((0.15, 0.15, 0.34)), (40, 0, 0), 4, f"{side_name}LowerLeg", mats),
        ])

    bpy.ops.object.select_all(action="DESELECT")
    for obj in parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()

    mesh_obj = bpy.context.active_object
    mesh_obj.name = "DriverBody"
    mesh_obj.shape_key_add(name="Basis", from_mix=False)
    for sk_name in ("blink", "focus", "smile"):
        mesh_obj.shape_key_add(name=sk_name, from_mix=False)

    mesh_obj.parent = arm_obj
    mod = mesh_obj.modifiers.new(name="Armature", type="ARMATURE")
    mod.object = arm_obj


def build_base_actions(arm_obj):
    specs = {
        "idle_breath": (0.0, 0.0, 0.0),
        "steer_left": (-0.22, -0.14, 0.0),
        "steer_center": (0.0, 0.0, 0.0),
        "steer_right": (0.22, 0.14, 0.0),
        "boost_lean": (0.0, 0.0, -0.22),
        "hit_stun": (0.0, 0.0, 0.24),
        "celebrate": (0.0, 0.10, 0.05),
    }
    arm_obj.animation_data_create()
    for action_name, (yaw, roll, pitch) in specs.items():
        act = bpy.data.actions.new(name=action_name)
        arm_obj.animation_data.action = act
        for bone_name, mult in (("Spine", 0.6), ("Head", 1.0)):
            pb = arm_obj.pose.bones.get(bone_name)
            if not pb:
                continue
            pb.rotation_mode = "XYZ"
            pb.rotation_euler = Euler((pitch * mult, roll * mult, yaw * mult), "XYZ")
            pb.keyframe_insert(data_path="rotation_euler", frame=1)
            pb.keyframe_insert(data_path="rotation_euler", frame=24)


def export_glb(out_path: str):
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        export_materials="EXPORT",
        export_animations=True,
        export_skins=True,
        export_morph=True,
        export_yup=True,
    )


def main():
    out_path = "assets/characters/base_rig.glb"
    if "--" in sys.argv:
        extra = sys.argv[sys.argv.index("--") + 1 :]
        if "--out" in extra:
            out_path = extra[extra.index("--out") + 1]
    clear_scene()
    mats = ensure_materials()
    create_cockpit_reference()
    arm_obj = build_armature()
    add_mannequin_mesh(arm_obj, mats)
    build_base_actions(arm_obj)
    export_glb(out_path)
    print(f"Exported SoloKart base rig to {out_path}")


if __name__ == "__main__":
    main()
