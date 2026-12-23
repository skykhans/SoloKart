extends Node3D

const WHITE := "fff9e6"
const RED := "b63e2b"
const DARK := "193a35"
const GOLD := "d1a45c"
static var studio := {}
static var shapes := {}
static var materials := {}
var batches := {}


static func workshop(kind: String) -> Mesh:
	if studio.is_empty():
		var library := preload("res://assets/world/workshop.glb").instantiate()
		for source in library.get_children():
			source.mesh.surface_set_material(0, null)
			studio[String(source.name)] = source.mesh
		library.free()
	return studio[kind]


func material(c: String):
	if not materials.has(c):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(c)
		mat.metallic_specular = 0.08
		mat.roughness = 0.78
		materials[c] = mat
	return materials[c]


func mesh_for(kind: String) -> PrimitiveMesh:
	if not shapes.has(kind):
		shapes[kind] = make_shape(kind)
	return shapes[kind]


func make_shape(kind: String) -> PrimitiveMesh:
	if kind == "box":
		return BoxMesh.new()
	if kind in ["ball", "shell"]:
		var sphere := SphereMesh.new()
		sphere.radial_segments = {"ball": 14, "shell": 24}[kind]
		sphere.rings = {"ball": 7, "shell": 12}[kind]
		return sphere
	var cylinder := CylinderMesh.new()
	cylinder.height = 1
	cylinder.rings = 0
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
		if not batches.has(kind):
			batches[kind] = []
		batches[kind].append([Transform3D(basis, p), Color(c)])


# Only combine rigid parts that share a pivot. Preserve separately animated nodes.
static var assemblies := {}


func combine(parent: Node3D, key: String, exclude := []):
	var st := SurfaceTool.new()
	var cached := assemblies.has(key)
	if not cached:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part_node in parent.get_children():
		if not part_node is MeshInstance3D or part_node in exclude or not part_node.mesh is PrimitiveMesh:
			continue
		if not cached:
			var arrays: Array = part_node.mesh.get_mesh_arrays()
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var basis: Basis = part_node.basis.inverse().transposed()
			var mat: StandardMaterial3D = part_node.material_override
			st.set_color(mat.albedo_color)
			for idx in arrays[Mesh.ARRAY_INDEX]:
				st.set_normal((basis * normals[idx]).normalized())
				st.add_vertex(part_node.transform * vertices[idx])
		part_node.free()
	if not cached:
		var coat := StandardMaterial3D.new()
		coat.vertex_color_use_as_albedo = true
		coat.vertex_color_is_srgb = true
		coat.metallic_specular = 0.48
		coat.roughness = 0.48
		st.set_material(coat)
		st.index()
		assemblies[key] = st.commit()
	var mesh_node := MeshInstance3D.new()
	mesh_node.mesh = assemblies[key]
	parent.add_child(mesh_node)
	return mesh_node
