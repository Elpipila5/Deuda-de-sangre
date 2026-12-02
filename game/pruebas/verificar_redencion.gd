extends SceneTree
const Slots=preload("res://save_slots.gd")
var game
var r
var a
var m
var p
var checks:=0
var failures:Array[String]=[]

func _init():call_deferred("run")
func verify(label:String,value:bool):
	checks+=1
	if not value:failures.append(label)
	print("REDENCION ","OK " if value else "FALLO ",label)
func frames(n:=3):
	for i in n:await process_frame
func at(pos:Vector3):
	p.global_position=pos
	p.velocity=Vector3.ZERO
	await physics_frame
	await frames(2)
func interact()->bool:
	m.input_locked=false
	return m.try_interact()
func end_scene():
	r.scene.ready_at=0
	r.scene.close()
	await frames()
func drive_date(destination:Vector3):
	p._enter_car(r.date_car);r.date_car.set_physics_process(false)
	r.date_car.global_position=destination;r.date_car.speed=0
	r._update_date();await frames()
func freeze_job():
	for node in r.gang:
		if is_instance_valid(node):node.set_physics_process(false)
	if is_instance_valid(r.mission_car):r.mission_car.set_physics_process(false)
func capsule_clear(pos:Vector3)->bool:
	var shape:=CapsuleShape3D.new()
	shape.radius=.32
	shape.height=1.7
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=shape
	query.collision_mask=1
	query.transform=Transform3D(Basis(),pos+Vector3.UP*.88)
	return game.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()
func car_route_clear(points:Array,yaw:float)->bool:
	var shape:=BoxShape3D.new()
	shape.size=Vector3(2.15,1.5,4.7)
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=shape
	query.collision_mask=1
	for point in points:
		query.transform=Transform3D(Basis(Vector3.UP,yaw),point+Vector3.UP*.85)
		if not game.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():return false
	return true
func cameras_clear()->bool:
	for i in r.scene.lines.size():
		r.scene.index=i
		r.scene.show_line()
		var key:String=r.scene.lines[i][0]
		var subject:Node3D=r.scene.focus[key]
		var point:Vector3=subject.global_position+Vector3.UP*1.15
		if r.scene.camera.global_position.distance_to(point)<1.7:return false
		var query:=PhysicsRayQueryParameters3D.create(point,r.scene.camera.global_position,1|8)
		if not game.get_world_3d().direct_space_state.intersect_ray(query).is_empty():return false
	return true
func ready_story():
	game.historia.paid=true
	a.call_received=true
	a.elapsed_hours=73
	a.completed={"zen":true,"llaves":true,"carnicero":true,"mudanza":true}
	a.moved=true
	a.confronted=true
	a.farewell_done=true
	a.nickname=true
	a.active_id=""
	a.phase=""
	game.heat=0
func destroy_rivals(leave_boss:=false):
	for i in r.gang.size():
		if leave_boss and i==r.MEMBERS:continue
		if is_instance_valid(r.gang[i]) and r.gang[i].mode!="dead":r.gang[i].take_damage(1000,p.global_position,false)
	r._update_job()
	await frames()
func start_joint():
	await at(r.Places.BASE+Vector3(0,0,2.5))
	verify("la reunión se acepta en la base",interact() and r.current_scene=="encargo")
	verify("los tres contactos participan en el mismo encargo",r.scene.focus.has_all(["moises","llaves","zen","carnicero"]))
	verify("los cuatro planos de la reunión muestran al interlocutor sin obstáculos",cameras_clear())
	await end_scene()
	freeze_job()
	await frames()

func run():
	var sandbox:=OS.get_environment("STORY_TEST_ROOT")
	if sandbox.is_empty() or not OS.get_user_data_dir().begins_with(sandbox+"/"):quit(2);return
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await frames(18)
	game.set_process(false)
	game.set_physics_process(false)
	game.menu.root.hide()
	game.menu.state="play"
	game._start_game()
	r=game.redencion;a=game.acto_tres;m=game.misiones;p=game.player
	for controller in [r,a,m,game.historia,game.world_cleanup]:controller.set_process(false)
	p.set_physics_process(false)
	p.health=100000
	for node in get_nodes_in_group("npc")+get_nodes_in_group("car"):node.set_physics_process(false)
	verify("la nueva historia espera a la fiesta y la llamada",not r.unlocked() and r.stage().is_empty() and not r.start_date())
	game.historia.paid=true
	verify("terminar la fiesta no se salta los tres días",not r.unlocked())
	a.call_received=true
	a.meeting_done=true # Un encuentro visto en V1.28.4 todavía permite la confesión nueva.
	r.restore({})
	r._sync_story()
	verify("una partida antigua conserva disponible la confesión",r.stage()=="cita" and not r.truth_done and a.meeting_done)
	verify("el mapa marca la casa de Mariana",game.navigation.destination().pos.is_equal_approx(r.Places.DOOR))
	verify("la puerta y las dos posiciones de conversación son transitables",capsule_clear(r.Places.DOOR) and capsule_clear(r.Places.DOOR+Vector3(-1.3,0,0)) and capsule_clear(r.Places.DOOR+Vector3(1,0,0)))
	var paths:Array=game.outer_paths.filter(func(path):return path.pts[-1].is_equal_approx(Vector3(405,0,263)))
	verify("la casa tiene un camino conectado a la avenida y suelo nivelado",paths.size()==1 and is_zero_approx(game.terrain.h(405,270)))
	await at(a.Places.DATE)
	verify("la cita no empieza en el puesto ni a distancia",not interact() and not r.start_date())
	await at(r.Places.DOOR+Vector3(0,0,-1))
	r._refresh_host()
	verify("Mariana espera en su casa sin giros ni animaciones",is_instance_valid(r.mariana) and r.mariana.visible and not r.mariana.is_processing() and r.mariana.find_children("*","AnimationMixer",true,false).all(func(node):return not node.active))
	verify("hablar en la casa inicia únicamente una cinemática",interact() and r.current_scene=="recoger" and r.gang.is_empty() and not is_instance_valid(r.mission_car))
	verify("la escena bloquea armas y oculta las interfaces",m.blocks_player_input() and p.cutscene and not p.active and not game.hud.visible and paused)
	verify("los planos de la casa tienen espacio frente al hablante",cameras_clear())
	var positions:Dictionary={}
	for key in r.scene.focus:positions[key]=r.scene.focus[key].global_transform
	await frames(8)
	verify("los personajes permanecen inmóviles durante la conversación",r.scene.focus.keys().all(func(key):return positions[key].is_equal_approx(r.scene.focus[key].global_transform)))
	await end_scene()
	verify("recoger a Mariana devuelve el control para conducir",r.phase=="cita_ida" and not r.scene.active and is_instance_valid(r.date_car) and p.active)
	await drive_date(r.Places.DATE_PARKING)
	verify("la salida lleva al puesto junto al parque",r.current_scene=="confesion" and r.scene.focus.mariana.global_position.distance_to(a.Places.DATE)<2)
	var texts:=""
	for line in r.scene.lines:texts+=line[1]+"\n"
	verify("Moisés confiesa y Mariana acepta la verdad del padre",texts.contains("Yo maté a tu papá") and texts.contains("Se lo merecía") and texts.contains("No te odio"))
	verify("ningún plano de la cita queda tapado por el helicóptero o el puesto",cameras_clear())
	r.scene.index=0;r.scene.show_line()
	var first_shot:Vector3=r.scene.camera.global_position
	r.scene.index=1;r.scene.show_line()
	verify("la cámara cambia según quién habla",r.scene.camera.global_position.distance_to(first_shot)>.5)
	r.end_session()
	verify("interrumpir la cita restaura cámara y controles sin darla por completada",not r.truth_done and not r.scene.active and not paused and p.active and not p.cutscene and game.hud.visible and get_root().get_viewport().get_camera_3d()==p.cam)
	game._apply_save()
	await frames()
	verify("cargar una cita interrumpida conserva el auto y el trayecto",not r.truth_done and r.phase=="cita_ida" and is_instance_valid(r.date_car) and r.date_car.global_position.distance_to(r.Places.DATE_PARKING)<4)
	await drive_date(r.Places.DATE_PARKING)
	verify("la conversación interrumpida se puede retomar en el puesto",r.current_scene=="confesion")
	await end_scene()
	verify("la confesión devuelve el control para conducir de regreso",r.phase=="cita_vuelta" and r.date_confessed and not r.truth_done and not r.scene.active)
	await drive_date(r.Places.DATE_CAR)
	verify("la confesión incluye el regreso a casa",r.current_scene=="regreso" and not r.truth_done)
	await end_scene()
	verify("la cita termina una vez, en casa y con manos libres",r.truth_done and a.meeting_done and not r.scene.active and not p.weapon_equipped and p.global_position.distance_to(r.Places.DOOR)<3)
	verify("el encargo conjunto respeta los pendientes anteriores",r.stage().is_empty() and not r.start_joint() and not r.joint_done)
	ready_story()
	r._sync_story()
	verify("la historia continúa en la base después de los pendientes",r.stage()=="encargo" and game.navigation.destination().pos.is_equal_approx(r.Places.BASE))
	var ordinary_progress:Dictionary=m.serialize()
	var money:int=game.money
	await start_joint()
	verify("hay quince rivales físicos y un cabecilla distinto",r.gang.size()==16 and r.gang.all(func(node):return node is CharacterBody3D) and r.gang[15].health==180 and r.gang[15].get_meta("redencion_enemy")==15)
	verify("los dieciséis enemigos nacen fuera de paredes y objetos",r.gang.all(func(node):return capsule_clear(node.global_position)))
	verify("el carro tiene carga dentro, protección y acceso bloqueado",r.mission_car.no_enter and r.mission_car.is_in_group("mission_critical") and r.mission_car.get_node("CargaInterior").get_child_count()==18)
	var escape:Array=[]
	for z in range(-38,14,2):escape.append(r.Places.refuge(Vector3(0,.1,z)))
	verify("la camioneta cabe por la puerta del depósito y la salida del refugio",car_route_clear(escape,PI/2))
	var delivery:Array=[]
	for x in range(-358,-339,2):delivery.append(Vector3(x,.1,-80))
	verify("el acceso este de la base permite estacionar el carro",car_route_clear(delivery,PI/2))
	p._enter_car(r.mission_car)
	verify("no se puede subir antes de eliminar a toda la banda",p.in_car==null)
	var checkpoint:Vector3=game.checkpoint_pos

	var protected_id:int=r.mission_car.get_instance_id()
	game.world_cleanup._update_vehicles(120)
	await frames()
	verify("la limpieza de un minuto conserva la camioneta de misión",is_instance_valid(r.mission_car) and r.mission_car.get_instance_id()==protected_id)
	for i in 3:r.gang[i].take_damage(1000,p.global_position,false)
	r.gang[4].take_damage(19,p.global_position,false)
	r.mission_car.health=93
	r._update_job()
	game.save_game(p.global_position,false,false)
	game._apply_save()
	await frames()
	freeze_job()
	verify("cargar a mitad del combate conserva las bajas y la salud",r.phase=="combate" and r.remaining()==13 and r.gang[0]==null and is_equal_approx(r.gang[4].health,61) and is_equal_approx(r.mission_car.health,93))
	var live:Array=get_nodes_in_group("mission_critical").filter(func(node):return node.has_meta("redencion_enemy") and not node.is_queued_for_deletion())
	verify("cargar no duplica ni resucita los enemigos",live.size()==13 and get_nodes_in_group("car").filter(func(node):return node.has_meta("redencion_car") and not node.is_queued_for_deletion()).size()==1)
	await destroy_rivals(true)
	verify("quince bajas no bastan si el cabecilla sigue vivo",r.remaining()==1 and r.phase=="combate" and r.mission_car.no_enter and r.objective().contains("15/15") and not r._delivery_ready())
	r.gang[15].take_damage(1000,p.global_position,false)
	r._update_job()
	verify("eliminar al cabecilla y la banda permite recoger el carro",r.remaining()==0 and r.phase=="recoger" and not r.mission_car.no_enter and not r.joint_done)
	r.mission_car.take_damage(1000)
	r._update_job()
	await frames()
	verify("destruir el carro falla sin pagar ni borrar la confesión",r.phase.is_empty() and not r.joint_done and r.truth_done and game.money==money and r.gang.is_empty() and checkpoint.is_equal_approx(game.checkpoint_pos))
	await start_joint()
	await destroy_rivals()
	p._enter_car(r.mission_car)
	r._update_job()
	verify("subir a la camioneta correcta activa la entrega",r.phase=="entregar" and p.in_car==r.mission_car and game.navigation.destination().pos.is_equal_approx(r.Places.PARKING))
	game.save_game(p.global_position,false,false)
	game._apply_save()
	await frames()
	freeze_job()
	verify("cargar dentro del carro reaparece al lado sin referencias liberadas",r.phase=="entregar" and p.in_car==null and (p.near_car==null or is_instance_valid(p.near_car)) and p.global_position.distance_to(r.mission_car.global_position)<4 and r.remaining()==0)
	r.mission_car.global_position=r.Places.PARKING
	r.mission_car.speed=4
	await at(r.Places.PARKING+Vector3(0,0,4))
	verify("la entrega exige estacionar despacio",not r._delivery_ready() and not interact())
	r.mission_car.speed=0
	p._enter_car(r.mission_car)
	verify("la entrega indica bajar y hablar, igual que los controles a pie",not r._delivery_ready() and r.objective().contains("baja del carro"))
	p._exit_car()
	await at(r.Places.PARKING+Vector3(0,0,4))
	game.heat=2
	verify("la entrega espera a perder la búsqueda policial",not r._delivery_ready())
	game.heat=0
	var other=game.spawn_parked_at(r.Places.PARKING+Vector3(0,0,9),0,Color.WHITE,false)
	other.set_physics_process(false)
	p._enter_car(other)
	verify("otro carro no se puede entregar como la carga",not r._delivery_ready())
	p._exit_car()
	await at(r.Places.PARKING+Vector3(0,0,4))
	verify("la entrega correcta abre el cierre con los tres contactos",interact() and r.current_scene=="entrega" and r.scene.focus.has_all(["llaves","zen","carnicero"]))
	verify("el pago espera al cierre de la entrega",game.money==money and not r.joint_done)
	await end_scene()
	verify("el cierre paga una sola vez y retira los objetivos",r.joint_done and r.reward_paid and game.money==money+6000 and not is_instance_valid(r.mission_car) and r.gang.is_empty() and p.in_car==null)
	r._complete_joint()
	verify("un cierre repetido no duplica el dinero",game.money==money+6000)
	verify("los encargos nuevos no cambian las repeticiones anteriores",m.serialize().get("veces_variante")==ordinary_progress.get("veces_variante"))
	verify("la última visita se marca otra vez en casa de Mariana",r.stage()=="despedida" and game.navigation.destination().pos.is_equal_approx(r.Places.DOOR))
	await at(a.Places.DATE)
	verify("la última conversación tampoco empieza en otro lugar",not r.start_farewell())
	await at(r.Places.DOOR+Vector3(0,0,-1))
	verify("la despedida empieza en su casa y solo es cinemática",interact() and r.current_scene=="despedida" and r.scene.focus.size()==2 and r.gang.is_empty())
	verify("la conversación final mantiene los dos encuadres despejados",cameras_clear())
	verify("la decisión de dejar a los Necios no se aplica antes de terminar",not r.left_necios)
	m.marked_contact="zen"
	a.marked="base"
	await end_scene()
	verify("Moisés elige abandonar a los Necios e irse con Mariana",r.left_necios and r.stage().is_empty() and not r.has_destination() and not r.is_active())
	verify("la decisión cierra los encargos de los tres contactos",not m.can_accept("zen") and not m.can_accept("llaves") and not m.can_accept("carnicero") and not a._free())
	verify("la decisión retira los marcadores anteriores y deja continuar con Zen",m.marked_contact.is_empty() and a.marked.is_empty() and (game.navigation.destination().is_empty() or game.navigation.destination().pos.is_equal_approx(m.contacts.zen.global_position)))
	await at(a.Places.NEW_HOME_REST)
	verify("seguir explorando permite descansar en la casa propia",interact() and a.interaction()=="descansar")
	verify("el final conserva dinero, armas y las partidas",game.money==money+6000 and p.owned[0] and Slots.has_save(1) and Slots.describe(1).contains("Un nuevo comienzo"))
	game.save_game(p.global_position,false,false)
	var slot_hash:=FileAccess.get_sha256(Slots.path_for(1))
	game.Settings.select_slot(2)
	game._start_game()
	verify("una partida nueva no hereda la traición ni las misiones",not r.truth_done and not r.joint_done and not r.left_necios and m.can_accept("zen") and FileAccess.get_sha256(Slots.path_for(1))==slot_hash)
	game.Settings.select_slot(1)
	game._apply_save()
	await frames()
	verify("la partida original recupera historia, dinero y ruptura",r.truth_done and r.joint_done and r.reward_paid and r.left_necios and game.money==money+6000 and not m.can_accept("zen"))
	m.open_journal()
	var labels:Array=m.journal.find_children("*","Label",true,false)
	verify("el diario cuenta la historia sin títulos de actos",not labels.any(func(node):return node.text.contains("ACTO 1") or node.text.contains("ACTO 2") or node.text.contains("ACTO 3")))
	verify("el diario explica la decisión y no ofrece más encargos",labels.any(func(node):return node.text.contains("eligió dejar")) and not m.journal.find_children("*","Button",true,false).any(func(node):return node.text.contains("Elegir normal") or node.text.contains("Marcar contacto")))
	m.close_journal()
	r.left_necios=false
	r.joint_done=false
	r.truth_done=false
	a.call_received=true
	r._sync_story()
	game.Settings.data.mission_details_visible=false
	r._refresh()
	verify("el botón para ocultar indicaciones también controla estas misiones",not r.tracker_panel.visible)
	var report:={"comprobaciones":checks,"fallos":failures,"motor":Engine.get_version_info().string,"enemigos":15,"cabecillas":1,"mariana":"dos misiones cinematográficas desde su casa","guardado":"por espacio, con migración desde V1.28.4"}
	var out:=FileAccess.open("res://pruebas/resultado_redencion.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(report,"\t")+"\n")
	out.close()
	# Dejar terminar los emisores breves de las bajas antes de desmontar la escena.
	await create_timer(1.3).timeout
	for node in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):node.stop();node.stream=null
	game.queue_free()
	await frames(3)
	print("REDENCION_RESULTADO ",checks," comprobaciones; ",failures.size()," fallos")
	quit(0 if failures.is_empty() else 1)
