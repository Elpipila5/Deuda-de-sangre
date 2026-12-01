extends Node3D
## Decorados por contacto. Cajas agrupadas por material; sólo los actores se animan.
const Actor = preload("res://cinematicas/actor.gd")
const Kit = preload("res://vehicle_kit.gd")
var camera: Camera3D
var actors: Dictionary = {}
var shots: Dictionary = {}
var goal_position: Vector3
var goal_look: Vector3
var look_point: Vector3
var goal_fov = 48.0
var elapsed = 0.0
var materials = {}
var boxes = {}
var cylinders = {}
var theme = ""
var prop_groups: Array[String] = []
var decoration_instances = 0

func build(id: String, accent: Color) -> void:
	theme = id
	if get_world_3d().environment == null:
		var world_environment = WorldEnvironment.new()
		var environment = Environment.new()
		environment.background_mode = Environment.BG_COLOR
		environment.background_color = Color("101521")
		environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		environment.ambient_light_color = Color.WHITE
		environment.ambient_light_energy = 0.38
		environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		world_environment.environment = environment
		add_child(world_environment)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55,-28,0)
	sun.light_color = Color.WHITE
	sun.light_energy = 0.60
	sun.shadow_enabled = true
	add_child(sun)
	# Rostros iluminados con blanco: los acentos quedan en el fondo.
	_light(Vector3(-1.8,3.1,2.6), Color.WHITE, 1.3, 9)
	_light(Vector3(3.2,2.8,1.5), Color("ecf1ff"), 0.75, 7)
	_light(Vector3(0,3.2,-2.8), Color.WHITE, 0.50, 6)
	_box(Vector3(0,-0.10,0), Vector3(15,0.2,17), Color("30353b"))
	var wall = Color("3a4145") if id == "llaves" else Color("252d32")
	_box(Vector3(0,2.1,-4.8), Vector3(14.2,4.2,0.22), wall)
	for x in [-7,7]:
		_box(Vector3(x,2.1,-0.6), Vector3(0.22,4.2,8.4), wall)
		_box(Vector3(x,0.16,-0.6), Vector3(0.29,0.32,8.5), Color("171e22"))
	for z in [-4.5,-1.3,2.1]:
		_box(Vector3(0,3.9,z), Vector3(14,0.17,0.13), Color("141c22"))
		_box(Vector3(-1.3,3.72,z), Vector3(2.6,0.045,0.16), Color("dcecf0"), true)
	if id == "llaves": _garage(accent)
	elif id == "zen": _lounge(accent)
	else: _backroom(accent)
	_flush_boxes()
	for who in ["moisex",id]:
		var actor = Actor.new()
		add_child(actor)
		actor.setup(who)
		actor.position = Vector3(-0.95 if who == "moisex" else 0.95,0,0.15)
		actor.look_at(Vector3(0,0,0.15),Vector3.UP,true)
		actors[who] = actor
	camera = Camera3D.new()
	camera.near = 0.04
	camera.far = 60
	add_child(camera)
	shots = {
		"general": [Vector3(0.2,1.85,5.4),Vector3(0,1.28,-0.75),51.0],
		"contacto": [Vector3(-0.75,1.55,2.45),Vector3(0.92,1.28,0.15),39.0],
		"moisex": [Vector3(0.75,1.55,2.45),Vector3(-0.92,1.28,0.15),39.0],
		"detalle": [Vector3(-2.5,2.1,4.9),Vector3(0.8,1.1,-1.3),52.0]}
	set_shot("general",true)

func _garage(accent: Color):
	prop_groups.assign(["Elevador y auto", "Herramientas", "Repuestos", "Banco de trabajo"])
	# Suelo de taller, bahía amarilla y portón enrollable.
	for x in range(-6,7): _box(Vector3(x,0.007,-0.5),Vector3(0.018,0.012,7.8),Color("41484c"))
	for z in range(-4,4): _box(Vector3(0,0.008,z),Vector3(13,0.012,0.018),Color("41484c"))
	for x in [2.45,5.6]: _box(Vector3(x,0.024,-1.5),Vector3(0.065,0.025,4.9),accent)
	for z in [-3.95,0.95]: _box(Vector3(4.0,0.025,z),Vector3(3.2,0.025,0.065),accent)
	_box(Vector3(3.9,1.75,-4.60),Vector3(5.2,3.3,0.12),Color("49545a"))
	for row in 15: _box(Vector3(3.9,0.23+row*0.21,-4.51),Vector3(5.2,0.035,0.05),Color("27343a"))
	_sign("EL LLAVES / SERVICIO",Vector3(-2.7,3.16,-4.55),accent,48)
	_sign("AJUSTE · MOTOR · SUSPENSIÓN",Vector3(-2.7,2.78,-4.54),Color("d8dee0"),24)
	for x in [2.4,5.55]:
		_box(Vector3(x,1.4,-1.5),Vector3(0.25,2.8,0.3),Color("b24535"))
		_box(Vector3(x,0.14,-1.5),Vector3(0.6,0.26,0.8),Color("242c34"))
		_box(Vector3(x,0.85,-1.5),Vector3(1.6,0.10,0.22),Color("5b6266"))
	var car = Kit.instance("car_coupe", {"body": _material(Color("667c87"))})
	car.name = "AutoEnElevador"
	car.position = Vector3(4,0.85,-1.65)
	add_child(car)
	for x in [3.12,4.88]:
		for z in [-3.05,-0.25]:
			var wheel = Kit.instance("wheel")
			wheel.position = Vector3(x,1.23,z)
			if x < 4: wheel.rotation.y = PI
			add_child(wheel)
	# Tablero de herramientas con llaves y destornilladores.
	_box(Vector3(-3.3,1.88,-4.57),Vector3(4.4,1.25,0.08),Color("262b2f"))
	for row in 5:
		for col in 17: _box(Vector3(-5.3+col*0.24,1.4+row*0.22,-4.51),Vector3(0.025,0.025,0.012),Color("657076"))
	for i in 8:
		var x = -4.9+i*0.43
		var length = 0.25+(i%3)*0.10
		_box(Vector3(x,1.92,-4.43),Vector3(0.045,length,0.04),Color("aeb7ba"))
		for dx in [-0.048,0.048]: _box(Vector3(x+dx,1.92+length*0.5,-4.43),Vector3(0.032,0.09,0.04),Color("aeb7ba"))
	_bench(Vector3(-3.3,0,-3.8),Vector3(4.6,0.12,1.2),Color("776044"))
	_box(Vector3(-2.25,1.03,-3.6),Vector3(0.42,0.22,0.30),Color("46586b"))
	_box(Vector3(-2.25,1.19,-3.6),Vector3(0.56,0.06,0.30),Color("98a2a3"))
	_box(Vector3(-4.15,0.18,-3.9),Vector3(1.1,0.25,0.72),Color("1a2529"))
	# Caja roja con cajones, latas y estantería de neumáticos.
	_box(Vector3(-5.6,0.56,-1.9),Vector3(1.0,1.0,0.68),Color("932e32"))
	for row in 5: _box(Vector3(-5.6,0.24+row*0.16,-1.55),Vector3(0.84,0.028,0.026),Color("c1c7c5"))
	for x in [-6.6,-4.8]: _box(Vector3(x,1.25,0.5),Vector3(0.10,2.5,0.12),Color("323a42"))
	for y in [0.32,1.40]:
		_box(Vector3(-5.7,y,0.5),Vector3(2.0,0.12,0.85),Color("444e55"))
		for i in 3:
			var tire = Kit.instance("wheel")
			tire.position = Vector3(-6.3+i*0.60,y+0.42,0.5)
			tire.rotation.y = PI/2
			add_child(tire)
	for i in 4: _cylinder(Vector3(-4.8+i*0.35,1.05,-3.8),0.10,0.28,Color("c19a37") if i%2==0 else Color("6e91a0"))
	_sign("NO FIADO",Vector3(-5.9,2.5,-4.5),Color("e4d6a7"),28)

func _lounge(accent: Color):
	prop_groups.assign(["Sala y alfombra", "Vinilos y tocadiscos", "Equipo de música", "Ventana urbana"])
	# Ladrillo, alfombra con patrón y dos tubos de neón de fondo.
	for row in 13:
		for col in 19:
			var x = -6.8+col*0.73+(0.36 if row%2==0 else 0.0)
			_box(Vector3(x,0.15+row*0.29,-4.65),Vector3(0.69,0.25,0.055),Color("403c49") if (row+col)%3 else Color("4a3d49"))
	_box(Vector3(-1.5,0.018,-1.4),Vector3(6.3,0.035,4.4),Color("293d47"))
	for i in 7: _box(Vector3(-4.4+i*0.88,0.04,-1.4),Vector3(0.035,0.012,4.1),accent)
	for z in [-3.4,0.6]: _box(Vector3(-1.5,0.041,z),Vector3(6,0.012,0.045),Color("b37f9b"))
	for x in [-5.2,0.4]: _box(Vector3(x,2.05,-4.46),Vector3(0.035,2.6,0.04),accent,true)
	_box(Vector3(-2.5,3.24,-4.44),Vector3(5.4,0.035,0.04),Color("bc72d2"),true)
	_sign("ZEN",Vector3(-2.4,2.53,-4.43),accent,148)
	_sign("BAJA EL RUIDO / SUBE EL VOLUMEN",Vector3(-2.4,1.95,-4.42),Color("ccafcb"),25)
	# Sofá con respaldo, brazos y cojines separados.
	_box(Vector3(-2.5,0.27,-3.75),Vector3(3.8,0.45,1.1),Color("283b46"))
	_box(Vector3(-2.5,0.83,-4.13),Vector3(3.8,0.95,0.32),Color("314953"))
	for x in [-4.3,-0.7]: _box(Vector3(x,0.62,-3.7),Vector3(0.30,0.7,1.15),Color("3b535a"))
	for i in 3: _box(Vector3(-3.65+i*1.14,0.55,-3.66),Vector3(1.06,0.20,0.84),Color("48616a"))
	_box(Vector3(-3.5,0.89,-3.85),Vector3(0.5,0.50,0.14),Color("aa6b98"),false,Vector3(0,0,0.18))
	_box(Vector3(-1.6,0.90,-3.84),Vector3(0.5,0.50,0.14),Color("6ab7ac"),false,Vector3(0,0,-0.18))
	_bench(Vector3(-2.7,-0.4,-1.9),Vector3(2.8,0.10,1.2),Color("8f6b54"))
	for i in 3:
		_box(Vector3(-3.3+i*0.45,0.50,-1.9),Vector3(0.38,0.018,0.40),Color("656589") if i%2 else Color("9a6975"),false,Vector3(0,i*0.12,0))
	_cylinder(Vector3(-2.0,0.60,-1.9),0.09,0.22,Color("e4ddbd"))
	# Dos bafles y un mezclador; discos visibles en sus fundas.
	for x in [-5.85,1.1]:
		_box(Vector3(x,0.85,-3.35),Vector3(0.8,1.65,0.7),Color("131e26"))
		for y in [0.55,1.18]: _cylinder(Vector3(x,y,-2.98),0.24,0.055,Color("344552"),Vector3(PI/2,0,0))
		_cylinder(Vector3(x,1.54,-2.98),0.09,0.055,Color("64747e"),Vector3(PI/2,0,0))
	_bench(Vector3(4.0,0,-3.65),Vector3(3.2,0.12,1.0),Color("695841"))
	_box(Vector3(3.3,1.0,-3.65),Vector3(1.1,0.16,0.7),Color("1a242c"))
	_cylinder(Vector3(3.25,1.1,-3.65),0.30,0.025,Color("0d151b"))
	_cylinder(Vector3(3.25,1.12,-3.65),0.07,0.028,Color("cf8d6a"))
	_box(Vector3(3.72,1.16,-3.57),Vector3(0.04,0.04,0.45),Color("bbc3c4"),false,Vector3(0,-0.28,0))
	_box(Vector3(4.7,1.04,-3.62),Vector3(0.8,0.16,0.65),Color("2a3542"))
	for i in 7: _box(Vector3(4.4+i*0.085,1.13,-3.6),Vector3(0.025,0.025,0.34),Color("7a8a94"))
	for i in 7: _box(Vector3(2.7+i*0.17,0.4,-3.6),Vector3(0.10,0.62,0.65),Color("8a6477") if i%2 else Color("466b70"),false,Vector3(0,0,0.12))
	# Ventana con persianas, siluetas y ventanas iluminadas de edificios.
	_box(Vector3(4.25,2.58,-4.52),Vector3(3.5,1.9,0.12),Color("111f35"))
	for i in 7:
		var x = 2.8+i*0.45
		var h = 0.6+(i%3)*0.28
		_box(Vector3(x,1.7+h*0.5,-4.43),Vector3(0.40,h,0.025),Color("1c3043"))
		for y in [1.9,2.18]: _box(Vector3(x,y,-4.40),Vector3(0.08,0.09,0.018),Color("a9c2aa"),true)
	for y in [1.66,3.52]: _box(Vector3(4.25,y,-4.33),Vector3(3.6,0.065,0.08),Color("677383"))
	for x in [2.48,4.25,6.0]: _box(Vector3(x,2.6,-4.32),Vector3(0.065,1.9,0.08),Color("677383"))
	for i in 5: _box(Vector3(4.25,2.85+i*0.13,-4.24),Vector3(3.5,0.05,0.06),Color("586573"))
	_plant(Vector3(5.7,0,-1.3))
	_light(Vector3(-4.2,2.6,-3.7),Color("6dabc1"),0.35,3.2)

func _backroom(accent: Color):
	prop_groups.assign(["Azulejo y desagüe", "Mesa de acero", "Expedientes", "Cámara fría y ganchos"])
	# Revestimiento industrial y canal de drenaje.
	for row in 6:
		for col in 24: _box(Vector3(-6.8+col*0.58,0.15+row*0.34,-4.65),Vector3(0.55,0.31,0.04),Color("8e9d98") if col%4 else Color("7c8e8b"))
	for i in 12:
		_box(Vector3(-6.5+i*1.15,0.008,-1.6),Vector3(0.018,0.012,7.1),Color("505a5a"))
		_box(Vector3(0,0.009,-4.4+i*0.60),Vector3(13,0.012,0.018),Color("505a5a"))
	_box(Vector3(0,0.02,-2.4),Vector3(11.5,0.03,0.18),Color("192527"))
	for i in 38: _box(Vector3(-5.55+i*0.3,0.04,-2.4),Vector3(0.035,0.016,0.20),Color("778583"))
	_sign("CUENTAS PENDIENTES",Vector3(0.4,3.2,-4.45),accent,50)
	# Dossier con fichas y líneas sobre un panel de corcho oscuro.
	_box(Vector3(-0.2,2.12,-4.48),Vector3(3.6,1.55,0.08),Color("4f4c41"))
	for i in 6:
		var x = -1.5+(i%3)*1.25
		var y = 1.65+int(i/3)*0.70
		_box(Vector3(x,y,-4.40),Vector3(0.67,0.49,0.025),Color("d2c9ab"),false,Vector3(0,0,(i%2-0.5)*0.1))
		_box(Vector3(x-0.12,y+0.04,-4.37),Vector3(0.23,0.28,0.018),Color("535f61"))
		for n in 3: _box(Vector3(x+0.17,y+0.1-n*0.07,-4.36),Vector3(0.16,0.018,0.015),Color("787665"))
		_cylinder(Vector3(x,y+0.21,-4.35),0.025,0.03,accent,Vector3(PI/2,0,0))
	for i in 5:
		var start = Vector3(-1.45+(i%3)*1.25,1.72+int(i/3)*0.7,-4.32)
		var end = Vector3(-1.45+((i+1)%3)*1.25,1.72+int((i+1)/3)*0.7,-4.32)
		_beam(start,end,0.012,accent)
	_bench(Vector3(0,0,-1.7),Vector3(2.8,0.10,1.1),Color("89999b"))
	_box(Vector3(-0.3,1.00,-1.72),Vector3(0.85,0.045,0.55),Color("7c343b"))
	_box(Vector3(0.0,1.031,-1.72),Vector3(0.60,0.013,0.40),Color("c7c2ad"),false,Vector3(0,0.12,0))
	_cylinder(Vector3(0.9,1.09,-1.7),0.12,0.21,Color("b2bdb9"))
	# Cámara fría, repisas y bultos envueltos colgados de un riel.
	_box(Vector3(-4.8,1.7,-4.37),Vector3(2.5,3.3,0.5),Color("697a7d"))
	for x in [-5.41,-4.19]:
		_box(Vector3(x,1.65,-4.08),Vector3(1.17,3.1,0.09),Color("8b9b9a"))
		_box(Vector3(x+0.40,1.65,-3.98),Vector3(0.065,0.6,0.09),Color("1c2c31"))
	_sign("FRÍO / PERSONAL",Vector3(-4.8,3.02,-3.98),Color("d3dcd3"),23)
	_box(Vector3(4.0,3.35,-3.5),Vector3(4.0,0.10,0.12),Color("a0a9a5"))
	for i in 3:
		var x = 2.6+i*1.2
		_box(Vector3(x,3.0,-3.5),Vector3(0.035,0.65,0.04),Color("9ba7a7"))
		_cylinder(Vector3(x,1.97,-3.5),0.34,1.40,Color("958975") if i%2 else Color("b2a895"))
		for y in [1.45,2.25]: _cylinder(Vector3(x,y,-3.5),0.35,0.045,Color("615747"))
	for x in [2.5,5.8]: _box(Vector3(x,0.62,-1.45),Vector3(0.10,1.24,0.12),Color("66787a"))
	_box(Vector3(4.15,1.20,-1.45),Vector3(3.5,0.10,1.0),Color("9ba9a8"))
	for i in 3: _box(Vector3(3+i*0.8,0.35,-1.45),Vector3(0.65,0.65,0.7),Color("4b4d41"))
	_box(Vector3(-6.3,2.0,-4.38),Vector3(0.04,1.8,0.04),accent,true)

func _plant(pos: Vector3):
	_cylinder(pos+Vector3.UP*0.28,0.29,0.56,Color("6b6257"))
	for i in 6:
		var angle = i*TAU/6
		var end = pos+Vector3(cos(angle)*0.55,1.1+(i%2)*0.40,sin(angle)*0.55)
		_beam(pos+Vector3.UP*0.45,end,0.075,Color("466f5d"))

func _bench(pos: Vector3, size: Vector3, color: Color):
	_box(pos+Vector3(0,0.92,0),size,color)
	for x in [-size.x*0.42,size.x*0.42]:
		for z in [-size.z*0.35,size.z*0.35]: _box(pos+Vector3(x,0.44,z),Vector3(0.08,0.88,0.08),Color("202b32"))

func _sign(text: String, pos: Vector3, color: Color, font: int):
	var label = Label3D.new()
	label.text = text
	label.position = pos
	label.font_size = font
	label.pixel_size = 0.0040
	label.modulate = color
	label.outline_size = 3
	label.outline_modulate = Color("142026")
	add_child(label)

func _material(color: Color, glow: bool = false) -> StandardMaterial3D:
	var key = color.to_html()+str(glow)
	if not materials.has(key):
		var material = StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.72
		if glow:
			material.emission_enabled = true
			material.emission = color
			material.emission_energy_multiplier = 1.8
		materials[key] = material
	return materials[key]

func _box(pos: Vector3, size: Vector3, color: Color, glow: bool = false, rotation_value: Vector3 = Vector3.ZERO):
	var key = color.to_html()+str(glow)
	if not boxes.has(key): boxes[key] = {"material": _material(color,glow), "transforms": []}
	boxes[key]["transforms"].append(Transform3D(Basis.from_euler(rotation_value).scaled(size),pos))
	decoration_instances += 1

func _flush_boxes():
	var mesh = BoxMesh.new()
	for key in boxes:
		var group = boxes[key]
		var multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = mesh
		multimesh.instance_count = group["transforms"].size()
		for i in multimesh.instance_count: multimesh.set_instance_transform(i,group["transforms"][i])
		var visual = MultiMeshInstance3D.new()
		visual.multimesh = multimesh
		visual.material_override = group["material"]
		visual.name = "DecoradoAgrupado"
		add_child(visual)
	boxes.clear()

func _cylinder(pos: Vector3, radius: float, height: float, color: Color, rotation_value: Vector3 = Vector3.ZERO):
	var key = "%s:%s" % [radius,height]
	if not cylinders.has(key):
		var mesh = CylinderMesh.new()
		mesh.top_radius = radius
		mesh.bottom_radius = radius
		mesh.height = height
		mesh.radial_segments = 12
		cylinders[key] = mesh
	var visual = MeshInstance3D.new()
	visual.mesh = cylinders[key]
	visual.position = pos
	visual.rotation = rotation_value
	visual.material_override = _material(color)
	add_child(visual)

func _beam(start: Vector3, end: Vector3, width: float, color: Color):
	var basis = Basis.looking_at((end-start).normalized(),Vector3.UP)
	var key = color.to_html()+str(false)
	if not boxes.has(key): boxes[key] = {"material": _material(color), "transforms": []}
	boxes[key]["transforms"].append(Transform3D(basis.scaled(Vector3(width,width,start.distance_to(end))),(start+end)*0.5))
	decoration_instances += 1

func _light(pos: Vector3, color: Color, energy: float, distance: float):
	var light = OmniLight3D.new()
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = distance
	light.shadow_enabled = false
	add_child(light)

func set_shot(shot: String, immediate: bool = false) -> void:
	var values: Array = shots.get(shot,shots["general"])
	goal_position = values[0]
	goal_look = values[1]
	goal_fov = values[2]
	if immediate:
		camera.position = goal_position
		look_point = goal_look
		camera.fov = goal_fov
		camera.look_at(look_point)

func set_speaker(id: String) -> void:
	for who in actors: actors[who].speaking = who == id

func _process(delta: float) -> void:
	if camera == null: return
	elapsed += delta
	var weight = 1.0-exp(-delta*4.5)
	camera.position = camera.position.lerp(goal_position+Vector3(sin(elapsed*0.22)*0.025,0,0),weight)
	look_point = look_point.lerp(goal_look,weight)
	camera.fov = lerpf(camera.fov,goal_fov,weight)
	camera.look_at(look_point)
