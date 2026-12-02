extends Node
## Introducción por espacio de partida; las cargas antiguas no la reproducen.
signal finished
const Data=preload("res://historia/introduccion_guion.gd")
const Places=preload("res://historia/acto_tres_lugares.gd")
const Actor=preload("res://historia/personaje_fiesta.gd")
const Scene=preload("res://historia/escena_mundo.gd")
const Dialogue=preload("res://cinematicas/dialogo_ui.gd")
const Kit=preload("res://vehicle_kit.gd")
const FixedPose=preload("res://cinematicas/pose_fija.gd")
var game
var active:=false
var completed:=true
var guide_to_contact:=false
var step:=-1
var aerial_time:=0.0
var scene:CanvasLayer
var aerial_layer:CanvasLayer
var aerial_ui:Control
var camera:Camera3D
var stage:Node3D
var cast:Dictionary={}
var snapshot:Dictionary={}
var opening_poses:Array=[]

func _init():
	process_mode=Node.PROCESS_MODE_ALWAYS

func _ready():
	scene=Scene.new()
	scene.game=game
	add_child(scene)
	scene.speaker_names.merge(Data.NAMES,true)
	scene.skip_handler=finish
	scene.finished.connect(_next)
	scene.ui.continues_after_scene=true
	scene.ui.skip_caption="Omitir introducción"
	aerial_layer=CanvasLayer.new()
	aerial_layer.layer=32
	add_child(aerial_layer)
	aerial_ui=Dialogue.new()
	aerial_layer.add_child(aerial_ui)
	aerial_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	aerial_ui.continues_after_scene=true
	aerial_ui.skip_caption="Omitir introducción"
	aerial_ui.advance_requested.connect(_next)
	aerial_ui.skip_requested.connect(finish)
	aerial_ui.hide()

func reset_for_new():
	cancel()
	completed=false
	guide_to_contact=true

func begin():
	if active or completed:return
	var p=game.player
	if p.in_car!=null:p._exit_car()
	snapshot={"paused":get_tree().paused,"mouse":Input.mouse_mode,"camera":game.get_viewport().get_camera_3d(),"active":p.active,"cutscene":p.cutscene,"invulnerable":p.invulnerable,"hud":game.hud.visible,"overlay":game.misiones.overlay.visible,"menu":game.menu.state,"body":p.body.visible,"vm":p.vm.visible,"hour":game.hour}
	active=true
	step=-1
	aerial_time=0.0
	p.close_wheel()
	p.holster_weapon()
	p.active=false
	p.cutscene=true
	p.invulnerable=true
	p.velocity=Vector3.ZERO
	p.body.hide()
	p.vm.hide()
	game.hud.hide()
	game.misiones.overlay.hide()
	game.menu.state="introduccion"
	get_tree().paused=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	camera=Camera3D.new()
	camera.near=0.06
	camera.far=2600
	game.add_child(camera)
	camera.make_current()
	_build_stage("turno")
	opening_poses=FixedPose.capture(cast)
	game._apply_time(7.0)
	aerial_ui.configure({"titulo":"Sobrevivir","color":Data.COLOR},false,false)
	aerial_ui.show_line("Deuda de Sangre",Data.OPENING,1,1)
	aerial_ui.show()
	_update_aerial(0.0)

func _process(delta:float):
	if not active or step!=-1:return
	aerial_time+=delta
	_update_aerial(clampf(aerial_time/5.5,0,1))
	if aerial_time>=5.5:_next()

func _update_aerial(progress:float):
	var eased:float=smoothstep(0,1,progress)
	camera.global_position=Vector3(35,135,85).lerp(Places.FAMILY+Vector3(18,15,25),eased)
	var target:Vector3=Vector3(0,1,0).lerp(Places.TRUCK_HOME+Vector3(0,1,0),eased)
	camera.look_at(target)
	camera.fov=lerpf(62,48,eased)

func _next():
	if not active:return
	aerial_ui.hide()
	FixedPose.restore(opening_poses)
	opening_poses.clear()
	step+=1
	if step>=Data.STEPS.size():
		finish()
		return
	var id:String=Data.STEPS[step]
	_build_stage(id)
	game._apply_time(20.0 if id in ["cena","conocido","auto","entrega"] else 8.0)
	scene.view_distance=1.8
	scene.shot_settings={"auto":{"height":0.7,"distance":5.5,"fov":52.0}}
	if id=="turno":scene.shot_settings["moises"]={"height":1.15,"distance":2.8}
	scene.ui.continues_after_scene=step<Data.STEPS.size()-1
	scene.play(Data.TITLES[id],Data.LINES[id],cast,"introduccion_"+id,"inicio_"+id)

func _actor(id:String,file:String,pos:Vector3,look:Vector3)->Node3D:
	var actor=Actor.new()
	stage.add_child(actor)
	actor.setup(file,str(Data.NAMES.get(id,id)),Data.COLOR)
	actor.global_position=pos
	actor.face_point(look)
	cast[id]=actor
	return actor

func _box(pos:Vector3,size:Vector3,color:Color):
	return game.add_box(stage,pos,size,game.mat(color),false)

func _car(pos:Vector3):
	var paint:=StandardMaterial3D.new()
	paint.albedo_color=Color("71838b")
	var car=Kit.instance("car_sedan",{"body":paint})
	stage.add_child(car)
	car.position=pos
	car.rotation.y=-PI/2
	for x in [-0.9,0.9]:
		for z in [-1.35,1.35]:
			var wheel=Kit.instance("wheel")
			car.add_child(wheel)
			wheel.position=Vector3(x,0.38,z)
			if x<0:wheel.rotation.y=PI
	cast["auto"]=car

func _build_stage(id:String):
	_clear_stage()
	stage=Node3D.new()
	stage.name="Introduccion_"+id
	game.add_child(stage)
	var h:Vector3=Places.FAMILY_ROOM
	match id:
		"turno":
			var street:Vector3=Places.TRUCK_HOME+Vector3(0,0,-5)
			_actor("moises","moisex.glb",street,street+Vector3(0,0,3))
			# Bolsas y contenedor del último turno; solo existen en el montaje.
			_box(street+Vector3(-1.4,0.48,-0.4),Vector3(0.8,0.96,0.8),Color("425b51"))
			_box(street+Vector3(-1.4,1.0,-0.4),Vector3(0.9,0.08,0.9),Color("263d34"))
			for offset in [Vector3(0.7,0.23,0.7),Vector3(1.3,0.23,0.45)]:
				var bag=MeshInstance3D.new()
				var mesh:=SphereMesh.new()
				mesh.radius=0.28
				mesh.height=0.46
				bag.mesh=mesh
				bag.material_override=game.mat(Color("36373a"))
				stage.add_child(bag)
				bag.position=street+offset
		"cena","despensa":
			_actor("moises","moisex.glb",h+Vector3(0.7,0,-0.5),h+Vector3(-1,0,0))
			_actor("alejandro","familia/alejandro.glb",h+Vector3(-1.4,0,0.3),cast.moises.position)
			if id=="cena":
				_actor("natalia","familia/natalia.glb",h+Vector3(-1.1,0,-1.8),cast.moises.position)
				_actor("armando","familia/armando.glb",h+Vector3(-1.4,0,1.6),cast.moises.position)
				_actor("luis","familia/luis.glb",h+Vector3(0.6,0,1.7),cast.moises.position)
				for z in [-0.3,0.3]:_box(Vector3(-342.2,0.72,210+z),Vector3(0.35,0.025,0.3),Color("dad3bc"))
			else:
				for z in [-0.35,0.35]:_box(Vector3(-342.2,0.95,210+z),Vector3(0.5,0.5,0.45),Color("b29570"))
		"conocido":
			var street:Vector3=Places.FAMILY_DOOR+Vector3(7,0,4)
			_actor("moises","moisex.glb",street,street+Vector3(0,0,2))
			_actor("conocido","npc men.glb",street+Vector3(0,0,2),street)
		"auto","entrega":
			var parking:Vector3=Places.TRUCK_HOME+Vector3(0,0,4) if id=="auto" else Vector3(51,0.08,-18)
			_car(parking)
			_actor("moises","moisex.glb",parking+Vector3(0,0,2.4),parking+Vector3(-2,0,2.4))
			_actor("encargado","animations tall childbase.glb",parking+Vector3(-2,0,2.4),cast.moises.position)
		"base":
			var place:Vector3=Places.BASE
			_actor("moises","moisex.glb",place+Vector3(-3,0,0),place)
			_actor("maton","nuevos/rival_hombre.glb",place+Vector3(0,0,-1),cast.moises.position)
			_actor("llaves","animations tall childbase.glb",place+Vector3(0,0,1.3),cast.moises.position)
			_actor("zen","nuevos/zen.glb",place+Vector3(1,0,3.6),cast.moises.position)
			_actor("carnicero","nuevos/carnicero.glb",place+Vector3(0,0,-3.5),cast.moises.position)
		"plaza":
			_actor("moises","moisex.glb",entry_position(),game.misiones.contacts.llaves.global_position)
	# Luz de apoyo temporal; conserva los materiales originales de todos los modelos.
	var light:=OmniLight3D.new()
	stage.add_child(light)
	light.position=cast.moises.position+Vector3(0,2.8,0)
	light.omni_range=10
	light.light_energy=0.9

func _clear_stage():
	if is_instance_valid(stage):
		stage.hide()
		stage.queue_free()
	stage=null
	cast.clear()

func cancel():
	if not active:return
	active=false
	scene.cancel()
	aerial_ui.hide()
	FixedPose.restore(opening_poses)
	opening_poses.clear()
	_clear_stage()
	if is_instance_valid(camera):
		camera.current=false
		camera.queue_free()
	camera=null
	var p=game.player
	p.active=snapshot.active
	p.cutscene=snapshot.cutscene
	p.invulnerable=snapshot.invulnerable
	p.body.visible=snapshot.body
	p.vm.visible=snapshot.vm
	p.look_delta=Vector2.ZERO
	game.hud.visible=snapshot.hud
	game.misiones.overlay.visible=snapshot.overlay
	game.menu.state=snapshot.menu
	game._apply_time(snapshot.hour)
	if is_instance_valid(snapshot.get("camera")):snapshot.camera.make_current()
	else:p.cam.make_current()
	get_tree().paused=snapshot.paused
	Input.mouse_mode=snapshot.mouse
	game.misiones._lock_input()
	snapshot.clear()

func finish():
	if not active:return
	cancel()
	completed=true
	var p=game.player
	p.global_position=entry_position()
	p.velocity=Vector3.ZERO
	var direction:Vector3=game.misiones.contacts.llaves.global_position-p.global_position
	p.yaw=atan2(-direction.x,-direction.z)
	p.rotation.y=p.yaw
	p.pitch=0
	p.head.rotation.x=0
	p.holster_weapon()
	p.cam.make_current()
	game.hud.help_t=0.0
	_mark_first_contact()
	game.save_game(entry_position(),false,false)
	game.msg("Habla con El Llaves en el taller. Sigue su marcador.",7)
	finished.emit()

func _mark_first_contact():
	if not guide_to_contact or not game.misiones.active_id.is_empty() or game.misiones._total_completions()>0:return
	game.misiones.marked_contact="llaves"
	game.misiones._update_marker()
	game.misiones._update_tracker()

func serialize()->Dictionary:
	return {"version":1,"completada":completed,"contacto_inicial":guide_to_contact and game.misiones._total_completions()==0}

func restore(data:Dictionary,resume:=true):
	cancel()
	# Ausencia de esta sección significa una partida anterior a la introducción.
	completed=bool(data.get("completada",true))
	guide_to_contact=bool(data.get("contacto_inicial",not completed))
	if not completed and resume:begin()
	elif completed:_mark_first_contact()

func persistence_position(requested:Vector3)->Vector3:
	return entry_position() if not completed else requested

func entry_position()->Vector3:
	# Camino este de la plaza: libre de la fuente y orientado al taller.
	return game.spawn_point+Vector3(10,0,-14)

func persistence_hour(requested:float)->float:
	return float(snapshot.get("hour",requested)) if active else requested

func _input(event:InputEvent):
	if not active or step!=-1:return
	var next:=false
	var skip:=false
	if event is InputEventKey and event.pressed and not event.echo:
		next=event.keycode in [KEY_E,KEY_SPACE,KEY_ENTER]
		skip=event.keycode==KEY_ESCAPE
	elif event is InputEventJoypadButton and event.pressed:
		next=event.button_index==JOY_BUTTON_A
		skip=event.button_index in [JOY_BUTTON_B,JOY_BUTTON_START]
	if next or skip:
		get_viewport().set_input_as_handled()
		if skip:finish()
		else:_next()

func _exit_tree():
	if active and is_instance_valid(game) and is_instance_valid(game.player):cancel()
