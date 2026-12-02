extends Node
## Estado por espacio de guardado. Los encuentros de Mariana empiezan en su casa.
const Data=preload("res://historia/redencion_guion.gd")
const Places=preload("res://historia/redencion_lugares.gd")
const Actor=preload("res://historia/personaje_fiesta.gd")
const Scene=preload("res://historia/escena_mundo.gd")
const FixedPose=preload("res://cinematicas/pose_fija.gd")
const Guard=preload("res://misiones/guardia.gd")
const Car=preload("res://car.gd")
const Hints=preload("res://input_hints.gd")
const Passenger=preload("res://historia/acompanante_auto.gd")
const MEMBERS=15
const TOTAL=16
const REWARD=6000
var game
var truth_done:=false
var joint_done:=false
var reward_paid:=false
var left_necios:=false
var phase:=""
var marked:=""
var last_stage:=""
var failure_reason:=""
var scene:CanvasLayer
var current_scene:=""
var film_root:Node3D
var mariana:Node3D
var mission_car:Node3D
var date_car:Node3D
var date_passenger:Node3D
var date_confessed:=false
var gang:Array=[]
var down:Array=[]
var tracker_panel:PanelContainer
var tracker:Label
var prompt:Label

func _init():process_mode=Node.PROCESS_MODE_ALWAYS

func _ready():
	scene=Scene.new()
	scene.game=game
	scene.camera_collision_mask=1|8
	add_child(scene)
	scene.speaker_names.merge(Data.NAMES,true)
	scene.finished.connect(_scene_finished)
	_build_overlay()
	_refresh()

func unlocked()->bool:
	return game.historia!=null and game.historia.paid and game.acto_tres.call_received

func house_available()->bool:
	return game.historia!=null and game.historia.paid

func visit_status()->String:
	if phase=="cita_ida":return "Mariana está en el auto. Conduce al puesto junto al parque y estaciónate."
	if phase=="cita_vuelta":return "Lleva a Mariana de regreso a su casa en el mismo auto."
	if game.wanted()>0:return "Pierde a la policía antes de salir con Mariana."
	if not game.misiones.active_id.is_empty():return "Termina o abandona tu encargo actual desde el diario para salir con Mariana."
	if game.acto_tres.is_active():return "Termina o abandona el asunto pendiente de la historia antes de salir con Mariana."
	if not game.acto_tres.call_received:return "Mariana necesita unos días después de la fiesta. Te llamará cuando esté lista para salir. Puedes descansar en tu casa."
	if left_necios:return "Mariana sigue en casa mientras preparan su salida juntos."
	if not truth_done:return "Mariana te espera en casa para salir juntos."
	if not joint_done:
		if not phase.is_empty():return "Termina La última carga y después vuelve a hablar con Mariana."
		if core_finished():return "Tienes pendiente la reunión con El Llaves, Zen y el Carnicero en la base. Después, vuelve con Mariana."
		var pending:Array[String]=[]
		for id in ["zen","llaves","carnicero"]:
			if not game.acto_tres.completed.get(id,false):pending.append(str(game.acto_tres.Data.JOBS[id].titulo))
		if not game.acto_tres.moved:pending.append("Mudanza")
		if not game.acto_tres.nickname:pending.append("Conversación con los Necios en la base")
		return "Antes de la siguiente salida, resuelve tus asuntos pendientes: "+", ".join(pending)+"."
	return "Mariana quiere volver a hablar contigo. Búscala en su casa."

func core_finished()->bool:
	return game.acto_tres.moved and game.acto_tres.nickname and game.acto_tres.all_jobs_done()

func stage()->String:
	if not unlocked() or left_necios:return ""
	if not truth_done:return "cita"
	if not joint_done:return "encargo" if core_finished() else ""
	return "despedida"

func is_active()->bool:
	return not phase.is_empty() or scene.active

func scene_active()->bool:return scene.active

func _playing()->bool:
	return game.misiones._can_play() and not game.player.cutscene

func _world_free()->bool:
	if game.desenlace!=null and game.desenlace.is_active():return false
	return game.misiones.active_id.is_empty() and not game.historia.is_active() and not game.acto_tres.is_active() and not game.acto_tres.scene_active() and not game.misiones.director.active and not game.misiones.arrival.active

func _free()->bool:
	return _playing() and _world_free() and not is_active() and not is_instance_valid(game.misiones.journal)

func _sync_story():
	var next:=stage()
	if next==last_stage:return
	last_stage=next
	marked=next
	if next.is_empty():return
	if game.acto_tres.marked=="mariana":game.acto_tres.marked=""
	game.misiones.marked_contact=""
	game.misiones._clear_marker()
	if _playing():
		game.msg({"cita":"Mariana te espera en su casa · Sin mentiras.","encargo":"El Llaves, Zen y el Carnicero quieren verte juntos en la base.","despedida":"Vuelve a casa de Mariana · Un nuevo comienzo."}.get(next,""),6)

func _process(_delta:float):
	_sync_story()
	if _playing():
		if phase in ["combate","recoger","entregar"]:_update_job()
		elif phase in ["cita_ida","cita_vuelta"]:_update_date()
	_refresh_host()
	_refresh()

func _actor(root:Node3D,id:String,pos:Vector3)->Node3D:
	var actor=Actor.new()
	root.add_child(actor)
	actor.setup(Data.MODELS[id],Data.NAMES[id],Data.COLOR)
	actor.global_position=pos
	# Evaluar el reposo antes de congelar para no dejar la postura de importación.
	if actor.model.animation_player!=null:actor.model.animation_player.advance(0.0)
	actor.hide_tag()
	return actor

func _refresh_host():
	# Estar en casa y tener una misión disponible son estados distintos.
	var other_scene:bool=game.desenlace!=null and game.desenlace.scene_active()
	var available:bool=house_available() and not scene.active and not other_scene and not phase.begins_with("cita_")
	var near_house:bool=game.player.global_position.distance_to(Places.DOOR)<90.0
	if available and near_house and not is_instance_valid(mariana):
		mariana=_actor(game,"mariana",Places.MARIANA)
		mariana.name="MarianaEnCasa"
		mariana.face_dir(Vector3.FORWARD)
		FixedPose.hold(mariana)
	if is_instance_valid(mariana):
		mariana.visible=available and near_house
		var title:String={"cita":"Mariana · Sin mentiras","despedida":"Mariana · Un nuevo comienzo"}.get(stage(),"Mariana · En casa")
		if mariana.tag==null or mariana.tag.text!=title:mariana.show_tag(title,Data.COLOR)

func _near(pos:Vector3,radius:=3.5)->bool:
	return game.acto_tres._near(pos,radius)

func interaction()->String:
	if game.desenlace!=null and game.desenlace.is_active():return ""
	if not _playing() or scene.active:return ""
	if phase.begins_with("cita_"):return ""
	var p=game.player
	if p.in_car!=null:return ""
	if house_available() and _near(Places.DOOR):
		if game.wanted()>0 or not _world_free():return "mariana_espera"
		if phase.is_empty() and stage() in ["cita","despedida"]:return stage()
		return "mariana_espera"
	if game.wanted()>0 or not _world_free():return ""
	if phase=="entregar" and _delivery_ready():return "entregar"
	if not phase.is_empty():return ""
	if stage()=="encargo" and _near(Places.BASE,4.2):return "encargo"
	return ""

func try_interact()->bool:
	match interaction():
		"cita":return start_date()
		"despedida":return start_farewell()
		"encargo":return start_joint()
		"entregar":return _play("entrega")
		"mariana_espera":
			game.msg(visit_status(),6)
			return true
	return false

func start_date()->bool:
	if stage()!="cita" or not _free() or game.player.in_car!=null or game.wanted()>0 or not _near(Places.DOOR):return false
	game.player.holster_weapon()
	return _play("recoger")

func start_joint()->bool:
	if stage()!="encargo" or not _free() or game.player.in_car!=null or game.wanted()>0 or not _near(Places.BASE,4.2):return false
	failure_reason=""
	return _play("encargo")

func start_farewell()->bool:
	if stage()!="despedida" or not _free() or game.player.in_car!=null or game.wanted()>0 or not _near(Places.DOOR):return false
	game.player.holster_weapon()
	return _play("despedida")

func _play(id:String)->bool:
	if scene.active:return false
	_clear_film()
	film_root=Node3D.new()
	film_root.name="CinematicaRedencion"
	game.add_child(film_root)
	var cast:Dictionary={}
	if id in ["encargo","entrega"]:
		cast.moises=_actor(film_root,"moises",Places.BASE+Vector3(0,0,2.2))
		cast.llaves=_actor(film_root,"llaves",Places.BASE+Vector3(-1.7,0,0))
		cast.zen=_actor(film_root,"zen",Places.BASE+Vector3(0,0,-1.1))
		cast.carnicero=_actor(film_root,"carnicero",Places.BASE+Vector3(1.7,0,0))
		for key in ["llaves","zen","carnicero"]:cast[key].face_point(cast.moises.global_position)
		cast.moises.face_point(cast.zen.global_position)
	else:
		var center:Vector3=Places.Previous.DATE if id=="confesion" else Places.DOOR
		cast.moises=_actor(film_root,"moises",center+Vector3(-1.3,0,0))
		cast.mariana=_actor(film_root,"mariana",center+Vector3(1.0,0,0))
		cast.moises.face_point(cast.mariana.global_position)
		cast.mariana.face_point(cast.moises.global_position)
	if is_instance_valid(mariana):mariana.hide()
	scene.view_distance=2.6
	scene.shot_settings={}
	for key in cast:scene.shot_settings[key]={"side":1.35,"height":1.15,"fov":42.0}
	current_scene=id
	if not scene.play(Data.TITLES[id],Data.dialogue(id),cast,"redencion_"+id):
		current_scene=""
		_clear_film()
		return false
	scene.ui.continues_after_scene=false
	_refresh()
	return true

func _scene_finished():
	var id:=current_scene
	current_scene=""
	_clear_film()
	match id:
		"recoger":
			date_confessed=false
			phase="cita_ida"
			if not _spawn_date({}):
				fail("No hay espacio para el auto. Despeja la entrada y vuelve a hablar con Mariana.")
				return
			game.msg("Sin mentiras · Sube al auto con Mariana y conduce al puesto de comida junto al parque.",7)
		"confesion":
			date_confessed=true
			phase="cita_vuelta"
			game.msg("Lleva a Mariana de regreso a su casa. El auto espera donde lo estacionaste.",7)
		"regreso":
			if phase!="cita_vuelta" or not date_confessed:return
			truth_done=true
			phase=""
			_cleanup_date(true)
			game.acto_tres.meeting_done=true
			if game.acto_tres.marked=="mariana":game.acto_tres.marked=""
			game.player.global_position=Places.DOOR+Vector3(0,0,-1.7)
			game.player.velocity=Vector3.ZERO
			game.msg("Sin mentiras completada · Mariana conoce la verdad.",6)
		"encargo":
			phase="combate"
			down.clear()
			for i in TOTAL:down.append(false)
			if not _spawn_job({}):
				fail("El acceso del carro está ocupado. Aléjate y vuelve a pedir el encargo en la base.")
				return
			game.msg("La última carga · 15 rivales y el cabecilla. Después, lleva la camioneta azul a la base.",7)
		"entrega":_complete_joint()
		"despedida":
			if not joint_done:return
			left_necios=true
			marked=""
			game.misiones.marked_contact=""
			game.misiones._clear_marker()
			game.acto_tres.marked=""
			game.player.global_position=Places.DOOR+Vector3(0,0,-1.7)
			game.player.velocity=Vector3.ZERO
			game.msg("Un nuevo comienzo completada · Moisés decidió dejar a los Necios e irse con Mariana.",8)
	_sync_story()
	if is_instance_valid(date_passenger):date_passenger.show()
	_refresh_host()
	game.save_game(game.player.global_position,false,false)
	_refresh()

func _clear_film():
	if is_instance_valid(film_root):film_root.queue_free()
	film_root=null

func _spawn_date(saved:Dictionary)->bool:
	var pos:Vector3=saved.get("pos",Places.DATE_CAR)
	var yaw:float=float(saved.get("giro",0.0))
	var free=game.misiones._free_car_position(pos,yaw)
	if free==null:return false
	date_car=Car.new();date_car.name="AutoParaSalirConMariana"
	date_car.variant_override=0
	game.add_child(date_car);date_car.setup(Color("7594a5"),game)
	date_car.global_position=free;date_car.rotation.y=yaw
	date_car.health=clampf(float(saved.get("salud",100)),1,100)
	date_car.add_to_group("mission_critical")
	date_car.set_meta("mariana_date_car",true)
	date_car.set_meta("radio_enabled",false)
	game.misiones._label_3d(date_car,"MARIANA · PASAJERA",Data.COLOR,2.2)
	date_passenger=Passenger.new();date_car.add_child(date_passenger)
	date_passenger.setup(Data.MODELS.mariana,"Mariana",Data.COLOR)
	return true

func _update_date():
	if not is_instance_valid(date_car) or date_car.is_queued_for_deletion() or date_car.dead or date_car.global_position.y<-10:
		fail("Se perdió el auto de la cita. Vuelve a casa de Mariana para salir de nuevo.")
		return
	if scene.active:return
	if game.player.in_car!=date_car or absf(date_car.speed)>1.2 or game.wanted()>0:return
	var goal:Vector3=Places.DATE_PARKING if phase=="cita_ida" else Places.DATE_CAR
	if date_car.global_position.distance_to(goal)>8:return
	date_car.speed=0;date_car.velocity=Vector3.ZERO
	game.player._exit_car()
	if is_instance_valid(date_passenger):date_passenger.hide()
	_play("confesion" if phase=="cita_ida" else "regreso")

func _cleanup_date(release:=false):
	if is_instance_valid(date_passenger):date_passenger.hide();date_passenger.queue_free()
	date_passenger=null
	if is_instance_valid(date_car):
		game.player.forget_vehicle(date_car)
		date_car.remove_from_group("mission_critical")
		date_car.remove_meta("mariana_date_car")
		for label in date_car.get_children():
			if label is Label3D:label.hide();label.queue_free()
		if release:
			date_car.set_meta("cleanup_abandoned",true);date_car.set_meta("cleanup_elapsed",0.0)
		else:
			date_car.hide();date_car.collision_layer=0;date_car.collision_mask=0;date_car.queue_free()
	date_car=null

func _spawn_job(saved:Dictionary)->bool:
	var car_state:Dictionary=saved.get("carro",{})
	var car_pos:Vector3=car_state.get("pos",Places.refuge(Places.CAR_LOCAL))
	var yaw:float=float(car_state.get("giro",PI/2))
	var free:Variant=game.misiones._free_car_position(car_pos,yaw,Vector3(2.2,1.6,4.8))
	if free==null:return false
	mission_car=Car.new()
	mission_car.name="CamionetaDeLaUltimaCarga"
	mission_car.variant_override=2
	game.add_child(mission_car)
	mission_car.setup(Color("315975"),game)
	mission_car.global_position=free
	mission_car.rotation.y=yaw
	mission_car.max_health=160
	mission_car.health=clampf(float(car_state.get("salud",160)),1,160)
	mission_car.add_to_group("mission_critical")
	mission_car.set_meta("redencion_car",true)
	mission_car.set_meta("keep_mission_color",true)
	mission_car.set_meta("locked_message","La banda protege la carga. Elimina a los 15 rivales y al cabecilla para llevarte la camioneta.")
	Places.fill_car(game,mission_car)
	game.misiones._label_3d(mission_car,"LA ÚLTIMA CARGA",Data.COLOR,2.7)
	var states:Array=saved.get("banda",[])
	for i in TOTAL:
		if down[i]:gang.append(null);continue
		var pos:Vector3=Places.refuge(Vector3(-24+(i%5)*12,0.1,-24+int(i/5)*6)) if i<MEMBERS else Places.refuge(Vector3(0,0.1,-4))
		var state:Dictionary=states[i] if i<states.size() else {}
		var member=Guard.new()
		member.name="CabecillaDeLaCarga" if i==MEMBERS else "RivalDeLaCarga%d"%i
		member.model_file_override="nuevos/rival_hombre.glb" if i%2==0 else "npc gangsta woman.glb"
		member.add_to_group("mission_critical")
		game.add_child(member)
		member.setup(game,state.get("pos",pos),false,true,pos,"rival",3)
		member.configure([pos,pos+Vector3(1.8,0,0)])
		member.global_position=state.get("pos",pos)
		member.health=clampf(float(state.get("salud",180 if i==MEMBERS else 80)),1,180 if i==MEMBERS else 80)
		member.set_meta("redencion_enemy",i)
		if i==MEMBERS:game.misiones._label_3d(member,"CABECILLA",Color("e4ac77"),2.35)
		gang.append(member)
	mission_car.no_enter=remaining()>0
	if remaining()>0:phase="combate"
	elif phase=="combate":phase="recoger"
	return true

func _count_down():
	for i in gang.size():
		var member=gang[i]
		if not is_instance_valid(member) or member.is_queued_for_deletion() or member.mode=="dead":down[i]=true

func remaining()->int:
	var count:=0
	for flag in down:
		if not flag:count+=1
	return count

func _update_job():
	if not is_instance_valid(mission_car) or mission_car.is_queued_for_deletion() or mission_car.dead or mission_car.global_position.y<-10:
		fail("La camioneta se perdió. Vuelve a la base para reintentar La última carga.")
		return
	_count_down()
	if remaining()==0 and phase=="combate":
		phase="recoger"
		mission_car.no_enter=false
		game.msg(Hints.fmt("Zona despejada. Sube a la camioneta azul [{interact}] y lleva toda la carga a la base."),6)
	if phase=="recoger" and game.player.in_car==mission_car:
		phase="entregar"
		game.msg("Entrega en la base · Entra por el acceso este y estaciónate despacio.",5)
	if remaining()>0:mission_car.no_enter=true

func _delivery_ready()->bool:
	if phase!="entregar" or remaining()!=0 or not is_instance_valid(mission_car) or mission_car.dead:return false
	if mission_car.global_position.distance_to(Places.PARKING)>6 or absf(mission_car.speed)>1.2:return false
	if game.player.in_car!=null:return false
	return game.player.global_position.distance_to(mission_car.global_position)<7.0 and game.wanted()==0

func _complete_joint():
	if joint_done or phase!="entregar" or not _delivery_ready():return
	joint_done=true
	if not reward_paid:
		reward_paid=true
		game.add_money(REWARD)
	phase=""
	_cleanup_job()
	game.player.global_position=Places.PARKING+Vector3(0,0,4)
	game.player.velocity=Vector3.ZERO
	game.msg("La última carga completada · +$%d · Vuelve a casa de Mariana."%REWARD,7)

func _cleanup_job():
	if is_instance_valid(mission_car):
		game.player.forget_vehicle(mission_car)
		mission_car.hide()
		mission_car.collision_layer=0
		mission_car.collision_mask=0
		mission_car.queue_free()
	mission_car=null
	for member in gang:
		if is_instance_valid(member):
			member.hide()
			member.collision_layer=0
			member.collision_mask=0
			member.queue_free()
	gang.clear()
	down.clear()

func fail(reason:String):
	if not is_active():return
	scene.cancel()
	current_scene=""
	_clear_film()
	_cleanup_date()
	date_confessed=false
	phase=""
	_cleanup_job()
	failure_reason=reason
	_sync_story()
	_refresh_host()
	game.msg(reason,5)
	_refresh()

func abandon():
	game.misiones.close_journal()
	fail("Cita cancelada. Puedes volver a buscar a Mariana en su casa." if phase.begins_with("cita_") else "Encargo abandonado. Puedes reintentarlo en la base de los Necios.")

func end_session():
	var interrupted:bool=scene.active
	scene.cancel()
	current_scene=""
	_clear_film()
	if interrupted or not phase.is_empty():game.save_game(persistence_position(game.player.global_position),false,false)

func has_destination()->bool:
	if phase.begins_with("cita_"):return true
	if phase in ["combate","recoger","entregar"]:return true
	if marked=="casa_mariana":return house_available() and _world_free()
	return _world_free() and not marked.is_empty() and marked==stage()

func _goal()->Vector3:
	if phase.begins_with("cita_"):
		if is_instance_valid(date_car) and game.player.in_car!=date_car:return date_car.global_position
		return Places.DATE_PARKING if phase=="cita_ida" else Places.DATE_CAR
	if phase=="combate":
		var nearest:Vector3=Places.refuge(Vector3(0,0.1,-35))
		if game.player.global_position.distance_to(nearest)<65:
			var distance:=INF
			for member in gang:
				if is_instance_valid(member) and member.mode!="dead":
					var d:float=member.global_position.distance_squared_to(game.player.global_position)
					if d<distance:distance=d;nearest=member.global_position
		return nearest
	if phase=="recoger" and is_instance_valid(mission_car):return mission_car.global_position
	if phase=="entregar":return Places.PARKING
	if marked=="casa_mariana":return Places.DOOR
	return Places.BASE if stage()=="encargo" else Places.DOOR

func destination_name()->String:
	if phase.begins_with("cita_"):
		if is_instance_valid(date_car) and game.player.in_car!=date_car:return "Auto con Mariana"
		return "Puesto de comida · Parque" if phase=="cita_ida" else "Casa de Mariana · Regreso"
	match phase:
		"combate":return "Refugio del este · Banda rival"
		"recoger":return "Camioneta azul · Carga interior"
		"entregar":return "Base de los Necios · Acceso este"
	if marked=="casa_mariana":return "Casa de Mariana"
	return "Base de los Necios · Encargo conjunto" if stage()=="encargo" else "Casa de Mariana"

func objective()->String:
	match phase:
		"cita_ida":return "Lleva a Mariana al puesto de comida junto al parque y estaciónate." if is_instance_valid(date_car) and game.player.in_car==date_car else Hints.fmt("Sube al auto con Mariana [{interact}] para conducir al puesto de comida.")
		"cita_vuelta":return "Lleva a Mariana a su casa y estaciónate para despedirte." if is_instance_valid(date_car) and game.player.in_car==date_car else Hints.fmt("Vuelve al mismo auto [{interact}] para llevar a Mariana a casa.")
		"combate":
			var members:=0
			for i in mini(MEMBERS,down.size()):
				if down[i]:members+=1
			return "Rivales: %d/15 · Cabecilla: %s. Evita destruir la camioneta azul."%[members,"eliminado" if down.size()==TOTAL and down[MEMBERS] else "pendiente"]
		"recoger":return Hints.fmt("Sube a la camioneta azul [{interact}]. Toda la carga está dentro; llévala sin destruirla.")
		"entregar":return Hints.fmt("Lleva esa camioneta al acceso este de la base. Estaciónala despacio, pierde la búsqueda policial, baja del carro y entrega [{mug}].")
	if marked=="casa_mariana":return visit_status()
	match stage():
		"cita":return Hints.fmt("Ve a buscar a Mariana a su casa y habla con ella [{mug}] para salir juntos.")
		"encargo":return Hints.fmt("Habla con El Llaves, Zen y el Carnicero en la base [{mug}]. Encargo único · $6,000.")
		"despedida":return Hints.fmt("Vuelve a casa de Mariana y habla con ella [{mug}] · Un nuevo comienzo.")
	return ""

func _build_overlay():
	tracker_panel=PanelContainer.new()
	game.misiones.overlay.add_child(tracker_panel)
	tracker_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tracker_panel.offset_left=-392
	tracker_panel.offset_right=-16
	tracker_panel.offset_top=146
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("111a27d9")
	style.border_color=Data.COLOR
	style.border_width_left=3
	for edge in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:style.set_content_margin(edge,12)
	tracker_panel.add_theme_stylebox_override("panel",style)
	tracker=Label.new()
	tracker.custom_minimum_size=Vector2(350,0)
	tracker.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	tracker.add_theme_font_size_override("font_size",17)
	tracker_panel.add_child(tracker)
	prompt=Label.new()
	game.misiones.overlay.add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left=-420
	prompt.offset_right=420
	prompt.offset_top=-164
	prompt.offset_bottom=-120
	prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size",21)
	prompt.add_theme_color_override("font_color",Data.COLOR)

func _refresh():
	if not is_instance_valid(tracker_panel):return
	var playing:bool=_playing() and not scene.active
	tracker_panel.visible=playing and has_destination() and bool(game.Settings.data.get("mission_details_visible",true))
	prompt.visible=playing
	var title:="Sin mentiras" if phase.begins_with("cita_") else ("La última carga" if not phase.is_empty() or stage()=="encargo" else ("Sin mentiras" if stage()=="cita" else "Un nuevo comienzo"))
	if marked=="casa_mariana" and phase.is_empty():title="Mariana"
	tracker.text=title+"\n"+objective()
	if has_destination():tracker.text+="\n"+destination_name()+" · %d m"%int(game.player.global_position.distance_to(_goal()))
	var action:=interaction() if playing else ""
	prompt.text=Hints.fmt("[{mug}] ")+{"cita":"Salir con Mariana","encargo":"Hablar con los tres contactos","entregar":"Entregar la camioneta y cobrar","despedida":"Hablar con Mariana","mariana_espera":"Hablar con Mariana"}.get(action,"") if not action.is_empty() else ""

func journal(parent:Node):
	if not house_available():return
	var system=game.misiones
	if not unlocked():
		system._jlabel(parent,"MARIANA / CASA AL ESTE DE LA CIUDAD",23,Data.COLOR)
		system._jlabel(parent,visit_status(),16,Color("c8cfdb"))
		_journal_home(parent)
		return
	system._jlabel(parent,"MARIANA / UN NUEVO CAMINO",23,Data.COLOR)
	system._jlabel(parent,"Sin mentiras · "+("COMPLETADA" if truth_done else "DISPONIBLE · Pasa por su casa"),18,Data.COLOR)
	if truth_done:system._jlabel(parent,"Mariana conoce la verdad sobre su padre. La conversación queda guardada en esta partida.",16,Color("c8cfdb"))
	if not truth_done:
		if phase.begins_with("cita_"):system._jlabel(parent,objective(),16,Color("c8cfdb"))
		else:_journal_button(parent,"Marcar casa de Mariana")
	if truth_done and not core_finished() and not joint_done:
		system._jlabel(parent,visit_status(),16,Color("c8cfdb"))
	if truth_done and (core_finished() or joint_done):
		system._jlabel(parent,"La última carga · "+("COMPLETADA" if joint_done else ("EN CURSO" if not phase.is_empty() else "DISPONIBLE")),18,Data.COLOR)
		if not joint_done:
			system._jlabel(parent,"El Llaves, Zen y el Carnicero · 15 rivales y un cabecilla · Entrega del auto en la base · $6,000.",16,Color("c8cfdb"))
			if phase.is_empty():_journal_button(parent,"Marcar reunión en la base")
	if joint_done:
		system._jlabel(parent,"Un nuevo comienzo · "+("COMPLETADA · Moisés eligió dejar a los Necios" if left_necios else "DISPONIBLE · Visita a Mariana"),18,Data.COLOR)
		if not left_necios:_journal_button(parent,"Marcar casa de Mariana")
	if not failure_reason.is_empty():system._jlabel(parent,failure_reason,16,Color("e6aaaa"))
	if not phase.is_empty():system._jbutton(parent,"Cancelar salida con Mariana" if phase.begins_with("cita_") else "Abandonar La última carga",abandon)
	if truth_done:_journal_home(parent)

func _journal_home(parent:Node):
	var button=game.misiones._jbutton(parent,"Marcar casa de Mariana",mark_home)
	button.disabled=not _world_free() or is_active()

func mark_home():
	if game.desenlace!=null and not game.desenlace.is_active():game.desenlace.marked=false
	game.misiones.close_journal()
	if not house_available():return
	marked="casa_mariana"
	game.acto_tres.marked=""
	game.misiones.marked_contact=""
	game.misiones._clear_marker()
	_refresh()

func _journal_button(parent:Node,label:String):
	var button=game.misiones._jbutton(parent,label,mark_next)
	button.disabled=not _world_free() or is_active()

func mark_next():
	game.misiones.close_journal()
	marked=stage()
	game.acto_tres.marked=""
	game.misiones.marked_contact=""
	game.misiones._clear_marker()
	_refresh()

func persistence_position(requested:Vector3)->Vector3:
	if is_instance_valid(date_car) and game.player.in_car==date_car:return date_car.to_global(date_car.exit_offset)
	if scene.active and current_scene in ["recoger","despedida"]:return Places.DOOR+Vector3(0,0,-1.7)
	if is_instance_valid(mission_car) and game.player.in_car==mission_car:
		return mission_car.to_global(mission_car.exit_offset)
	return requested

func serialize()->Dictionary:
	if not phase.is_empty():_count_down()
	var states:Array=[]
	for member in gang:states.append({"pos":member.global_position,"salud":member.health} if is_instance_valid(member) and member.mode!="dead" else {})
	var car:Dictionary={}
	if is_instance_valid(mission_car) and not mission_car.dead:car={"pos":mission_car.global_position,"giro":mission_car.rotation.y,"salud":mission_car.health}
	var date:Dictionary={}
	if is_instance_valid(date_car) and not date_car.dead:date={"pos":date_car.global_position,"giro":date_car.rotation.y,"salud":date_car.health}
	return {"version":3,"confesion":truth_done,"carga":joint_done,"pago":reward_paid,"dejo_necios":left_necios,"fase":phase,"marcada":marked,"bajas":down.duplicate(),"banda":states,"carro":car,"auto_cita":date,"verdad_en_cita":date_confessed}

func restore(data:Dictionary):
	scene.cancel()
	current_scene=""
	_clear_film()
	_cleanup_job()
	_cleanup_date()
	# Reutilizar el personaje al cargar evita duplicados y lo oculta entre espacios.
	if is_instance_valid(mariana):mariana.hide()
	# Haber visto una de estas escenas prueba que la llamada ya ocurrió.
	var saved_truth:bool=bool(data.get("confesion",false)) or bool(data.get("carga",false)) or bool(data.get("dejo_necios",false))
	if house_available() and saved_truth:
		game.acto_tres.call_received=true
		game.acto_tres.meeting_done=true
	truth_done=house_available() and saved_truth
	joint_done=truth_done and (bool(data.get("carga",false)) or bool(data.get("dejo_necios",false)))
	reward_paid=joint_done or (truth_done and bool(data.get("pago",false)))
	left_necios=joint_done and bool(data.get("dejo_necios",false))
	date_confessed=bool(data.get("verdad_en_cita",false)) and not truth_done
	phase=str(data.get("fase","")) if truth_done and core_finished() and not joint_done and _world_free() else ""
	if phase not in ["combate","recoger","entregar"]:phase=""
	failure_reason=""
	if not phase.is_empty():
		var saved_down:Array=data.get("bajas",[])
		for i in TOTAL:down.append(bool(saved_down[i]) if i<saved_down.size() else false)
		if data.get("carro",{}).is_empty() or not _spawn_job(data):
			phase=""
			_cleanup_job()
			failure_reason="La carga no se pudo recuperar. Vuelve a pedir el encargo en la base."
	var date_phase:String=str(data.get("fase",""))
	if house_available() and unlocked() and not truth_done and date_phase in ["cita_ida","cita_vuelta"] and _world_free():
		phase=date_phase
		if not _spawn_date(data.get("auto_cita",{})):
			phase="";date_confessed=false
			failure_reason="El auto de la cita no se pudo recuperar. Vuelve a buscar a Mariana en su casa."
	marked=str(data.get("marcada",stage()))
	if marked!=stage() and marked!="casa_mariana":marked=stage()
	if not house_available():marked=""
	last_stage=stage()
	_refresh_host()
	_refresh()
