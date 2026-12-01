extends RefCounted

const Signs=preload("res://signs.gd")
## Nueve recintos transitables, reservados antes de generar árboles y rocas.
## El frente de cada recinto mira hacia la ciudad. Las posiciones son locales.
const SITES = {
	"zen": [
		{"nombre":"Depósito del noroeste", "centro":Vector3(-445,0,-300), "giro":-PI/2},
		{"nombre":"Bodega del camino viejo", "centro":Vector3(-445,0,360), "giro":-PI/2},
		{"nombre":"Almacén del sur", "centro":Vector3(80,0,465), "giro":0.0}],
	"llaves": [
		{"nombre":"Mansión Las Palmas", "centro":Vector3(450,0,350), "giro":PI/2},
		{"nombre":"Mansión del Mirador", "centro":Vector3(-445,0,-465), "giro":-PI/2},
		{"nombre":"Quinta Los Cedros", "centro":Vector3(-260,0,470), "giro":0.0}],
	"carnicero": [
		{"nombre":"Refugio del norte", "centro":Vector3(-100,0,-465), "giro":PI},
		{"nombre":"Rancho La Herradura", "centro":Vector3(240,0,465), "giro":0.0},
		{"nombre":"Escondite del camino del este", "centro":Vector3(470,0,-210), "giro":PI/2}]
}

static func get_site(id:String,index:int)->Dictionary:
	return SITES[id][clampi(index,0,SITES[id].size()-1)]

static func point(id:String,index:int,local:Vector3)->Vector3:
	var site:Dictionary=get_site(id,index)
	return site["centro"]+Basis(Vector3.UP,float(site["giro"]))*local

static func objective(id:String,index:int)->Vector3:
	return point(id,index,Vector3(18,0.08,10) if id=="llaves" else Vector3(0,0.08,13))

static func keys(index:int)->Vector3:
	return point("llaves",index,Vector3(-10,0.94,14))

static func guard_posts(id:String,index:int)->Array:
	var local:Array=[Vector3(-18,0.08,-19),Vector3(18,0.08,-19),Vector3(-9,0.08,-4),Vector3(9,0.08,-4)]
	if id=="llaves":local=[Vector3(-20,0.08,-18),Vector3(20,0.08,-18),Vector3(-22,0.08,-4),Vector3(18,0.08,-5)]
	if id=="carnicero":local.append(Vector3(9,0.08,12))
	var result:Array=[]
	for pos in local:
		result.append([point(id,index,pos),point(id,index,pos+Vector3(2.5,0,0))])
	return result

static func build(g)->void:
	for id in SITES:
		for index in SITES[id].size():
			var site:Dictionary=get_site(id,index)
			var center:Vector3=site["centro"]
			g.no_build.append([center,58.0])
			var root:=Node3D.new()
			root.name="Recinto_"+id+"_"+str(index)
			g.add_child(root)
			root.position=center
			root.rotation.y=float(site["giro"])
			_box(g,root,Vector3(0,0.015,0),Vector3(72,0.03,64),Color("686658"),false)
			_perimeter(g,root,id=="llaves")
			_sign(g,root,site["nombre"],Vector3(10,2.7,-32.2))
			if id=="llaves":_mansion(g,root,index)
			else:_depot(g,root,id,index)

static func _box(g,root:Node3D,pos:Vector3,size:Vector3,color:Color,solid:bool=true):
	return g.add_box(root,pos,size,g.mat(color,0.87),solid)

static func _perimeter(g,root:Node3D,mansion:bool)->void:
	var color:=Color("c8bca5") if mansion else Color("61676a")
	for x in [-36,36]:_box(g,root,Vector3(x,1.6,0),Vector3(0.5,3.2,64),color)
	_box(g,root,Vector3(0,1.6,32),Vector3(72,3.2,0.5),color)
	for x in [-21,21]:_box(g,root,Vector3(x,1.6,-32),Vector3(30,3.2,0.5),color)
	for x in [-6,6]:_box(g,root,Vector3(x,2,-32),Vector3(0.8,4,0.8),color)
	for x in [-36,-24,-12,12,24,36]:
		_box(g,root,Vector3(x,1.8,32),Vector3(0.9,3.6,0.9),color.darkened(0.15))
	for z in [-32,-16,0,16]:
		for x in [-36,36]:_box(g,root,Vector3(x,1.8,z),Vector3(0.9,3.6,0.9),color.darkened(0.15))
	_box(g,root,Vector3(0,0.04,-26),Vector3(11,0.03,36),Color("383b3e"),false)

static func _room(g,root:Node3D,c:Vector3,w:float,d:float,h:float,door:float,color:Color,warm := false)->void:
	g.add_rain_zone(root.to_global(Vector3(c.x,0,c.z)),Vector2(w*0.5+0.35,d*0.5+0.35),h+0.35,root.global_rotation.y)
	_box(g,root,c+Vector3(0,0.04,0),Vector3(w,0.03,d),Color("a49d8e"),false)
	_box(g,root,c+Vector3(0,h/2,d/2),Vector3(w,h,0.4),color)
	for x in [-w/2,w/2]:_box(g,root,c+Vector3(x,h/2,0),Vector3(0.4,h,d),color)
	var seg:float=(w-door)/2.0
	for sign_value in [-1,1]:
		_box(g,root,c+Vector3(sign_value*(door/2+seg/2),h/2,-d/2),Vector3(seg,h,0.4),color)
	_box(g,root,c+Vector3(0,h-0.55,-d/2),Vector3(door,1.1,0.4),color)
	_box(g,root,c+Vector3(0,h+0.15,0),Vector3(w+0.7,0.3,d+0.7),Color("41454d"))
	var tint := Color("fff0da") if warm else Color("f2f7ff")
	var housing: Material = g.mat(Color("474b4b"), 0.7, 0.25)
	var lens: Material = g.mat(tint, 0.55, 0.0, true)
	var spacing := Vector3.RIGHT * w * 0.25 if w >= d else Vector3.BACK * d * 0.25
	for offset in [-spacing, spacing]:
		var mount: Vector3 = c + Vector3.UP * (h - 0.1) + offset
		var width := 1.1 if warm else 2.2
		g.add_box(root, mount, Vector3(width + 0.2, 0.2, 0.48), housing, false)
		g.add_box(root, mount + Vector3.DOWN * 0.13, Vector3(width, 0.08, 0.35), lens, false)
		var indoor := OmniLight3D.new()
		indoor.light_color = tint
		indoor.light_energy = 3.2
		indoor.omni_attenuation = 1.0
		indoor.omni_range = maxf(18.0, maxf(w, d) * 0.75)
		_install_lamp(g, root, indoor, mount + Vector3.DOWN * 0.37)

	var porch := c + Vector3(w * 0.16, h - 0.65, -d * 0.5 - 0.32)
	g.add_box(root, porch, Vector3(1.08, 0.4, 0.25), housing, false)
	g.add_box(root, porch + Vector3(0, -0.035, -0.14), Vector3(0.88, 0.27, 0.08), lens, false)
	var flood := SpotLight3D.new()
	flood.light_color = Color("fff0d6")
	flood.light_energy = 6.0
	flood.spot_range = 40.0
	flood.spot_angle = 66.0
	flood.spot_attenuation = 0.9
	flood.rotation.x = deg_to_rad(-26.0)
	_install_lamp(g, root, flood, porch + Vector3(0, -0.12, -0.24))

static func _install_lamp(g, root: Node3D, light: Light3D, pos: Vector3) -> void:
	light.position = pos
	light.shadow_enabled = false
	light.light_volumetric_fog_energy = 0.0
	light.distance_fade_enabled = true
	light.distance_fade_begin = 52.0
	light.distance_fade_length = 18.0
	root.add_child(light)
	g.mission_lamp_positions.append(light.global_position)

static func _mansion(g,root:Node3D,index:int)->void:
	var color:Color=[Color("ded4bd"),Color("c5cfce"),Color("d4c0b0")][index]
	_room(g,root,Vector3(-10,0,10),30,22,5.2,3.4,color,true)
	_room(g,root,Vector3(18,0,10),16,22,4.5,9.0,color)
	# Segunda planta, columnas, ventanas, mesa interior con las llaves y jardín.
	_box(g,root,Vector3(-10,7.2,12),Vector3(25,3.5,15),color)
	_box(g,root,Vector3(-10,9,12),Vector3(26,0.25,16),Color("403e43"))
	for x in [-18,-10,-2]:
		_box(g,root,Vector3(x,7.2,4.46),Vector3(3,1.8,0.06),Color("526b7e"),false)
	for x in [-13.2,-6.8]:_box(g,root,Vector3(x,2.1,-3),Vector3(0.55,4.2,0.55),color)
	_box(g,root,Vector3(-10,0.45,14),Vector3(2.5,0.9,1.3),Color("624a38"))
	_box(g,root,Vector3(-20,0.5,15),Vector3(2,1,4),Color("704a4b"))
	_box(g,root,Vector3(-20.8,1.05,15),Vector3(0.35,1.3,4),Color("704a4b"))
	_box(g,root,Vector3(-10,0.07,9),Vector3(7,0.02,6),Color("6d534f"),false)
	_box(g,root,Vector3(-23,1.5,20),Vector3(2.5,3,0.6),Color("594638"))
	for y in [0.5,1.2,1.9,2.6]:
		_box(g,root,Vector3(-23,y,19.6),Vector3(2.4,0.12,0.5),Color("c5bba1"),false)
	for x in [-20,-1]:
		_box(g,root,Vector3(x,2.5,-1.23),Vector3(3.8,2.4,0.08),Color("425b70"),false)
		_box(g,root,Vector3(x,2.5,-1.30),Vector3(0.15,2.4,0.05),color,false)
		_box(g,root,Vector3(x,2.5,-1.30),Vector3(3.8,0.15,0.05),color,false)
	for x in [-27,28]:
		_box(g,root,Vector3(x,0.35,-20),Vector3(6,0.7,9),Color("728b59"))
	for x in [-31,31]:
		for z in [-26,-11,26]:_tree(g,root,Vector3(x,0,z))
	# Cada fachada tiene un acento diferente sin alterar los accesos jugables.
	if index==0:
		_box(g,root,Vector3(-18,0.13,-25),Vector3(12,0.25,5),Color("d9d0b9"))
		g.add_box(root,Vector3(-18,0.27,-25),Vector3(10.5,0.04,3.5),g.water_mat,false)
	elif index==1:
		for x in [-17,-10]:_box(g,root,Vector3(x,0.7,-26),Vector3(2.5,1.4,2.5),Color("476b42"))
	else:
		_box(g,root,Vector3(-17,0.45,-25),Vector3(7,0.9,4),Color("b8b7af"))
		_box(g,root,Vector3(-17,1.2,-25),Vector3(1,1.5,1),Color("c9c9be"))
	_box(g,root,Vector3(18,0.05,-13),Vector3(11,0.03,26),Color("48494a"),false)
	_sign(g,root,"COCHERA",Vector3(18,3.8,-1.3))
	_sign(g,root,"RESIDENCIA",Vector3(-10,4.3,-1.3))

static func _depot(g,root:Node3D,id:String,index:int)->void:
	var color:Color=[Color("7b8c91"),Color("958979"),Color("788579")][index]
	_room(g,root,Vector3(0,0,13),32,22,5.5,13,color,id=="carnicero")
	for x in [-25,25]:
		_box(g,root,Vector3(x,1.4,7),Vector3(7,2.8,16),Color("674947") if x<0 else Color("425c69"))
		for z in range(0,15,2):
			_box(g,root,Vector3(x,1.4,float(z)),Vector3(7.08,2.86,0.1),Color("8d9895"),false)
	for x in [-15,15]:
		_box(g,root,Vector3(x,0.55,-10),Vector3(5,1.1,0.8),Color("9a998b"))
	for x in [-12,12]:
		_box(g,root,Vector3(x,0.65,20),Vector3(3,1.3,2.5),Color("876c4a"))
	for x in [-12,12]:
		_box(g,root,Vector3(x,4.1,1.7),Vector3(4,1.1,0.06),Color("424c50"),false)
	for x in [-28,28]:
		for z in [-25,-22]:
			_box(g,root,Vector3(x,0.55,z),Vector3(2,1.1,2),Color("80684c"))
			_box(g,root,Vector3(x,1.12,z),Vector3(2.05,0.1,2.05),Color("b6a183"),false)
	if id=="carnicero":
		_box(g,root,Vector3(-10,0.45,13),Vector3(2.5,0.9,4),Color("795947"))
		_box(g,root,Vector3(-10,0.93,13),Vector3(0.6,0.08,0.8),Color("d6ceac"),false)
		_sign(g,root,"ZONA RESTRINGIDA",Vector3(-21,2,-32.3))
	else:
		_sign(g,root,"CARGA Y DESCARGA",Vector3(-21,2,-32.3))
	_sign(g,root,"DEPÓSITO" if id=="zen" else "PROPIEDAD PRIVADA",Vector3(0,4.8,1.7))

static func _tree(g,root:Node3D,pos:Vector3)->void:
	_box(g,root,pos+Vector3.UP*1.7,Vector3(0.4,3.4,0.4),Color("6a5240"))
	var mesh:=SphereMesh.new()
	mesh.radius=1.7
	mesh.height=3.4
	mesh.radial_segments=8
	mesh.rings=4
	var leaves:=MeshInstance3D.new()
	leaves.mesh=mesh
	leaves.material_override=g.mat(Color("416e4e"),0.95)
	leaves.position=pos+Vector3.UP*3.7
	root.add_child(leaves)

static func _sign(g,root:Node3D,title:String,pos:Vector3)->void:
	var style:="stencil"
	var icon:=""
	var sub:=""
	match title.to_upper():
		"ZONA RESTRINGIDA","PROPIEDAD PRIVADA":
			style="warn";icon="warn"
		"COCHERA":
			style="wood";icon="arrow"
		"RESIDENCIA":
			style="wood";icon="house"
		"CARGA Y DESCARGA","DEPÓSITO":
			style="metal";icon="arrow"
		_:
			sub="Acceso restringido"
	Signs.board(g,root,pos,PI,title,sub,style,0.8,icon,false,false,false)
