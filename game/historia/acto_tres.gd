extends Node
## Continuación persistente por partida: tres encargos únicos, mudanza y regreso de Mariana.
const Data=preload("res://historia/acto_tres_guion.gd")
const Places=preload("res://historia/acto_tres_lugares.gd")
const Actor=preload("res://historia/personaje_fiesta.gd")
const Scene=preload("res://historia/escena_mundo.gd")
const Guard=preload("res://misiones/guardia.gd")
const Car=preload("res://car.gd")
const RaceCar=preload("res://historia/rival_carrera.gd")
const Truck=preload("res://cargo_truck.gd")
const Locations=preload("res://misiones/locaciones.gd")
const Hints=preload("res://input_hints.gd")
const GANG_SIZE=20
const CALL_AFTER_HOURS=72.0
var game
var active_id:=""
var phase:=""
var completed:Dictionary={}
var elapsed_hours:=0.0
var moved:=false
var confronted:=false
var farewell_done:=false
var nickname:=false
var call_received:=false
var meeting_done:=false
var marked:=""
var failure_reason:=""
var loaded:=0
var unloaded:=0
var carrying:=false
var scene:CanvasLayer
var current_scene:=""
var pending_brief:=""
var closing_brief:=false
var film_root:Node3D
var family_root:Node3D
var family:Dictionary={}
var visitor:Node3D
var bag:Node3D
var move_truck:Node3D
var truck_cargo:Node3D
var gang:Array=[]
var gang_down:Array=[]
var race_car:Node3D
var rivals:Array=[]
var gate_index:=0
var countdown:=0.0
var race_time:=0.0
var race_previous:=Vector3.ZERO
var gate_visual:Node3D
var tracker_panel:PanelContainer
var tracker:Label
var prompt:Label

func _ready():
	scene=Scene.new()
	scene.game=game
	add_child(scene)
	scene.speaker_names.merge(Data.NAMES,true)
	scene.finished.connect(_scene_finished)
	game.misiones.director.finished.connect(_brief_finished)
	Places.date_stall(game)
	Places.furnish_new_home(game)
	_build_overlay()
	_refresh()

func unlocked()->bool:
	return game.historia!=null and game.historia.paid

func is_active()->bool:
	return not active_id.is_empty()

func scene_active()->bool:
	return scene.active or not pending_brief.is_empty()

func controls_weapons()->bool:
	return active_id=="llaves" and phase in ["parrilla","salida","carrera"]

func _playing()->bool:
	return game.menu.state=="play" and not get_tree().paused and game.player.active and not game.player.dead and not game.player.cutscene

func _free()->bool:
	if game.desenlace!=null and game.desenlace.is_active():return false
	if game.redencion!=null and (game.redencion.is_active() or game.redencion.left_necios):return false
	return unlocked() and _playing() and not is_active() and game.misiones.active_id.is_empty() and not game.historia.is_active() and not scene_active() and not game.misiones.director.active and not game.misiones.arrival.active

func _build_overlay():
	tracker_panel=PanelContainer.new()
	game.misiones.overlay.add_child(tracker_panel)
	tracker_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tracker_panel.offset_left=-392
	tracker_panel.offset_right=-16
	tracker_panel.offset_top=148
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("101822ed")
	style.border_color=Data.COLOR
	style.border_width_left=4
	style.set_corner_radius_all(8)
	for edge in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:style.set_content_margin(edge,14)
	tracker_panel.add_theme_stylebox_override("panel",style)
	tracker=Label.new()
	tracker.custom_minimum_size.x=344
	tracker.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	tracker.add_theme_font_size_override("font_size",18)
	tracker_panel.add_child(tracker)
	prompt=Label.new()
	game.misiones.overlay.add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left=-430
	prompt.offset_right=430
	prompt.offset_top=-158
	prompt.offset_bottom=-95
	prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	prompt.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	prompt.add_theme_font_size_override("font_size",22)
	prompt.add_theme_constant_override("outline_size",5)
	prompt.add_theme_color_override("font_outline_color",Color.BLACK)
	for control in [tracker_panel,tracker,prompt]:control.mouse_filter=Control.MOUSE_FILTER_IGNORE

func _process(delta:float):
	if not unlocked():
		tracker_panel.hide()
		prompt.hide()
		return
	if _playing():
		advance_time(delta)
		if game.player.global_position.distance_to(Places.FAMILY)<45:_ensure_family()
		if is_instance_valid(family_root):
			var near:bool=game.player.global_position.distance_to(Places.FAMILY)<65
			family_root.visible=near
			for actor in family.values():actor.set_lod(near,near)
		if active_id=="llaves":_update_race(delta)
		elif active_id=="carnicero" and phase=="objetivo":_update_gang()
		elif active_id=="mudanza":_update_move()
		if active_id=="zen" and phase=="objetivo" and is_instance_valid(visitor):
			visitor.face_point(game.player.global_position)
		_maybe_call()
	_refresh()

func advance_time(delta:float):
	# El reloj narrativo usa el mismo ritmo de 12 minutos por día, incluso con cielo fijo.
	if unlocked() and _playing():elapsed_hours+=maxf(0,delta)*24.0/game.DAY_LENGTH_SECONDS

func _maybe_call():
	if call_received or elapsed_hours<CALL_AFTER_HOURS or not _free() or game.player.in_car!=null or game.wanted()>0:return
	_open_scene("llamada")

func _new_actor(root:Node3D,file:String,title:String,pos:Vector3)->Node3D:
	var actor=Actor.new()
	root.add_child(actor)
	actor.setup(file,title,Data.COLOR)
	actor.global_position=pos
	actor.face_dir(Vector3.RIGHT)
	return actor

func _ensure_family():
	if moved or farewell_done:
		_clear_family()
		return
	if confronted:
		for id in ["alejandro","natalia"]:
			if is_instance_valid(family.get(id)):
				family[id].hide()
				family[id].queue_free()
			family.erase(id)
	if is_instance_valid(family_root):return
	family_root=Node3D.new()
	family_root.name="FamiliaDeMoises"
	game.add_child(family_root)
	if not confronted:
		family["alejandro"]=_new_actor(family_root,"familia/alejandro.glb","Alejandro",Places.FAMILY_ROOM+Vector3(-0.5,0,0.7))
		family["natalia"]=_new_actor(family_root,"familia/natalia.glb","Natalia",Places.FAMILY_ROOM+Vector3(-0.9,0,-1.1))
	family["armando"]=_new_actor(family_root,"familia/armando.glb","Armando",Places.FAMILY_ROOM+Vector3(-1.4,0,1.6))
	family["luis"]=_new_actor(family_root,"familia/luis.glb","Luis",Places.FAMILY_ROOM+Vector3(-1.5,0,-2.0))

func _clear_family():
	if is_instance_valid(family_root):
		family_root.hide()
		family_root.queue_free()
	family_root=null
	family.clear()

func _open_scene(id:String)->bool:
	if id=="encuentro" and game.redencion!=null:return game.redencion.start_date()
	if scene.active:return false
	_clear_film()
	film_root=Node3D.new()
	game.add_child(film_root)
	var cast:Dictionary={}
	var hero_pos:Vector3=game.player.global_position
	if id in ["familia","hermanos"]:
		_ensure_family()
		cast=family.duplicate()
		hero_pos=Places.FAMILY_ROOM+Vector3(1.6,0,0)
	elif id=="vecino":cast["vecino"]=visitor
	elif id=="encuentro":cast["mariana"]=_new_actor(film_root,"mariana anivatins v3.glb","Mariana",Places.DATE+Vector3(-1.2,0,-0.5))
	elif id=="apodo":cast["maton"]=_new_actor(film_root,"nuevos/rival_hombre.glb","Integrante de los Necios",Places.BASE+Vector3(0,0,1.5))
	elif id=="mudanza":hero_pos=Places.NEW_HOME_REST
	var hero=_new_actor(film_root,"moisex.glb","Moisés",hero_pos)
	cast["moises"]=hero
	if cast.size()>1:
		for key in cast:
			if key=="moises":continue
			cast[key].face_point(hero_pos)
			hero.face_point(cast[key].global_position)
			break
	else:hero.face_dir(Vector3.BACK)
	var lines:Array=Data.dialogue(id).duplicate(true)
	if id=="llamada":
		for entry in lines:entry.append("moises")
	current_scene=id
	var started:bool=scene.play({"familia":"La verdad en casa","hermanos":"Antes de irte","mudanza":"Una nueva casa","apodo":"Un nombre en los Necios","llamada":"Llamada de Mariana","encuentro":"Volver a salir","vecino":"Paquete equivocado"}.get(id,"Después de la fiesta"),lines,cast,"llamada_mariana" if id=="llamada" else id,"mudanza_inicio" if id=="familia" else "")
	if not started:
		current_scene=""
		_clear_film()
	return started

func _scene_finished():
	var id:=current_scene
	current_scene=""
	_clear_film()
	match id:
		"vecino":
			if active_id!="zen" or phase!="objetivo":return
			phase="volver"
			_remove_visitor()
			game.msg("Paquete recuperado. Devuélvelo a Zen.",4)
		"familia":
			confronted=true
			_ensure_family()
			phase="empacar"
			_spawn_bag()
		"hermanos":
			farewell_done=true
			_clear_family()
			phase="cargar"
		"mudanza":
			moved=true
			confronted=true
			farewell_done=true
			_clear_family()
			completed["mudanza"]=true
			active_id=""
			phase=""
			_cleanup_job()
			game.player.global_position=Places.NEW_HOME_DOOR+Vector3(-2,0,0)
			game.player.velocity=Vector3.ZERO
			game.checkpoint_pos=Places.NEW_HOME_DOOR
			game.msg("Mudanza completada · La mansión es tu nueva casa y punto de descanso.",6)
		"apodo":
			nickname=true
			marked=""
			game.msg("Ahora te conocen como Moisex entre los Necios.",5)
		"llamada":
			call_received=true
			marked="mariana"
			game.msg("Mariana volvió a la ciudad. Pasa a buscarla a su casa para salir juntos.",6)
		"encuentro":
			meeting_done=true
			marked=""
			game.msg("Encuentro con Mariana completado · Continuará.",5)
	game.save_game(Places.NEW_HOME_DOOR if id=="mudanza" else game.player.global_position,false,false)
	_refresh()

func _clear_film():
	if is_instance_valid(film_root):film_root.queue_free()
	film_root=null

func contact_offer(parent:Node,id:String):
	if not unlocked() or not Data.JOBS.has(id):return
	var system=game.misiones
	var panel:=PanelContainer.new()
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("292735")
	style.border_color=Data.JOBS[id].color
	style.border_width_left=4
	for edge in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:style.set_content_margin(edge,14)
	panel.add_theme_stylebox_override("panel",style)
	parent.add_child(panel)
	var box:=VBoxContainer.new()
	panel.add_child(box)
	system._jlabel(box,"DESPUÉS DE LA FIESTA / "+str(Data.JOBS[id].titulo),22,Data.JOBS[id].color)
	system._jlabel(box,str(Data.JOBS[id].resumen),17,Color.WHITE)
	if completed.get(id,false):system._jlabel(box,"COMPLETADA · Encargo único de la historia.",16,Color("a7d6ae"))
	else:
		system._jlabel(box,"Pago: $%d"%int(Data.JOBS[id].recompensa),16,Color("e5bf7c"))
		var button=system._jbutton(box,"Aceptar: "+str(Data.JOBS[id].titulo),_offer_accept.bind(id))
		button.disabled=is_active() or not system.active_id.is_empty()

func _offer_accept(id:String):
	game.misiones.close_journal()
	if game.player.in_car!=null or not game.misiones._can_reach(game.misiones.contacts[id]):return
	start_job(id)

func start_job(id:String)->bool:
	if not Data.JOBS.has(id) or completed.get(id,false) or not _free():return false
	pending_brief=id
	closing_brief=false
	if not game.misiones.director.play(id,false,game,false,Data.briefing(id)):
		pending_brief=""
		return false
	return true

func _brief_finished(_skipped:bool):
	if pending_brief.is_empty():return
	var id:=pending_brief
	var closing:=closing_brief
	pending_brief=""
	closing_brief=false
	if closing:
		if active_id==id and phase=="volver":_complete_job(id)
		return
	if completed.get(id,false) or is_active():return
	active_id=id
	phase="objetivo"
	marked=""
	failure_reason=""
	game.misiones.marked_contact=""
	game.misiones._clear_marker()
	if id=="zen":_spawn_neighbor()
	elif id=="llaves":
		phase="parrilla"
		_spawn_race()
	elif id=="carnicero":
		gang_down.clear()
		for i in GANG_SIZE:gang_down.append(false)
		_spawn_gang([])
	game.msg(str(Data.JOBS[id].titulo)+" · "+objective(),6)
	_refresh()

func _complete_job(id:String):
	if completed.get(id,false) or active_id!=id or phase!="volver":return
	completed[id]=true
	active_id=""
	phase=""
	_cleanup_job()
	game.add_money(int(Data.JOBS[id].recompensa))
	game.save_game(game.player.global_position,false,false)
	game.msg(str(Data.JOBS[id].titulo)+" · Completada · +$%d"%int(Data.JOBS[id].recompensa),6)
	if all_jobs_done() and not nickname:
		marked="base"
		game.msg("Los Necios quieren verte en la base. Te has ganado un nombre.",6)

func all_jobs_done()->bool:
	for id in Data.JOBS:
		if not completed.get(id,false):return false
	return true

func _spawn_neighbor():
	_remove_visitor()
	visitor=Actor.new()
	game.add_child(visitor)
	visitor.setup("npc men.glb","Vecino",Data.JOBS.zen.color)
	visitor.global_position=Places.PACKAGE_NPC
	visitor.show_tag("Vecino · paquete equivocado",Data.JOBS.zen.color)
	var box=game.add_box(visitor,Vector3(0,0.75,-0.3),Vector3(0.45,0.35,0.35),game.mat(Color("987b54")),false)
	box.name="PaqueteConfundido"

func _remove_visitor():
	if is_instance_valid(visitor):visitor.queue_free()
	visitor=null

func _spawn_gang(states:Array):
	for actor in gang:
		if is_instance_valid(actor):actor.queue_free()
	gang.clear()
	for i in GANG_SIZE:
		if i<gang_down.size() and gang_down[i]:
			gang.append(null)
			continue
		var local:=Vector3(-24+(i%5)*12,0.08,-24+int(i/5)*6.0)
		var pos:Vector3=Locations.point("carnicero",2,local)
		var guard=Guard.new()
		guard.model_file_override="nuevos/rival_hombre.glb" if i%2==0 else "npc gangsta woman.glb"
		guard.add_to_group("mission_critical")
		game.add_child(guard)
		guard.setup(game,pos,false,true,pos,"rival",3.0)
		guard.configure([pos,pos+Vector3(1.8,0,0)])
		guard.health=75.0
		guard.set_meta("acto_tres_enemy",i)
		if i<states.size() and states[i] is Dictionary:
			guard.global_position=states[i].get("pos",pos)
			guard.health=clampf(float(states[i].get("salud",75)),1,75)
		gang.append(guard)

func _update_gang():
	for i in gang.size():
		if is_instance_valid(gang[i]) and gang[i].mode=="dead":gang_down[i]=true
	var remaining:=0
	for down in gang_down:
		if not down:remaining+=1
	if remaining==0 and gang_down.size()==GANG_SIZE:
		phase="volver"
		game.msg("20/20 rivales fuera de combate. Regresa con El Carnicero.",5)

func _spawn_race():
	_clear_race()
	race_car=Car.new()
	race_car.variant_override=1
	race_car.add_to_group("mission_critical")
	game.add_child(race_car)
	race_car.setup(Color("e4b947"),game)
	race_car.global_position=Places.RACE_START+Vector3(2,0,0)
	race_car.max_speed=36.0
	race_car.health=180.0
	race_car.max_health=180.0
	game.misiones._label_3d(race_car,"Auto de El Llaves",Data.JOBS.llaves.color,2.2)
	for i in 3:
		var rival=RaceCar.new()
		rival.variant_override=1
		rival.add_to_group("mission_critical")
		game.add_child(rival)
		rival.setup([Color("b84a46"),Color("4a7fa6"),Color("dfdfd7")][i],game)
		rival.global_position=Places.RACE_START+Vector3(-2 if i%2==0 else 2,0,7+(i/2)*6)
		rival.route=Places.ROUTE.duplicate()
		rival.pace=20.0+i*0.8
		rival.no_enter=true
		rival.set_meta("locked_message","Ese auto es de un rival. Usa el auto amarillo de El Llaves.")
		rival.ai=true
		rivals.append(rival)
	gate_index=0
	race_time=0
	countdown=3.0
	race_previous=Places.RACE_START
	_show_gate()

func _update_race(delta:float):
	if phase=="volver":return
	for rival in rivals:
		if not is_instance_valid(rival) or rival.dead:
			fail("La carrera se canceló al quedar fuera un rival. Reintenta con El Llaves.")
			return
	if not is_instance_valid(race_car) or race_car.dead:
		fail("El auto de El Llaves fue destruido. Habla con él para reintentar.")
		return
	if phase=="parrilla":
		if game.player.in_car==race_car:
			phase="salida"
			countdown=3.0
			game.player.holster_weapon()
		return
	if phase not in ["salida","carrera"]:return
	if game.player.in_car!=race_car:
		fail("Bajaste del auto de la carrera. Habla con El Llaves para reintentar.")
		return
	if phase=="salida":
		race_car.speed=0
		race_car.global_position=Places.RACE_START+Vector3(2,0,0)
		race_car.rotation.y=0
		countdown=maxf(0,countdown-delta)
		if countdown<=0:
			phase="carrera"
			for rival in rivals:rival.running=true
			game.msg("¡Ya! Pasa por los controles en orden y llega primero.",3)
		return
	game.player.holster_weapon()
	race_time+=delta
	for rival in rivals:
		if is_instance_valid(rival) and rival.finished:
			fail("Otro corredor llegó primero. Vuelve con El Llaves para reintentar.")
			return
	var pos:Vector3=race_car.global_position
	var gate:Vector3=Places.ROUTE[gate_index]
	var closest:Vector3=Geometry3D.get_closest_point_to_segment(gate,race_previous,pos)
	if closest.distance_to(gate)<9 and absf(pos.y-gate.y)<3:
		gate_index+=1
		if gate_index>=Places.ROUTE.size():
			phase="volver"
			for rival in rivals:
				if is_instance_valid(rival):rival.running=false
			if is_instance_valid(gate_visual):gate_visual.queue_free()
			gate_visual=null
			game.msg("¡Primer lugar! · %.1f s · Vuelve con El Llaves."%race_time,6)
		else:_show_gate()
	race_previous=pos
	if race_time>240:fail("Se acabó el tiempo de la carrera. Puedes reintentar con El Llaves.")

func _show_gate():
	if is_instance_valid(gate_visual):gate_visual.queue_free()
	gate_visual=Node3D.new()
	game.add_child(gate_visual)
	gate_visual.position=Places.ROUTE[gate_index]
	game.misiones._ring(gate_visual,7.5,Data.JOBS.llaves.color)
	game.misiones._label_3d(gate_visual,"CONTROL %d / %d"%[gate_index+1,Places.ROUTE.size()],Data.JOBS.llaves.color,3.0)

func _clear_race():
	if is_instance_valid(race_car):
		game.player.forget_vehicle(race_car)
		race_car.queue_free()
	race_car=null
	for rival in rivals:
		if is_instance_valid(rival):
			game.player.forget_vehicle(rival)
			rival.queue_free()
	rivals.clear()
	if is_instance_valid(gate_visual):gate_visual.queue_free()
	gate_visual=null

func start_move()->bool:
	if moved or not _free() or game.player.in_car!=null or not _near(Places.FAMILY_DOOR,8.0):return false
	active_id="mudanza"
	marked=""
	loaded=0
	unloaded=0
	carrying=false
	_spawn_truck({})
	if confronted:
		phase="cargar" if farewell_done else "empacar"
		_spawn_bag()
	else:
		phase="familia"
		_open_scene("familia")
	return true

func _spawn_bag():
	if is_instance_valid(bag):bag.queue_free()
	bag=Node3D.new()
	game.add_child(bag)
	bag.global_position=Places.BAG
	for i in 3:
		var box=game.add_box(bag,Vector3((i%2)*0.5,0.22+int(i/2)*0.4,0),Vector3(0.46,0.4,0.4),game.mat(Color("8b7054")),false)
		box.name="RopaYRecuerdos_"+str(i)
	game.misiones._label_3d(bag,"Ropa y recuerdos",Data.COLOR,1.4)

func _spawn_truck(state:Dictionary):
	if is_instance_valid(move_truck):
		game.player.forget_vehicle(move_truck)
		move_truck.queue_free()
	move_truck=Truck.new()
	move_truck.add_to_group("mission_critical")
	game.add_child(move_truck)
	move_truck.setup(Color("899caa"),game)
	move_truck.global_position=state.get("pos",Places.TRUCK_HOME)
	move_truck.rotation.y=float(state.get("giro",-PI/2.0))
	move_truck.health=clampf(float(state.get("salud",180)),1,180)
	move_truck.no_enter=phase not in ["conducir","descargar","instalar"]
	move_truck.set_meta("locked_message","Carga las tres cajas en la parte trasera antes de conducir el camión de mudanza.")
	game.misiones._label_3d(move_truck,"Camión de mudanza",Data.COLOR,3.2)
	_refresh_cargo()

func _refresh_cargo():
	if not is_instance_valid(move_truck):return
	if is_instance_valid(truck_cargo):truck_cargo.queue_free()
	truck_cargo=Node3D.new()
	move_truck.add_child(truck_cargo)
	for i in maxi(0,loaded-unloaded):
		game.add_box(truck_cargo,Vector3(-0.5+i*0.5,1.3,1.3),Vector3(0.45,0.6,0.65),game.mat(Color("ad8b5e")),false)

func _truck_back()->Vector3:
	return move_truck.global_transform*Vector3(0,0.1,3.4) if is_instance_valid(move_truck) else Places.TRUCK_HOME

func _update_move():
	if not is_instance_valid(move_truck) or move_truck.dead:
		fail("El camión fue destruido. Reintenta la mudanza desde la casa familiar.")
		return
	if phase=="conducir" and move_truck.global_position.distance_to(Places.NEW_HOME_PARKING)<11 and absf(move_truck.speed)<1.2:
		phase="descargar"
		game.msg("Ya llegaste. Baja del camión y descarga las pertenencias por detrás.",5)

func _near(pos:Vector3,radius:=3.2)->bool:
	if game.player.global_position.distance_to(pos)>radius:return false
	var a:Vector3=game.player.global_position+Vector3.UP*1.2
	var b:Vector3=pos+Vector3.UP*1.2
	if a.distance_squared_to(b)<0.02:return true
	var query:=PhysicsRayQueryParameters3D.create(a,b,1,[game.player.get_rid()])
	return game.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func interaction()->String:
	if game.desenlace!=null and game.desenlace.is_active():return ""
	if game.redencion!=null and game.redencion.is_active():return ""
	if not unlocked() or not _playing() or scene_active() or game.misiones.blocks_player_input() or game.player.in_car!=null:return ""
	if is_active():
		if active_id=="zen" and phase=="objetivo" and is_instance_valid(visitor) and _near(visitor.global_position):return "vecino"
		if Data.JOBS.has(active_id) and phase=="volver" and game.misiones._can_reach(game.misiones.contacts[active_id]):return "entregar"
		if active_id=="mudanza":
			if phase=="empacar" and _near(Places.BAG):return "empacar"
			if phase=="cargar" and _near(Places.BAG):return "caja"
			if phase=="llevar_caja" and _near(_truck_back(),3.4):return "cargar"
			if phase=="descargar" and _near(_truck_back(),3.4) and absf(move_truck.speed)<1.2:return "descargar"
			if phase=="instalar" and _near(Places.NEW_HOME_DOOR,4):return "instalar"
		return ""
	if not game.misiones.active_id.is_empty() or game.historia.is_active():return ""
	var rest:Vector3=Places.NEW_HOME_REST if moved else Places.FAMILY_REST
	if _near(rest,2.5) and game.wanted()==0:return "descansar"
	if game.redencion!=null and game.redencion.left_necios:return ""
	if not moved and _near(Places.FAMILY_DOOR,7.5):return "mudanza"
	if all_jobs_done() and not nickname and _near(Places.BASE,4):return "apodo"
	return ""

func try_interact()->bool:
	var action:=interaction()
	match action:
		"vecino":return _open_scene("vecino")
		"entregar":
			pending_brief=active_id
			closing_brief=true
			if not game.misiones.director.play(active_id,true,game,false,Data.briefing(active_id)):
				pending_brief=""
				closing_brief=false
			return true
		"mudanza":return start_move()
		"empacar":return _open_scene("hermanos")
		"caja":
			carrying=true
			phase="llevar_caja"
			game.msg("Caja recogida. Llévala a la parte trasera del camión.",3)
		"cargar":
			loaded+=1
			carrying=false
			phase="cargar" if loaded<3 else "conducir"
			_refresh_cargo()
			if loaded==3:
				move_truck.no_enter=false
				if is_instance_valid(bag):bag.queue_free()
				bag=null
				game.msg("Todo cargado. Usa este camión para llevar la mudanza a tu nueva casa.",5)
		"descargar":
			unloaded+=1
			_refresh_cargo()
			if unloaded==3:
				phase="instalar"
				game.msg("Todo descargado. Entra a tu nueva casa para terminar la mudanza.",4)
		"instalar":return _open_scene("mudanza")
		"apodo":return _open_scene("apodo")
		"encuentro":return _open_scene("encuentro")
		"descansar":
			elapsed_hours+=8
			game._apply_time(game.hour+8)
			game.player.heal(100)
			game.save_game(game.player.global_position,false,false)
			game.msg("Descansaste ocho horas. Han pasado %.1f días desde la fiesta."%(elapsed_hours/24.0),4)
		_:return false
	_refresh()
	return true

func has_destination()->bool:
	if game.desenlace!=null and game.desenlace.has_destination():return false
	if game.redencion!=null and (game.redencion.has_destination() or game.redencion.left_necios):return false
	if not unlocked():return false
	return is_active() or (game.misiones.active_id.is_empty() and not marked.is_empty() and marked!="mariana")

func _goal()->Vector3:
	if active_id=="zen" and phase!="volver":return Places.PACKAGE_NPC
	if Data.JOBS.has(active_id) and phase=="volver":return game.misiones.contacts[active_id].global_position
	if active_id=="llaves":return Places.ROUTE[mini(gate_index,Places.ROUTE.size()-1)] if phase=="carrera" else Places.RACE_START
	if active_id=="carnicero":
		var nearest:Vector3=Locations.point("carnicero",2,Vector3(0,0.1,-31))
		if game.player.global_position.distance_to(nearest)<60:
			var distance:=INF
			for member in gang:
				if is_instance_valid(member) and member.mode!="dead":
					var d:float=member.global_position.distance_squared_to(game.player.global_position)
					if d<distance:distance=d;nearest=member.global_position
		return nearest
	if active_id=="mudanza":
		match phase:
			"familia":return Places.FAMILY_ROOM
			"empacar","cargar":return Places.BAG
			"llevar_caja","descargar":return _truck_back()
			"conducir":return Places.NEW_HOME_PARKING
			"instalar":return Places.NEW_HOME_DOOR
	if marked=="mudanza":return Places.FAMILY_DOOR
	if marked=="base":return Places.BASE
	if Data.JOBS.has(marked):return game.misiones.contacts[marked].global_position
	return Places.DATE

func destination_name()->String:
	if Data.JOBS.has(active_id):
		if phase=="volver":return "Entrega · "+str(Data.briefing(active_id).nombre)
		if active_id=="llaves":return "Control %d / 8"%(gate_index+1) if phase=="carrera" else "Parrilla · Auto de El Llaves"
		if active_id=="carnicero":return "Banda rival · Camino del este"
		return "Vecino · Paquete equivocado"
	if active_id=="mudanza":return {"cargar":"Recoger caja en casa","llevar_caja":"Parte trasera del camión","conducir":"Estacionamiento de tu nueva casa","descargar":"Descargar el camión","instalar":"Tu nueva casa"}.get(phase,"Casa familiar · Ropa y recuerdos")
	if marked=="mudanza":return "Casa familiar · Mudanza"
	if marked=="base":return "Base de los Necios"
	if Data.JOBS.has(marked):return str(Data.briefing(marked).nombre)+" · "+str(Data.JOBS[marked].titulo)
	return "Mariana · Puesto junto al parque"

func objective()->String:
	if Data.JOBS.has(active_id) and phase=="volver":return "Habla con el contacto para entregar el encargo y cobrar."
	match active_id:
		"zen":return Hints.fmt("Habla con el vecino [{mug}]. Confundió el paquete de Zen con uno suyo.")
		"llaves":
			if phase=="parrilla":return Hints.fmt("Sube al auto amarillo de El Llaves [{interact}] para competir.")
			if phase=="salida":return "Salida en %d…"%maxi(1,int(ceil(countdown)))
			var rank:=1
			for rival in rivals:
				if is_instance_valid(rival) and (rival.next_gate>gate_index or rival.next_gate==gate_index and rival.global_position.distance_squared_to(Places.ROUTE[gate_index])<race_car.global_position.distance_squared_to(Places.ROUTE[gate_index])):rank+=1
			return "Posición %d/4 · Control %d/8 · %.1f s. Debes llegar primero."%[rank,gate_index+1,race_time]
		"carnicero":
			var down:=0
			for flag in gang_down:
				if flag:down+=1
			return "Despeja el refugio del este · Rivales fuera de combate: %d/20."%down
		"mudanza":return {"familia":"Habla con tus padres.","empacar":"Recoge tu ropa y habla con tus hermanos.","cargar":"Recoge una caja en la casa · Cargadas: %d/3."%loaded,"llevar_caja":"Lleva la caja al camión y cárgala por detrás · %d/3."%loaded,"conducir":"Conduce el camión a la mansión. Estaciónalo despacio en el acceso oeste.","descargar":"Baja y descarga por detrás · Descargadas: %d/3."%unloaded,"instalar":"Entra a tu nueva casa para establecerla como hogar."}.get(phase,"")
	if marked=="mudanza":return "Acércate a la casa familiar y habla con tus padres para empezar la mudanza."
	if marked=="base":return "Los Necios quieren verte después de los tres encargos."
	if Data.JOBS.has(marked):return "Habla con el contacto y elige «"+str(Data.JOBS[marked].titulo)+"»."
	return "Mariana regresó. Encuéntrala para comer algo tranquilo y conversar."

func _refresh():
	if not is_instance_valid(tracker_panel):return
	var playing:=unlocked() and _playing()
	tracker_panel.visible=playing and has_destination() and bool(game.Settings.data.get("mission_details_visible",true))
	prompt.visible=playing
	tracker.text=(str(Data.JOBS[active_id].titulo) if Data.JOBS.has(active_id) else ("Mudanza" if active_id=="mudanza" else "Después de la fiesta"))+"\n"+objective()
	if has_destination():tracker.text+="\n"+destination_name()+" · %d m"%int(game.player.global_position.distance_to(_goal()))
	var action:=interaction() if playing else ""
	prompt.text=Hints.fmt("[{mug}] ")+{"vecino":"Hablar con el vecino","entregar":"Entregar encargo","mudanza":"Hablar con tus padres · Mudanza","empacar":"Recoger ropa y hablar con tus hermanos","caja":"Recoger caja","cargar":"Cargar caja en el camión","descargar":"Descargar caja","instalar":"Entrar a tu nueva casa","apodo":"Hablar con los Necios","encuentro":"Hablar con Mariana","descansar":"Descansar ocho horas"}.get(action,"") if not action.is_empty() else ""
	if active_id=="llaves" and phase=="salida":prompt.text="SALIDA EN %d"%maxi(1,int(ceil(countdown)))

func fail(reason:String):
	if not is_active():return
	scene.cancel()
	current_scene=""
	_clear_film()
	active_id=""
	phase=""
	failure_reason=reason
	_cleanup_job()
	game.msg(reason,6)
	_refresh()

func abandon():
	game.misiones.close_journal()
	fail("Encargo abandonado. Puedes volver a aceptarlo sin perder las misiones completadas.")

func _cleanup_job():
	_remove_visitor()
	_clear_race()
	for member in gang:
		if is_instance_valid(member):member.queue_free()
	gang.clear()
	if is_instance_valid(move_truck):
		game.player.forget_vehicle(move_truck)
		move_truck.queue_free()
	move_truck=null
	truck_cargo=null
	if is_instance_valid(bag):bag.queue_free()
	bag=null

func journal(parent:Node):
	if game.redencion!=null and game.redencion.left_necios:return
	var system=game.misiones
	if not unlocked():return
	system._jlabel(parent,"ASUNTOS PENDIENTES",23,Data.COLOR)
	if not failure_reason.is_empty():system._jlabel(parent,failure_reason,16,Color("e6aaaa"))
	for id in ["zen","llaves","carnicero"]:
		system._jlabel(parent,str(Data.JOBS[id].titulo)+" · "+("COMPLETADA" if completed.get(id,false) else ("EN CURSO" if active_id==id else "DISPONIBLE")),19,Data.JOBS[id].color)
		system._jlabel(parent,str(Data.JOBS[id].resumen),16,Color("c8cfdb"))
		if not completed.get(id,false):system._jbutton(parent,"Ir con "+str(Data.briefing(id).nombre),_mark.bind(id)).disabled=is_active() or not system.active_id.is_empty()
	system._jlabel(parent,"MUDANZA · "+("COMPLETADA" if moved else ("EN CURSO" if active_id=="mudanza" else "DISPONIBLE")) if confronted else "CASA FAMILIAR · VISITA PENDIENTE",20,Data.COLOR)
	system._jlabel(parent,"Casa familiar al suroeste → camión de carga → mansión junto al salón. Puedes descansar ocho horas en casa." if confronted else "Vuelve a la casa familiar y habla con tus padres.",16,Color("c8cfdb"))
	if not moved:system._jbutton(parent,"Marcar casa familiar",_mark.bind("mudanza")).disabled=is_active() or not system.active_id.is_empty()
	if all_jobs_done() and not nickname:system._jbutton(parent,"Visitar a los Necios · Un nuevo apodo",_mark.bind("base")).disabled=is_active()
	if is_active():system._jbutton(parent,"Abandonar encargo actual",abandon)

func _mark(id:String):
	game.misiones.close_journal()
	marked=id
	game.misiones.marked_contact=""
	game.misiones._clear_marker()
	_refresh()

func persistence_position(requested:Vector3)->Vector3:
	if active_id=="mudanza" and is_instance_valid(move_truck) and game.player.in_car==move_truck:
		return move_truck.global_transform*move_truck.exit_offset+Vector3.UP*0.15
	# Una carrera cargada vuelve a una parrilla justa para los cuatro corredores.
	if active_id=="llaves" and phase in ["salida","carrera"]:return Places.RACE_START+Vector3(5,0,0)
	return requested

func serialize()->Dictionary:
	if active_id=="carnicero" and phase=="objetivo":_update_gang()
	var states:Array=[]
	for member in gang:
		states.append({"pos":member.global_position,"salud":member.health} if is_instance_valid(member) and member.mode!="dead" else {})
	var truck:Dictionary={}
	if is_instance_valid(move_truck) and not move_truck.dead:truck={"pos":move_truck.global_position,"giro":move_truck.rotation.y,"salud":move_truck.health}
	return {"version":2,"completadas":completed.duplicate(),"horas":elapsed_hours,"mudanza":moved,"discusion":confronted,"despedida":farewell_done,"apodo":nickname,"llamada":call_received,"encuentro":meeting_done,"activa":active_id,"fase":phase,"marcada":marked,"cargadas":loaded,"descargadas":unloaded,"caja_en_mano":carrying,"camion":truck,"banda_bajas":gang_down.duplicate(),"banda":states}

func restore(data:Dictionary):
	scene.cancel()
	if not pending_brief.is_empty():game.misiones.director.cancel()
	pending_brief=""
	current_scene=""
	_clear_film()
	_clear_family()
	_cleanup_job()
	completed=data.get("completadas",{}).duplicate() if unlocked() else {}
	elapsed_hours=maxf(0,float(data.get("horas",0))) if unlocked() else 0
	moved=bool(data.get("mudanza",false)) and unlocked()
	confronted=(bool(data.get("discusion",false)) or moved) and unlocked()
	# Las partidas anteriores ya habían terminado la despedida al empezar a cargar.
	var past_farewell:bool=data.get("activa","")=="mudanza" and data.get("fase","") in ["cargar","llevar_caja","conducir","descargar","instalar"]
	farewell_done=unlocked() and (moved or bool(data.get("despedida",past_farewell)))
	if farewell_done:confronted=true
	nickname=bool(data.get("apodo",false)) and unlocked()
	call_received=(bool(data.get("llamada",false)) or bool(data.get("encuentro",false))) and unlocked()
	meeting_done=bool(data.get("encuentro",false)) and call_received
	marked=str(data.get("marcada","")) if unlocked() else ""
	active_id=str(data.get("activa","")) if unlocked() else ""
	phase=str(data.get("fase","")) if not active_id.is_empty() else ""
	failure_reason=""
	loaded=clampi(int(data.get("cargadas",0)),0,3)
	unloaded=clampi(int(data.get("descargadas",0)),0,loaded)
	carrying=bool(data.get("caja_en_mano",false))
	gang_down.clear()
	for i in GANG_SIZE:gang_down.append(bool(data.get("banda_bajas",[])[i]) if i<data.get("banda_bajas",[]).size() else false)
	if not game.misiones.active_id.is_empty() or not (Data.JOBS.has(active_id) or active_id=="mudanza") or completed.get(active_id,false):
		active_id=""
		phase=""
	if active_id=="zen":
		if phase!="volver":
			phase="objetivo"
			_spawn_neighbor()
	elif active_id=="llaves":
		if phase!="volver":
			phase="parrilla"
			_spawn_race()
	elif active_id=="carnicero":
		if phase!="volver":
			phase="objetivo"
			_spawn_gang(data.get("banda",[]))
	elif active_id=="mudanza":
		if phase not in ["empacar","cargar","llevar_caja","conducir","descargar","instalar"]:phase="empacar" if confronted else "familia"
		_spawn_truck(data.get("camion",{}))
		if phase in ["empacar","cargar","llevar_caja"]:_spawn_bag()
		if phase=="familia":
			active_id=""
			phase=""
			_cleanup_job()
	_refresh()
