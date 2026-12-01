extends RefCounted
## Salón con terraza y despacho, conectado a una avenida de la ciudad.
const CENTER = Vector3(435,0,-40)
const YAW = PI / 2.0
const ENTRY = Vector3(0,0.1,-31)
const TERRACE = Vector3(-29,0.1,12)
const EXIT = Vector3(0,0.1,-40)
const PRIVATE = Vector3(26,0.1,21)
const ROUTE = [Vector3(-4,0.1,-5),Vector3(-4,0.1,3),Vector3(8,0.1,3),Vector3(8,0.1,10),Vector3(26,0.1,10),PRIVATE]

static func world(local: Vector3) -> Vector3:
	return CENTER + Basis(Vector3.UP,YAW) * local

static func local(pos: Vector3) -> Vector3:
	return Basis(Vector3.UP,-YAW) * (pos-CENTER)

static func build(g) -> Node3D:
	g.no_build.append([CENTER,57.0])
	var root := Node3D.new()
	root.name = "SalonDeLaFiesta"
	g.add_child(root)
	root.position = CENTER
	root.rotation.y = YAW
	var stone = g.mat(Color("b7b2a4"))
	var dark = g.mat(Color("202d38"),0.65,0.2)
	var gold = g.mat(Color("b99b61"),0.45,0.65)
	var wood = g.mat(Color("523a30"))
	var glow = g.mat(Color("fff1c8"),0.6,0.0,true)
	var linen = g.mat(Color("ddd5c3"))
	var velvet = g.mat(Color("4c3449"))
	var leaf = g.mat(Color("3f614b"))
	var details := {}
	var cylinder := CylinderMesh.new()
	cylinder.top_radius=1.0
	cylinder.bottom_radius=1.0
	cylinder.height=1.0
	cylinder.radial_segments=10
	var sphere := SphereMesh.new()
	sphere.radial_segments=10
	sphere.rings=5
	box(g,root,Vector3(0,0.025,0),Vector3(72,0.05,68),stone,false)
	for x in [-36,36]: box(g,root,Vector3(x,0.8,0),Vector3(0.35,1.6,68),stone)
	box(g,root,Vector3(0,0.8,34),Vector3(72,1.6,0.35),stone)
	for x in [-23,23]: box(g,root,Vector3(x,0.8,-34),Vector3(26,1.6,0.35),stone)
	# Fachada con acceso central y un pasillo de servicio junto al jardín.
	for x in [-16,12]: box(g,root,Vector3(x,2.8,-8),Vector3(20,5.6,0.4),stone)
	box(g,root,Vector3(-2,5.2,-8),Vector3(8,0.8,0.4),stone)
	box(g,root,Vector3(-4,0.065,-16),Vector3(6,0.025,23),g.mat(Color("744c43")),false)
	for x in [-8,0]:
		box(g,root,Vector3(x,2.1,-9),Vector3(0.3,4.2,0.3),gold)
	box(g,root,Vector3(-4,4.4,-9),Vector3(9,0.25,2.8),dark,false)
	box(g,root,Vector3(-4,4.8,-8.3),Vector3(0.4,0.4,0.1),glow,false)
	g.Signs.board(g,root,Vector3(-4,4.6,-8.5),PI,"AURORA","Recepción privada","metal",0.65,"",false,false,false)
	# Salón principal. Los huecos de ambas paredes son puertas transitables.
	for z in [-4,15.5]: box(g,root,Vector3(-24,2.8,z),Vector3(0.4,5.6,9 if z<0 else 15),stone)
	for z in [0,19]: box(g,root,Vector3(16,2.8,z),Vector3(0.4,5.6,16 if z==0 else 10),stone)
	box(g,root,Vector3(-4,2.8,23),Vector3(40,5.6,0.4),stone)
	box(g,root,Vector3(-4,5.75,7.5),Vector3(41,0.3,32),dark)
	# Molduras, paños y cuadros dan profundidad sin añadir luces ni texturas grandes.
	for z in [-7.65,22.65]:
		box(g,root,Vector3(-4,4.5,z),Vector3(39,0.12,0.08),gold,false)
		box(g,root,Vector3(-4,0.25,z),Vector3(39,0.35,0.08),wood,false)
	for x in [-21,-12,5,13]:
		box(g,root,Vector3(x,2.5,22.65),Vector3(0.35,5,0.16),gold,false)
		box(g,root,Vector3(x+1.4,2.8,22.5),Vector3(1.7,2.2,0.12),gold,false)
		box(g,root,Vector3(x+1.4,2.8,22.4),Vector3(1.5,2,0.13),velvet,false)
	g.add_rain_zone(root.to_global(Vector3(-4,0,7.5)),Vector2(20.5,16),6.0,YAW)
	# Despacho privado, comunicado por el lateral del salón.
	box(g,root,Vector3(32,2.6,12),Vector3(0.4,5.2,24),stone)
	box(g,root,Vector3(24,2.6,24),Vector3(16,5.2,0.4),stone)
	box(g,root,Vector3(26,2.6,0),Vector3(12,5.2,0.4),stone)
	box(g,root,Vector3(24,5.4,12),Vector3(16.4,0.3,24.4),dark)
	g.add_rain_zone(root.to_global(Vector3(24,0,12)),Vector2(8.2,12.2),5.6,YAW)
	box(g,root,Vector3(20,1.1,17),Vector3(0.35,2.2,6),wood)
	box(g,root,Vector3(26,0.65,23),Vector3(5,1.3,1),wood)
	box(g,root,Vector3(28.8,0.7,21.5),Vector3(0.8,1.4,0.8),dark)
	box(g,root,Vector3(31.6,1.2,5),Vector3(0.4,2.4,6),wood)
	for z in [2.5,3.2,4,5,5.7,6.5,7.2]:
		box(g,root,Vector3(31.3,1.5,z),Vector3(0.35,0.7,0.35),velvet,false)
	box(g,root,Vector3(24.7,1.34,22.85),Vector3(1.1,0.04,0.65),linen,false)
	box(g,root,Vector3(27.3,1.6,23),Vector3(0.65,0.5,0.06),dark,false)
	box(g,root,Vector3(27.3,1.4,23),Vector3(0.08,0.3,0.15),gold,false)
	# Barra, mesas y jardín de la terraza.
	box(g,root,Vector3(-10,0.6,21),Vector3(14,1.2,1.2),wood)
	box(g,root,Vector3(-10,1.23,21),Vector3(14.2,0.08,1.4),dark)
	for x in [-16,-13,-10,-7,-4]:
		detail(details,cylinder,Vector3(x,1.45,21.1),Vector3(0.09,0.4,0.09),leaf)
		detail(details,cylinder,Vector3(x+0.45,1.36,20.75),Vector3(0.07,0.2,0.07),gold)
		box(g,root,Vector3(x,1.66,21.1),Vector3(0.07,0.06,0.07),gold,false)
	for pos in [Vector3(-15,0,4),Vector3(5,0,1),Vector3(-13,0,15),Vector3(4,0,17)]:
		box(g,root,pos+Vector3.UP*0.85,Vector3(2.8,0.12,2.2),linen)
		detail(details,cylinder,pos+Vector3.UP*0.42,Vector3(0.14,0.84,0.14),gold)
		box(g,root,pos+Vector3.UP*0.08,Vector3(1.6,0.1,1.3),dark,false)
		for x in [-1,1]:
			var seat:Vector3=pos+Vector3(x*1.8,0,0)
			box(g,root,seat+Vector3.UP*0.5,Vector3(0.8,0.12,0.8),velvet)
			box(g,root,seat+Vector3(x*0.34,0.95,0),Vector3(0.12,0.85,0.8),velvet)
			for z in [-0.3,0.3]:
				box(g,root,seat+Vector3(-0.26,0.25,z),Vector3(0.055,0.5,0.055),gold,false)
				box(g,root,seat+Vector3(0.26,0.25,z),Vector3(0.055,0.5,0.055),gold,false)
			detail(details,cylinder,pos+Vector3(x*0.8,0.94,0),Vector3(0.26,0.035,0.26),linen)
			detail(details,cylinder,pos+Vector3(x*0.8,1.03,0.55),Vector3(0.06,0.17,0.06),gold)
		detail(details,cylinder,pos+Vector3.UP*1.04,Vector3(0.1,0.25,0.1),gold)
		detail(details,sphere,pos+Vector3.UP*1.2,Vector3(0.07,0.11,0.07),glow)
	# Escenario y altavoces, fuera de las rutas de entrada y sigilo.
	box(g,root,Vector3(-16,0.16,-6.0),Vector3(6,0.3,3),wood)
	for x in [-19.3,-12.7]:
		box(g,root,Vector3(x,0.9,-6.0),Vector3(0.8,1.8,0.7),dark)
		box(g,root,Vector3(x,1.9,-6.0),Vector3(0.6,0.5,0.5),dark,false)
	# Iluminarias de techo con piezas compartidas en MultiMesh.
	for x in [-17,7]:
		for z in [-2,15]:
			detail(details,cylinder,Vector3(x,5.2,z),Vector3(0.035,0.8,0.035),gold)
			detail(details,cylinder,Vector3(x,4.85,z),Vector3(0.9,0.08,0.9),gold)
			for offset in [Vector3(-0.65,0,0),Vector3(0.65,0,0),Vector3(0,0,-0.65),Vector3(0,0,0.65)]:
				detail(details,sphere,Vector3(x,4.75,z)+offset,Vector3(0.2,0.26,0.2),glow)
	for z in [-4,3,10,17,24]:
		box(g,root,Vector3(-34,0.7,z),Vector3(0.18,1.4,0.18),gold)
	box(g,root,Vector3(-34,1.25,10),Vector3(0.18,0.15,29),gold)
	for x in [-29,29]:
		for z in [-23,-14]:
			box(g,root,Vector3(x,0.5,z),Vector3(2.2,1,2.2),stone)
			box(g,root,Vector3(x,1.2,z),Vector3(2.6,1.2,2.6),leaf,false)
	for z in [0,22]:
		box(g,root,Vector3(-32,0.45,z),Vector3(1,0.9,2),wood)
		detail(details,sphere,Vector3(-32,1.4,z),Vector3(1.3,1.6,1.3),leaf)
	box(g,root,Vector3(-33,0.5,17),Vector3(1,0.15,3.8),wood)
	box(g,root,Vector3(-33.4,1.0,17),Vector3(0.12,1.1,3.8),wood)
	for x in [-17,7]:
		for z in [-2,15]:
			box(g,root,Vector3(x,5.25,z),Vector3(3.5,0.12,0.5),glow,false)
			light(root,Vector3(x,4.7,z),Color("fff0d6"),3.1,18)
	light(root,Vector3(25,4.6,16),Color("fff0df"),3.2,18)
	light(root,Vector3(-29,3.5,12),Color("e6efff"),2.5,20)
	for x in [-9,3]: light(root,Vector3(x,3.7,-17),Color("ffe4b9"),3.0,21)
	for group in details.values():
		var multi:=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=group.mesh
		multi.instance_count=group.transforms.size()
		for i in group.transforms.size(): multi.set_instance_transform(i,group.transforms[i])
		var visual:=MultiMeshInstance3D.new()
		visual.multimesh=multi
		visual.material_override=group.material
		root.add_child(visual)
	return root

static func detail(groups:Dictionary,mesh:Mesh,pos:Vector3,dimensions:Vector3,material:Material):
	var key:=str(mesh.get_instance_id())+":"+str(material.get_instance_id())
	if not groups.has(key): groups[key]={"mesh":mesh,"material":material,"transforms":[]}
	groups[key].transforms.append(Transform3D(Basis().scaled(dimensions),pos))

static func box(g,root:Node3D,pos:Vector3,size:Vector3,material:Material,solid:=true):
	return g.add_box(root,pos,size,material,solid)

static func light(root:Node3D,pos:Vector3,color:Color,energy:float,radius:float):
	var node := OmniLight3D.new()
	root.add_child(node)
	node.position=pos
	node.light_color=color
	node.light_energy=energy
	node.omni_range=radius
	node.omni_attenuation=1.0
	node.shadow_enabled=false
	node.distance_fade_enabled=true
	node.distance_fade_begin=65
	node.distance_fade_length=25
