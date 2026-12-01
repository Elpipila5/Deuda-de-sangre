extends Node3D
const Actor=preload("res://cinematicas/actor.gd")
var camera:Camera3D
var actors:Dictionary={}
var shots:Dictionary={}
var goal_position:Vector3
var goal_look:Vector3
var look_point:Vector3
var goal_fov:float=44.0
var elapsed:float=0.0
func build(id:String,accent:Color)->void:
	# Un entorno compartido por los decorados almacenados en este viewport.
	if get_world_3d().environment==null:
		var world_environment:=WorldEnvironment.new()
		var environment:=Environment.new()
		environment.background_mode=Environment.BG_COLOR
		environment.background_color=Color("101521")
		environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		environment.ambient_light_color=Color.WHITE
		environment.ambient_light_energy=0.30
		environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
		world_environment.environment=environment
		add_child(world_environment)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-45,-30,0)
	sun.light_color=Color.WHITE
	sun.light_energy=0.65
	sun.shadow_enabled=true
	add_child(sun)
	_light(Vector3(0,2.7,2.3),Color.WHITE,0.5,7)
	# Contraluz blanca: la luz amarilla de El Llaves teñía piel y ropa.
	_light(Vector3(0,2,-1.7),Color.WHITE,0.3,5.5)
	_box(Vector3(0,-0.08,0),Vector3(18,0.16,16),Color("282d36"))
	_box(Vector3(0,2,-3),Vector3(13,4,0.2),Color("222935"))
	for x in [-4.6,-2.3,0,2.3,4.6]:_box(Vector3(x,2,-2.84),Vector3(0.09,4,0.12),Color("454f60"))
	_box(Vector3(0,2.5,-2.79),Vector3(6.8,0.025,0.04),accent,true)
	for x in [-5.0,5.0]:_box(Vector3(x,1.6,-0.8),Vector3(0.22,3.2,0.22),Color("171c26"))
	var title:=Label3D.new()
	title.text={"carnicero":"CUENTAS PENDIENTES","llaves":"EL TALLER","zen":"PUNTO DE ENCUENTRO"}.get(id,"")
	title.position=Vector3(0,2.12,-2.72)
	title.font_size=72
	title.pixel_size=0.0038
	title.modulate=accent
	title.outline_modulate=Color("11151c")
	add_child(title)
	if id=="llaves":
		_car()
		for n in 4:_box(Vector3(-3.2,0.3+n*0.35,-1.7),Vector3(0.7,0.3,0.7),Color("151a24"))
	else:
		_table(Vector3(0,0,-0.9))
		if id=="carnicero":
			_box(Vector3(0.1,0.86,-0.84),Vector3(0.48,0.035,0.31),Color("843c48"))
			for n in 3:_box(Vector3(-3.2+n*0.78,0.4,-1.6),Vector3(0.7,0.8,0.6),Color("494238"))
		else:
			_box(Vector3(0,0.99,-0.9),Vector3(0.50,0.28,0.34),Color("22282c"))
			_box(Vector3(0,1.14,-0.9),Vector3(0.19,0.04,0.09),accent)
			_box(Vector3(-3,0.45,-1.8),Vector3(1.4,0.9,0.6),Color("334642"))
	for who in ["moisex",id]:
		var actor=Actor.new()
		add_child(actor)
		actor.setup(who)
		actor.position=Vector3(-0.95 if who=="moisex" else 0.95,0,0.15)
		actor.look_at(Vector3(0,0,0.15),Vector3.UP,true)
		actors[who]=actor
	camera=Camera3D.new()
	camera.near=0.04
	camera.far=60
	add_child(camera)
	shots={
		"general":[Vector3(0.15,1.55,4.6),Vector3(0,1.02,0),44.0],
		"contacto":[Vector3(-0.75,1.5,2.25),Vector3(0.92,1.28,0.15),36.0],
		"moisex":[Vector3(0.75,1.5,2.25),Vector3(-0.92,1.28,0.15),36.0],
		"detalle":[Vector3(2.8,1.7,4.0),Vector3(0,0.98,-0.25),44.0]}
	set_shot("general",true)
func set_shot(shot:String,immediate:bool=false)->void:
	var values:Array=shots.get(shot,shots["general"])
	goal_position=values[0]
	goal_look=values[1]
	goal_fov=values[2]
	if immediate:
		camera.position=goal_position
		look_point=goal_look
		camera.fov=goal_fov
		camera.look_at(look_point)
func set_speaker(id:String)->void:
	for who in actors:actors[who].speaking=who==id
func _process(delta:float)->void:
	if camera==null:return
	elapsed+=delta
	var weight:=1.0-exp(-delta*4.5)
	camera.position=camera.position.lerp(goal_position+Vector3(sin(elapsed*0.22)*0.025,0,0),weight)
	look_point=look_point.lerp(goal_look,weight)
	camera.fov=lerpf(camera.fov,goal_fov,weight)
	camera.look_at(look_point)
func _light(pos:Vector3,color:Color,energy:float,distance:float)->void:
	var light:=OmniLight3D.new()
	light.position=pos
	light.light_color=color
	light.light_energy=energy
	light.omni_range=distance
	add_child(light)
func _box(pos:Vector3,size:Vector3,color:Color,glow:bool=false)->void:
	var instance:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=size
	instance.mesh=mesh
	var material:=StandardMaterial3D.new()
	material.albedo_color=color
	material.roughness=0.82
	if glow:
		material.emission_enabled=true
		material.emission=color
		material.emission_energy_multiplier=2
	instance.material_override=material
	instance.position=pos
	add_child(instance)
func _table(pos:Vector3)->void:
	_box(pos+Vector3(0,0.82,0),Vector3(1.5,0.09,0.65),Color("3e3432"))
	for x in [-0.62,0.62]:_box(pos+Vector3(x,0.4,0),Vector3(0.08,0.8,0.5),Color("171e28"))
func _car()->void:
	_box(Vector3(3.4,0.58,-0.9),Vector3(1.8,0.52,3.7),Color("696e65"))
	_box(Vector3(3.4,1.03,-1.15),Vector3(1.55,0.5,1.9),Color("303a3d"))
	_box(Vector3(3.4,0.855,0.55),Vector3(1.65,0.03,0.7),Color("514b40"))
	_box(Vector3(2.49,0.58,0.25),Vector3(0.025,0.17,0.38),Color("744c38"))
	for x in [2.5,4.3]:
		for z in [-2.1,0.3]:
			var wheel:=MeshInstance3D.new()
			var mesh:=CylinderMesh.new()
			mesh.top_radius=0.33
			mesh.bottom_radius=0.33
			mesh.height=0.19
			wheel.mesh=mesh
			wheel.rotation.z=PI/2.0
			wheel.position=Vector3(x,0.33,z)
			var material:=StandardMaterial3D.new()
			material.albedo_color=Color("11151d")
			wheel.material_override=material
			add_child(wheel)
	for x in [2.8,4.0]:_box(Vector3(x,0.65,0.97),Vector3(0.42,0.14,0.04),Color("eee4ca"),true)
