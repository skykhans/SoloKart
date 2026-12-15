extends Node3D

const WHITE := "fff9e6"
const RED := "f33236"
const DARK := "182237"
const GOLD := "ffbd23"
var batches := {}
var materials := {}
var track
var car := Node3D.new()
var flames := Node3D.new()
var rotors := []
var smoke := []
var rng := RandomNumberGenerator.new()

func material(c: String):
	if not materials.has(c):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(c)
		mat.metallic_specular = 0.08
		mat.roughness = 0.78
		materials[c] = mat
	return materials[c]

func mesh_for(kind: String) -> PrimitiveMesh:
	if kind == "box": return BoxMesh.new()
	if kind == "ball":
		var sphere := SphereMesh.new()
		sphere.radial_segments = 20
		sphere.rings = 10
		return sphere
	var cylinder := CylinderMesh.new()
	cylinder.height = 1
	cylinder.radial_segments = 16 if kind == "wheel" else 9
	if kind == "cone": cylinder.top_radius = 0.03
	return cylinder

func part(p: Vector3, size: Vector3, c: String, kind:="box", rot:=Vector3.ZERO, parent:Node3D=null):
	var basis := Basis.from_euler(rot)*Basis.from_scale(size)
	if parent:
		var node := MeshInstance3D.new()
		node.mesh = mesh_for(kind)
		node.material_override = material(c)
		node.transform = Transform3D(basis,p)
		parent.add_child(node)
	else:
		var key := kind+":"+c
		if not batches.has(key): batches[key] = []
		batches[key].append(Transform3D(basis,p))

func build(course):
	track = course
	rng.seed = 9981
	var world := WorldEnvironment.new()
	var env := Environment.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("1678ee")
	sky.sky_horizon_color = Color("b6f4ff")
	sky.sky_curve = 0.21
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cadfff")
	env.ambient_light_energy = 0.46
	env.fog_enabled = true
	env.fog_density = 0.00095
	env.fog_light_color = Color("a5deff")
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,-38,0)
	sun.light_energy = 0.66
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 85
	add_child(sun)
	part(Vector3(145,-0.64,35),Vector3(1450,1,1450),"79ce68")
	build_road()
	landscape()
	build_car()
	for key in batches:
		var obj := MultiMeshInstance3D.new()
		var data := MultiMesh.new()
		data.transform_format = MultiMesh.TRANSFORM_3D
		data.mesh = mesh_for(key.get_slice(":",0))
		data.instance_count = batches[key].size()
		for i in data.instance_count: data.set_instance_transform(i,batches[key][i])
		obj.multimesh = data
		obj.material_override = material(key.get_slice(":",1))
		add_child(obj)
	batches.clear()

func v3(p: Vector2,y:float) -> Vector3:
	return Vector3(p.x,y,p.y)

func build_road():
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in track.points.size():
		var s: float = i*track.step
		var mid: float = s+track.step/2
		var rot := Vector3(0,-Vector2.UP.angle_to(track.tangent(mid)),0)
		var a: Vector2 = track.points[i]
		var j: int = (i+1)%track.points.size()
		var b: Vector2 = track.points[j]
		var edges := [-9.3,-8.15,-7.95,7.95,8.15,9.3]
		var curb := RED if i%4 < 2 else WHITE
		var colors := [curb,WHITE,"535f74",WHITE,curb]
		for k in 5:
			st.set_color(Color(colors[k]))
			var p := v3(a+track.sides[i]*edges[k],0)
			var q := v3(b+track.sides[j]*edges[k],0)
			var r := v3(b+track.sides[j]*edges[k+1],0)
			var t := v3(a+track.sides[i]*edges[k+1],0)
			for vertex in [p,q,r,p,r,t]: st.add_vertex(vertex)
		if i%6 == 2:
			part(v3(track.sample_at(mid),0.009),Vector3(0.17,0.015,3.1),"becad2","box",rot)
		for side in [-1,1]:
			var pt: Vector2 = track.sample_at(mid,9.48*side)
			var length: float = track.sample_at(s,side*9.48).distance_to(track.sample_at(s+track.step,side*9.48))
			part(v3(pt,0.39),Vector3(0.76,0.92,length+0.08),"1689be" if i%8 < 4 else WHITE,"box",rot)
			if i%5 != 0: continue
			var angle: float = track.tangent(s-10).angle_to(track.tangent(s+10))
			if angle*side < -0.29:
				part(v3(pt,1.75),Vector3(0.2,1.95,3.2),DARK,"box",rot)
				for z in [-0.8,0.45]:
					for h in [-1,1]:
						var loc := v3(pt,1.75+h*0.35)+Basis.from_euler(rot)*Vector3(-side*0.15,0,z)
						part(loc,Vector3(0.09,1,0.32),GOLD,"box",rot+Vector3(-0.68*h,0,0))
	var road := MeshInstance3D.new()
	road.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	road.material_override = mat
	add_child(road)
	for x in 24:
		for z in 3:
			part(Vector3((x-11.5)*0.75,0.018,(z-1)*0.75),Vector3(0.75,0.025,0.75),DARK if (x+z)%2 else WHITE)
	for side in [-1,1]:
		part(Vector3(side*9.7,3.6,0),Vector3(1.2,7.4,1.2),DARK)
		part(Vector3(side*9.7,3.6,0),Vector3(1.3,4,1.3),GOLD)
	part(Vector3(0,7,0),Vector3(21,2.6,1),DARK)
	part(Vector3(0,5.68,0),Vector3(21,0.15,1),GOLD)
	var title := Label3D.new()
	title.text = "S O L O   /   R A C I N G"
	title.pixel_size = 0.016
	title.font_size = 86
	title.position = Vector3(0,7,0.55)
	add_child(title)

func landscape():
	for i in 55:
		var a := TAU*i/55
		var p := Vector3(155,0,35)+Vector3(cos(a),0,sin(a))*rng.randf_range(340,460)
		var height := rng.randf_range(70,210)
		part(p,Vector3(200,height,195),"4888ac" if i%2 else "60b7b5","cone")
		if i%3 == 0:
			for k in 5: part(p+Vector3(k*21,105+rng.randf_range(-7,7),0),Vector3(68,34,44),WHITE,"ball")
	for i in 1650:
		var p := Vector2(rng.randf_range(-115,440),rng.randf_range(-280,355))
		var closest := 10000.0
		for k in range(0,track.points.size(),4): closest = minf(closest,p.distance_squared_to(track.points[k]))
		if closest < 255: continue
		var h := rng.randf_range(4,12)
		part(v3(p,1.4),Vector3(0.85,3,0.85),"92543b","cone")
		var tint: String = ["128669","16a977","50b752","ff9275"][i%4]
		part(v3(p,h*0.59),Vector3(h*0.62,h*0.95,h*0.62),tint,"cone")
		part(v3(p,h*0.86),Vector3(h*0.48,h*0.78,h*0.48),tint,"cone")
	for p in [Vector2(-32,-119),Vector2(138,-83),Vector2(390,-16),Vector2(127,171),Vector2(2,225),Vector2(55,35)]:
		part(v3(p,11),Vector3(4,23,4),WHITE,"cone")
		var rotor := Node3D.new()
		add_child(rotor)
		rotor.position = v3(p,22)
		rotors.append(rotor)
		part(Vector3.ZERO,Vector3(2,2,2),RED,"ball",Vector3.ZERO,rotor)
		for i in 3:
			var angle := i*TAU/3
			part(Vector3.UP.rotated(Vector3.BACK,angle)*5.8,Vector3(1.05,11,0.3),WHITE,"box",Vector3(0,0,angle),rotor)
	for i in 24:
		var s := 13.0+i*7.5
		for side in [-1,1]:
			var p: Vector2 = track.sample_at(s,11.7*side)
			var rot := Vector3(0,-Vector2.UP.angle_to(track.tangent(s)),0)
			part(v3(p,2.5),Vector3(0.12,5,0.12),WHITE)
			part(v3(p,3.55),Vector3(0.92,3,0.11),GOLD if i%2 else RED,"box",rot)
			part(v3(p,3.6),Vector3(0.95,0.42,0.13),WHITE,"box",rot+Vector3(0,0,0.35))

func build_car():
	add_child(car)
	car.add_child(flames)
	var zero := Vector3.ZERO
	part(Vector3(0,0.42,0),Vector3(1.85,0.39,2.65),DARK,"box",zero,car)
	part(Vector3(0,0.68,0),Vector3(1.75,0.68,2.92),RED,"ball",zero,car)
	part(Vector3(0,0.66,1.19),Vector3(1.59,0.44,0.49),RED,"box",zero,car)
	part(Vector3(0,0.69,1.45),Vector3(0.66,0.25,0.06),GOLD,"box",zero,car)
	part(Vector3(0,1.19,1.23),Vector3(2.22,0.12,0.43),RED,"box",zero,car)
	part(Vector3(0,1.21,1.24),Vector3(0.33,0.12,0.44),WHITE,"box",zero,car)
	for side in [-1,1]:
		for end in [-1,1]:
			part(Vector3(side*0.92,0.4,end*0.91),Vector3(0.81,0.5,0.81),"101524","wheel",Vector3(0,0,PI/2),car)
			part(Vector3(side*1.18,0.4,end*0.91),Vector3(0.47,0.04,0.47),GOLD,"wheel",Vector3(0,0,PI/2),car)
		part(Vector3(side*0.95,0.53,0),Vector3(0.45,0.4,1.18),RED,"box",zero,car)
		part(Vector3(side*0.59,0.97,1.2),Vector3(0.12,0.5,0.18),DARK,"box",zero,car)
		part(Vector3(side*1.08,1.2,1.23),Vector3(0.08,0.32,0.55),DARK,"box",zero,car)
		part(Vector3(side*0.56,0.71,1.45),Vector3(0.33,0.13,0.07),"ff7851","box",zero,car)
		part(Vector3(side*0.51,0.4,1.43),Vector3(0.31,0.35,0.31),"697496","wheel",Vector3(PI/2,0,0),car)
		part(Vector3(side*0.51,0.4,1.62),Vector3(0.24,0.04,0.24),DARK,"wheel",Vector3(PI/2,0,0),car)
		part(Vector3(side*0.51,0.4,2.44),Vector3(0.33,1.8,0.33),"00caff","cone",Vector3(PI/2,0,0),flames)
		part(Vector3(side*0.51,0.4,2),Vector3(0.36,0.95,0.36),"bfffff","cone",Vector3(PI/2,0,0),flames)
		var puff := GPUParticles3D.new()
		var fx := ParticleProcessMaterial.new()
		fx.gravity = Vector3(0,1.6,0)
		fx.scale_min = 0.16
		fx.scale_max = 0.56
		var curve := CurveTexture.new()
		curve.curve = Curve.new()
		curve.curve.add_point(Vector2(0,1))
		curve.curve.add_point(Vector2(1,0))
		fx.scale_curve = curve
		puff.process_material = fx
		puff.draw_pass_1 = mesh_for("ball")
		puff.draw_pass_1.material = material("dce9fa")
		puff.amount = 36
		puff.lifetime = 0.44
		puff.position = Vector3(side*0.92,0.2,1)
		puff.emitting = false
		car.add_child(puff)
		smoke.append(puff)
	part(Vector3(0,1,0.12),Vector3(0.95,1,0.72),DARK,"ball",zero,car)
	part(Vector3(0,1.68,0.02),Vector3(1.24,1.21,1.26),WHITE,"ball",zero,car)
	part(Vector3(0,1.68,0.02),Vector3(0.43,1.24,1.3),RED,"ball",zero,car)
	part(Vector3(0,1.58,-0.19),Vector3(1.3,0.78,1.12),"102949","ball",zero,car)
	part(Vector3(0,1.65,0.64),Vector3(0.45,0.2,0.06),DARK,"box",zero,car)
