extends RefCounted
## Modelos aportados por el equipo: geometría y materiales compartidos entre instancias.
const ROOT = "res://assets/suministros/"
const SOURCES = {"armor":"chaleco/scene.gltf", "ammo":"municion/scene.gltf", "cash":"dinero/scene.gltf", "health":"botiquin/MedKit_Low_Poly.fbx"}
static var _meshes = {}
static var _truck = {}
static var _textures = {}

static func _gather(node: Node, parent: Transform3D, parts: Array):
	var xf = parent * node.transform if node is Node3D else parent
	if node is MeshInstance3D and node.mesh != null:
		parts.append({"mesh":node.mesh,"transform":xf,"materials":_materials(node)})
	for child in node.get_children(): _gather(child,xf,parts)

static func _materials(node: MeshInstance3D) -> Array:
	var result = []
	for i in node.mesh.get_surface_count(): result.append(node.get_active_material(i))
	return result

static func _parts(path: String, texture: String = "") -> Array:
	var scene = load(ROOT+path).instantiate()
	var parts = []
	_gather(scene,Transform3D.IDENTITY,parts)
	if not texture.is_empty():
		if not _textures.has(texture):
			var mat = StandardMaterial3D.new()
			mat.albedo_texture = load(ROOT+texture)
			mat.roughness = 0.8
			_textures[texture] = mat
		for part in parts:
			for i in part["materials"].size(): part["materials"][i] = _textures[texture]
	scene.free()
	return parts

static func _bounds(parts: Array) -> AABB:
	var box: AABB = parts[0]["transform"] * parts[0]["mesh"].get_aabb()
	for part in parts: box = box.merge(part["transform"] * part["mesh"].get_aabb())
	return box

static func _merge(parts: Array, transform: Transform3D) -> ArrayMesh:
	var groups = {}
	for part in parts:
		for i in part["mesh"].get_surface_count():
			var material = part["materials"][i]
			var key = material.get_instance_id() if material != null else 0
			if not groups.has(key):
				var surface = SurfaceTool.new()
				surface.begin(Mesh.PRIMITIVE_TRIANGLES)
				surface.set_material(material)
				groups[key] = surface
			groups[key].append_from(part["mesh"],i,transform*part["transform"])
	var mesh = ArrayMesh.new()
	for surface in groups.values(): surface.commit(mesh)
	return mesh

static func make(kind: String, extent: float = 0.65) -> MeshInstance3D:
	if not _meshes.has(kind):
		var parts = _parts(SOURCES[kind],"botiquin/Texture/MedKit_Default.png" if kind == "health" else "")
		var bounds = _bounds(parts)
		var sc = 1.0 / maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
		var xf = Transform3D(Basis().scaled(Vector3.ONE*sc),-bounds.get_center()*sc)
		_meshes[kind] = _merge(parts,xf)
	var model = MeshInstance3D.new()
	model.name = "Modelo_"+kind
	model.mesh = _meshes[kind]
	model.scale = Vector3.ONE*extent
	model.visibility_range_end = 95.0
	model.visibility_range_end_margin = 10.0
	return model

static func truck() -> Node3D:
	if _truck.is_empty():
		var body = _parts("camion/Mesh/TruckBody.fbx","camion/TruckTex.png")
		var chassis = body.duplicate()
		body.append_array(_parts("camion/Mesh/TruckCovering.fbx","camion/TruckCOver.png"))
		body.append_array(_parts("camion/Mesh/TruckHeadlights.fbx","camion/TruckTex.png"))
		var wheels = []
		var all_parts = body.duplicate()
		for name in ["BLwheel","BRwheel","FLwheel","FRwheel","MLwheel","MRwheel"]:
			var parts = _parts("camion/Mesh/Truck"+name+".fbx","camion/TruckWheelTex.png")
			wheels.append(parts)
			all_parts.append_array(parts)
		var bounds = _bounds(all_parts)
		var sc = 5.8 / bounds.size.x
		var basis = Basis(Vector3.UP,-PI/2.0).scaled(Vector3.ONE*sc)
		var origin = -(basis * Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z))
		var xf = Transform3D(basis,origin)
		var floor_mesh = _merge(chassis,xf)
		var faces = floor_mesh.get_faces()
		var floor_height = 0.0
		for i in range(0,faces.size(),3):
			var hit = Geometry3D.ray_intersects_triangle(Vector3(0,1.9,1.4),Vector3.DOWN,faces[i],faces[i+1],faces[i+2])
			if hit!=null: floor_height=maxf(floor_height,hit.y)
		_truck["bed_height"] = floor_height
		_truck["body"] = _merge(body,xf)
		_truck["wheels"] = []
		for parts in wheels:
			var center = xf * _bounds(parts).get_center()
			_truck["wheels"].append({"mesh":_merge(parts,Transform3D(Basis.IDENTITY,-center)*xf),"center":center})
	var root = Node3D.new()
	root.name = "CamionMilitarVisual"
	var body_visual = MeshInstance3D.new()
	body_visual.mesh = _truck["body"]
	body_visual.name = "CarroceriaYCapota"
	root.add_child(body_visual)
	for data in _truck["wheels"]:
		var wheel = MeshInstance3D.new()
		wheel.mesh = data["mesh"]
		wheel.name = "Rueda"
		wheel.position = data["center"]
		wheel.add_to_group("cargo_truck_wheel")
		root.add_child(wheel)
	return root

static func cargo_bed_height() -> float:
	if _truck.is_empty():
		var temporary=truck()
		temporary.free()
	return float(_truck["bed_height"])
