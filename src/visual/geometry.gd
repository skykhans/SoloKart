extends Node3D

const WHITE := "fff9e6"
const RED := "f33236"
const DARK := "182237"
const GOLD := "ffbd23"
var batches := {}
var materials := {}


func material(c: String):
	if not materials.has(c):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(c)
		mat.metallic_specular = 0.08
		mat.roughness = 0.78
		materials[c] = mat
	return materials[c]


func mesh_for(kind: String) -> PrimitiveMesh:
	if kind == "box":
		return BoxMesh.new()
	if kind == "ball":
		var sphere := SphereMesh.new()
		sphere.radial_segments = 20
		sphere.rings = 10
		return sphere
	var cylinder := CylinderMesh.new()
	cylinder.height = 1
	cylinder.radial_segments = 16 if kind == "wheel" else 9
	if kind == "cone":
		cylinder.top_radius = 0.03
	return cylinder


func part(p: Vector3, size: Vector3, c: String, kind := "box", rot := Vector3.ZERO, parent: Node3D = null):
	var basis := Basis.from_euler(rot) * Basis.from_scale(size)
	if parent:
		var node := MeshInstance3D.new()
		node.mesh = mesh_for(kind)
		node.material_override = material(c)
		node.transform = Transform3D(basis, p)
		parent.add_child(node)
	else:
		var key := kind + ":" + c
		if not batches.has(key):
			batches[key] = []
		batches[key].append(Transform3D(basis, p))
