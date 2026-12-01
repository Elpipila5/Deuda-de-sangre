extends RefCounted
## Tanque detallado en dos mallas: carrocería y torreta. Comparte geometría, no los tintes de daño.
const Kit = preload("res://vehicle_kit.gd")
static var _body = {}
static var _turret = {}
static func _box(spec: Array, key: String, pos: Vector3, size: Vector3, rotation: Vector3 = Vector3.ZERO):
	spec.append(["box",key,pos.x,pos.y,pos.z,size.x,size.y,size.z,rotation.x,rotation.y,rotation.z])
static func _cyl(spec: Array,key: String,pos: Vector3,radius: float,height: float,axis: String="y",segments: int=12):
	spec.append(["cyl",key,pos.x,pos.y,pos.z,radius,radius,height,axis,segments])
static func _build():
	var body = []
	_box(body,"olive",Vector3(0,0.96,0),Vector3(3.05,0.88,5.35))
	_box(body,"metal",Vector3(0,0.46,0),Vector3(2.8,0.42,5.4))
	_box(body,"olive",Vector3(0,1.22,-2.65),Vector3(2.9,0.46,0.64),Vector3(-32,0,0))
	_box(body,"body",Vector3(0,1.42,0.4),Vector3(2.95,0.16,4.3))
	for x in [-1.71,1.71]:
		_box(body,"tire",Vector3(x,0.58,0),Vector3(0.72,1.06,5.95))
		for z in [-2.45,-1.65,-0.83,0.0,0.83,1.65,2.45]:
			_cyl(body,"metal",Vector3(x,0.60,z),0.47,0.82,"x")
			_cyl(body,"body",Vector3(x+signf(x)*0.425,0.60,z),0.28,0.045,"x")
			_cyl(body,"metal_light",Vector3(x+signf(x)*0.45,0.60,z),0.10,0.055,"x",8)
		for i in 18:
			var z = -2.75+i*0.325
			for y in [0.07,1.10]: _box(body,"metal",Vector3(x,y,z),Vector3(0.81,0.12,0.20))
		for z in [-2.99,2.99]:
			for y in [0.30,0.60,0.90]: _box(body,"metal",Vector3(x,y,z),Vector3(0.81,0.18,0.10))
		_box(body,"olive",Vector3(x,1.35,0.2),Vector3(0.85,0.18,5.65))
		for i in 5: _box(body,"body",Vector3(x+signf(x)*0.39,1.01,-2.05+i*1.02),Vector3(0.10,0.62,0.9))
		_box(body,"hl",Vector3(x*0.72,1.15,-2.94),Vector3(0.29,0.19,0.075))
		_box(body,"tl",Vector3(x*0.72,1.20,2.76),Vector3(0.19,0.10,0.06))
	for i in 7: _box(body,"trim",Vector3(-0.72+i*0.24,1.53,2.0),Vector3(0.10,0.045,0.72))
	for x in [-0.85,0.85]:
		_cyl(body,"olive",Vector3(x,1.35,2.70),0.26,1.15,"x")
		_box(body,"metal",Vector3(x,1.30,-2.98),Vector3(0.18,0.15,0.13))
	_body = Kit.build(body)
	var turret = []
	_box(turret,"olive",Vector3.ZERO,Vector3(2.3,0.64,2.55))
	_box(turret,"body",Vector3(0,0.10,-1.12),Vector3(2.12,0.56,0.50),Vector3(-20,0,0))
	for x in [-1.13,1.13]: _box(turret,"body",Vector3(x,0.04,0.0),Vector3(0.24,0.63,2.1),Vector3(0,0,-signf(x)*17))
	_cyl(turret,"metal",Vector3(0,-0.39,0.05),1.15,0.16)
	_cyl(turret,"olive",Vector3(0.62,0.42,0.45),0.43,0.16)
	_cyl(turret,"metal",Vector3(-0.60,0.42,0.6),0.28,0.14)
	_box(turret,"trim",Vector3(0.62,0.57,0.43),Vector3(0.34,0.14,0.20))
	_box(turret,"glass",Vector3(0.62,0.60,0.31),Vector3(0.23,0.07,0.04))
	_box(turret,"olive",Vector3(0,0.09,-1.30),Vector3(0.64,0.57,0.56))
	_cyl(turret,"metal",Vector3(0,0.10,-2.6),0.14,3.6,"z")
	_cyl(turret,"olive",Vector3(0,0.10,-1.95),0.22,0.8,"z")
	_cyl(turret,"metal_light",Vector3(0,0.10,-4.28),0.18,0.30,"z")
	_cyl(turret,"trim",Vector3(0,0.10,-4.46),0.125,0.03,"z")
	for x in [-1.24,1.24]:
		for i in 3: _cyl(turret,"metal",Vector3(x,0.16,-0.55+i*0.25),0.075,0.31,"x",8)
	for x in [-0.9,0.9]:
		_box(turret,"trim",Vector3(x,0.36,1.05),Vector3(0.12,0.12,0.12))
		turret.append(["beam","metal",x,0.40,1.05,x+0.08,1.6,1.12,0.023,0.023])
	_turret = Kit.build(turret)
static func _instance(data: Dictionary, materials: Array) -> MeshInstance3D:
	var visual = MeshInstance3D.new()
	visual.mesh = data["mesh"]
	for i in data["mats"].size():
		var key = data["mats"][i]
		var material = (Kit.mat("olive") if key == "body" else Kit.mat(key)).duplicate()
		if key == "body": material.albedo_color = Color("424e34")
		visual.set_surface_override_material(i,material)
		materials.append(material)
	return visual
static func install(body: Node3D, turret: Node3D, materials: Array):
	if _body.is_empty(): _build()
	var hull = _instance(_body,materials)
	hull.name = "BlindajeYOrugas"
	body.add_child(hull)
	var tower = _instance(_turret,materials)
	tower.name = "TorretaDetallada"
	turret.add_child(tower)
