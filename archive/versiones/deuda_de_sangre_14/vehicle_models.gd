extends RefCounted
## Modelos aportados T-62 y Ka-52, con torreta y rotores independientes y mallas compartidas.
const Geometry = preload("res://supply_models.gd")
const BASE = "res://assets/vehiculos_nuevos/"
const TURRET_PARTS = ["bone37_130","bone46_135","bone47_138","bone48_140","bone52_154"]
static var _tank = {}
static var _heli = {}

static func _collect(node: Node, parent: Transform3D, role: String, groups: Dictionary, selectors: Dictionary):
	var xf = parent*node.transform if node is Node3D else parent
	if selectors.has(str(node.name)): role=selectors[str(node.name)]
	if node is MeshInstance3D and node.mesh != null:
		groups[role].append({"mesh":node.mesh,"transform":xf,"materials":Geometry._materials(node)})
	for child in node.get_children(): _collect(child,xf,role,groups,selectors)

static func _instance(mesh: ArrayMesh, materials: Array, name: String) -> MeshInstance3D:
	var visual = MeshInstance3D.new()
	visual.mesh = mesh
	visual.name = name
	for i in mesh.get_surface_count():
		var material = mesh.surface_get_material(i)
		if material != null:
			var owned = material.duplicate()
			visual.set_surface_override_material(i,owned)
			materials.append(owned)
	return visual

static func install_tank(parent: Node3D, materials: Array) -> Dictionary:
	if _tank.is_empty():
		var source = load(BASE+"t62/scene.gltf").instantiate()
		var groups = {"body":[],"turret":[]}
		var selectors = {}
		for name in TURRET_PARTS: selectors[name]="turret"
		_collect(source,Transform3D.IDENTITY,"body",groups,selectors)
		# El casco y las piezas móviles mantienen las conversiones de ejes del original.
		var all = groups.body.duplicate();all.append_array(groups.turret)
		var box = Geometry._bounds(all)
		var hull_box = Geometry._bounds(groups.body)
		var scale_value = 6.0/hull_box.size.z
		var xf = Transform3D(Basis().scaled(Vector3.ONE*scale_value),-Vector3(hull_box.get_center().x,box.position.y,hull_box.get_center().z)*scale_value)
		var pivot = xf*Vector3(-0.296875,1.446875,-0.809375)
		_tank["body"] = Geometry._merge(groups.body,xf)
		_tank["turret"] = Geometry._merge(groups.turret,Transform3D(Basis.IDENTITY,-pivot)*xf)
		_tank["pivot"] = pivot
		_tank["muzzle"] = xf*Vector3(-0.2875,1.39375,-6.785)-pivot
		source.free()
	parent.add_child(_instance(_tank.body,materials,"BlindajeYOrugas"))
	var turret = Node3D.new()
	turret.name = "TorretaT62"
	turret.position = _tank.pivot
	parent.add_child(turret)
	turret.add_child(_instance(_tank.turret,materials,"TorretaDetallada"))
	var muzzle = Node3D.new()
	muzzle.name = "SalidaDelCanon"
	muzzle.position = _tank.muzzle
	turret.add_child(muzzle)
	return {"turret":turret,"muzzle":muzzle}

static func _rotor_radius(parts: Array, xf: Transform3D, pivot: Vector3) -> float:
	var radius = 0.0
	for part in parts:
		for vertex in part.mesh.get_faces():
			var point: Vector3 = xf*part.transform*vertex-pivot
			radius=maxf(radius,Vector2(point.x,point.z).length())
	return radius

static func install_heli(parent: Node3D, materials: Array) -> Dictionary:
	if _heli.is_empty():
		var source = load(BASE+"ka52/scene.gltf").instantiate()
		var groups = {"body":[],"lower":[],"upper":[]}
		_collect(source,Transform3D.IDENTITY,"body",groups,{"bone20_42":"lower","bone24_47":"upper"})
		var body_box = Geometry._bounds(groups.body)
		var all = groups.body.duplicate();all.append_array(groups.lower);all.append_array(groups.upper)
		var box = Geometry._bounds(all)
		var scale_value = 9.2/body_box.size.z
		var xf = Transform3D(Basis().scaled(Vector3.ONE*scale_value),-Vector3(0.0,box.position.y,1.125)*scale_value)
		_heli["body"] = Geometry._merge(groups.body,xf)
		for key in ["lower","upper"]:
			var bb = Geometry._bounds(groups[key])
			var pivot = xf*Vector3(0,bb.get_center().y,1.125)
			_heli[key] = Geometry._merge(groups[key],Transform3D(Basis.IDENTITY,-pivot)*xf)
			_heli[key+"_pivot"] = pivot
			_heli[key+"_radius"] = _rotor_radius(groups[key],xf,pivot)
		source.free()
	parent.add_child(_instance(_heli.body,materials,"FuselajeKa52"))
	var rotors = {}
	for key in ["lower","upper"]:
		var rotor = Node3D.new()
		rotor.name = "RotorCoaxial_"+key
		rotor.position = _heli[key+"_pivot"]
		parent.add_child(rotor)
		rotor.add_child(_instance(_heli[key],materials,"Palas"))
		rotors[key]=rotor
	rotors["lower_radius"]=_heli.lower_radius
	rotors["upper_radius"]=_heli.upper_radius
	return rotors
