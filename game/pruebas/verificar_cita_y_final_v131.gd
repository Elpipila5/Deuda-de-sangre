extends SceneTree
const Slots=preload("res://save_slots.gd")
var game
var r
var e
var p
var checks:=0
var failures:Array[String]=[]
func _init():call_deferred("run")
func verify(label:String,value:bool):
	checks+=1
	if not value:failures.append(label)
	print("CITA_FINAL ","OK " if value else "FALLO ",label)
func frames(n:=4):
	for i in n:await process_frame
func at(pos:Vector3):
	p.global_position=pos;p.velocity=Vector3.ZERO;game.cam_pos=pos
	await physics_frame;await frames()
func end_scene(controller):
	controller.scene.ready_at=0;controller.scene.close();await frames()
func freeze_enemies():
	for actor in e.gang:
		if is_instance_valid(actor):actor.set_physics_process(false)
	if is_instance_valid(e.boss):e.boss.set_physics_process(false)
func drive_to(pos:Vector3):
	p._enter_car(r.date_car);r.date_car.set_physics_process(false)
	r.date_car.global_position=pos;r.date_car.speed=0;r._update_date();await frames()
func route_clear()->bool:
	var points:Array=[Vector3(405,.1,252),Vector3(405,.1,200),Vector3(322,.1,200),Vector3(280,.1,200),Vector3(40,.1,200),Vector3(40,.1,-12)]
	var shape:=BoxShape3D.new();shape.size=Vector3(2.1,1.45,4.6)
	var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.collision_mask=1
	for i in range(points.size()-1):
		var a:Vector3=points[i];var b:Vector3=points[i+1]
		var basis:=Basis.looking_at(b-a)
		var steps:int=ceili(a.distance_to(b)/2)
		for j in steps+1:
			q.transform=Transform3D(basis,a.lerp(b,float(j)/steps)+Vector3.UP*.95)
			if not game.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():return false
	return true
func qualify():
	game.historia._complete()
	var a=game.acto_tres
	a.call_received=true;a.meeting_done=true;a.moved=true;a.nickname=true;a.confronted=true;a.farewell_done=true
	a.completed={"zen":true,"llaves":true,"carnicero":true,"mudanza":true}
	game.heat=0
func run():
	var sandbox:=OS.get_environment("STORY_TEST_ROOT")
	if sandbox.is_empty() or not OS.get_user_data_dir().begins_with(sandbox+"/"):quit(2);return
	seed(2131)
	game=load("res://main.tscn").instantiate();root.add_child(game);await frames(20)
	game.set_process(false);game.set_physics_process(false)
	game.menu.root.hide();game.menu.state="play";game._start_game()
	r=game.redencion;e=game.desenlace;p=game.player
	for c in [r,e,game.historia,game.acto_tres,game.misiones,game.world_cleanup,game.runtime_safety]:c.set_process(false)
	p.set_physics_process(false);p.invulnerable=true
	for n in get_nodes_in_group("npc")+get_nodes_in_group("car"):n.set_physics_process(false)
	qualify();r.restore({})
	await at(r.Places.DOOR+Vector3(0,0,-1))
	verify("la primera salida sigue empezando al hablar con Mariana en casa",r.start_date() and r.current_scene=="recoger")
	await end_scene(r)
	verify("la recogida termina con controles libres y un trayecto pendiente",not paused and p.active and not p.cutscene and r.phase=="cita_ida" and not r.truth_done and not r.scene.active)
	verify("el auto y su pasajera permanecen protegidos del despawn",is_instance_valid(r.date_car) and r.date_car.is_in_group("mission_critical") and is_instance_valid(r.date_passenger) and r.date_passenger.get_parent()==r.date_car)
	r._refresh_host()
	verify("Mariana no se duplica esperando en casa mientras viaja",(not is_instance_valid(r.mariana) or not r.mariana.visible) and r.date_passenger.is_visible_in_tree())
	verify("la ruta entre la casa y el puesto cabe por las calles existentes",route_clear())
	await at(r.Places.DATE_PARKING)
	r._update_date()
	verify("llegar a pie al puesto no salta el trayecto",r.phase=="cita_ida" and not r.scene.active)
	var other=game.CarScript.new();game.add_child(other);other.setup(Color.GRAY,game)
	other.global_position=r.Places.DATE_PARKING;p._enter_car(other);other.set_physics_process(false)
	r._update_date()
	verify("llegar en otro auto no deja a Mariana atrás",not r.scene.active and r.phase=="cita_ida")
	p._exit_car();other.queue_free();await frames()
	await at(r.date_car.global_position+Vector3(-2,0,0))
	p._enter_car(r.date_car)
	var start:Vector3=r.date_car.global_position
	Input.action_press("veh_accel")
	for i in 32:await physics_frame
	Input.action_release("veh_accel")
	verify("el acelerador mueve realmente el auto de la cita",r.date_car.global_position.distance_to(start)>.1 and p.in_car==r.date_car)
	r.date_car.set_physics_process(false);r.date_car.speed=0
	r.date_car.global_position=Vector3(405,.1,230);r.date_car.health=73
	game.save_game(p.global_position,false,false);game._apply_save();await frames()
	r.date_car.set_physics_process(false)
	verify("guardar y cargar conserva la ida, el auto y su salud",r.phase=="cita_ida" and not r.truth_done and r.date_car.global_position.distance_to(Vector3(405,.1,230))<4 and is_equal_approx(r.date_car.health,73))
	verify("cargar la cita recupera una sola pasajera",get_nodes_in_group("car").filter(func(n):return n.get_meta("mariana_date_car",false) and not n.is_queued_for_deletion()).size()==1 and is_instance_valid(r.date_passenger))
	p._enter_car(r.date_car);r.date_car.set_physics_process(false)
	r.date_car.global_position=r.Places.DATE_PARKING;r.date_car.speed=8;r._update_date()
	verify("el diálogo espera a que estaciones el vehículo",not r.scene.active and r.phase=="cita_ida")
	r.date_car.speed=0;r._update_date();await frames()
	verify("la charla sólo empieza al llegar y detenerte con Mariana",r.current_scene=="confesion" and paused and p.in_car==null and not r.date_passenger.visible)
	verify("la conversación ocurre en el puesto solicitado",r.scene.focus.mariana.global_position.distance_to(r.Places.Previous.DATE)<2)
	await end_scene(r)
	verify("la confesión devuelve el control sin completar la vuelta",r.phase=="cita_vuelta" and r.date_confessed and not r.truth_done and not paused and p.active)
	verify("el auto permanece en el puesto para el regreso",r.date_car.global_position.distance_to(r.Places.DATE_PARKING)<2 and r.date_passenger.visible)
	game.save_game(p.global_position,false,false);game._apply_save();await frames();r.date_car.set_physics_process(false)
	verify("cargar después de la charla conserva el regreso sin repetirla",r.phase=="cita_vuelta" and r.date_confessed and not r.scene.active and not r.truth_done)
	await at(r.Places.DOOR+Vector3(0,0,-1));r._update_date()
	verify("volver solo a la casa no completa la cita",not r.scene.active and not r.truth_done and not r.try_interact())
	await drive_to(r.Places.DATE_CAR)
	verify("devolver el auto inicia la despedida en su casa",r.current_scene=="regreso" and r.scene.focus.mariana.global_position.distance_to(r.Places.DOOR)<2)
	var released=r.date_car
	await end_scene(r)
	verify("la cita se completa después de la vuelta y libera el auto",r.truth_done and r.phase.is_empty() and not is_instance_valid(r.date_car) and not released.is_in_group("mission_critical"))
	verify("el marcador continúa hacia el encargo conjunto",r.stage()=="encargo" and game.navigation.destination().pos.is_equal_approx(r.Places.BASE))
	r.restore({"confesion":true,"carga":true,"dejo_necios":true})
	verify("una partida anterior con la cita completada no obliga a repetirla",r.truth_done and r.joint_done and r.left_necios and r.phase.is_empty())
	# Guardar un golpe fatal antes de la conversación no resucita al personaje.
	e.restore({"zen_salio":true,"fase":"ir_traidores","charla_traidores":true})
	await at(e.Places.entrance(true));verify("el reintento entra al combate sin repetir su presentación",e._begin_battle(true))
	freeze_enemies()
	var llaves=e.gang[0]
	llaves.take_damage(10000,p.global_position,false)
	var shots:int=llaves.shot_count
	llaves.take_damage(10000,p.global_position,false);llaves._cop(20,p)
	verify("el golpe fatal deja a Llaves moribundo sin atacar ni morir todavía",llaves.awaiting_last_words and llaves.mode!="dead" and not llaves.enabled and llaves.shot_count==shots and not llaves.has_node("RagdollEstable"))
	game.save_game(p.global_position,false,false);game._apply_save();await frames();freeze_enemies()
	verify("cargar un golpe fatal conserva al moribundo con cero de vida",e.gang[0].awaiting_last_words and is_zero_approx(e.gang[0].health) and not e.last_words_seen[0])
	e._update_traitors();await frames()
	verify("el primero vencido espera sin interrumpir el combate",not e.scene.active and e.gang[0].awaiting_last_words and not e.traitors_done)
	e.gang[1].take_damage(10000,p.global_position,false);e._update_traitors();await frames()
	verify("los dos dan la advertencia dentro de la misma escena",e.current_scene=="traidores_fin" and str(e.scene.lines).contains("Tornillo va a buscarte") and e.scene.focus.has_all(["llaves","carnicero","moises"]))
	var transform:Transform3D=e.scene.focus.llaves.global_transform
	var rotation:Vector3=e.scene.focus.llaves.model.rotation
	for i in e.scene.lines.size():e.scene.index=i;e.scene.show_line();await frames()
	verify("ambos permanecen inmóviles al cambiar los planos",transform.is_equal_approx(e.scene.focus.llaves.global_transform) and rotation.is_equal_approx(e.scene.focus.llaves.model.rotation))
	llaves=e.gang[0];var carnicero=e.gang[1];await end_scene(e)
	verify("ambos mueren al terminar la conversación y conservan sus ragdolls",e.last_words_seen==[true,true] and llaves.mode=="dead" and carnicero.mode=="dead" and llaves.has_node("RagdollEstable") and carnicero.has_node("RagdollEstable"))
	e._update_traitors();await frames()
	verify("las dos muertes habilitan a Tornillo sin otro diálogo",e.traitors_done and e.phase=="ir_tornillo" and not e.scene.active)
	# La migración permite ver el nuevo cierre sin repetir treinta bajas antiguas.
	var old:Dictionary={"version":1,"zen_salio":true,"traidores":true,"terminada":true,"fase":"","jefe_fuera":true,"grupo":3,"dos_bajas":[true,true],"bajas":[]}
	for i in 30:old.bajas.append(true)
	e.restore(old)
	verify("un final V1.30 habilita el regreso a Mariana sin reiniciar combates",e.phase=="ir_mariana" and not e.finished and e.boss_down and e.defeated()==30 and e.gang.is_empty())
	await at(e.Places.entrance(false))
	var where:Vector3=p.global_position
	e._process(0)
	verify("vencer al jefe no teletransporta al jugador ni abre el final a distancia",not e.scene_active() and not e.try_interact() and p.global_position.is_equal_approx(where))
	verify("el GPS guía hasta casa de Mariana",game.navigation.destination().pos.is_equal_approx(r.Places.DOOR))
	await at(r.Places.DOOR+Vector3(0,0,-1));game.heat=2
	verify("la despedida espera a perder la búsqueda policial",not e.try_interact())
	game.heat=0;verify("la conversación final comienza al visitar la casa",e.try_interact() and e.current_scene=="epilogo")
	verify("padres y hermanos aparecen con sus diseños originales",e.scene.focus.has_all(["alejandro","natalia","armando","luis"]) and e.Data.model("alejandro")=="familia/alejandro.glb" and is_instance_valid(e.scene.focus.alejandro.model.model_node))
	verify("la familia confirma que se irá con Moisés y Mariana",str(e.scene.lines).contains("Nos vamos con ustedes") and str(e.scene.lines).contains("nos vamos todos"))
	var hour:float=game.hour
	await end_scene(e)
	verify("el montaje final pausa combate y oculta HUD conservando a la familia",e.closing.active and paused and not p.active and p.cutscene and not game.hud.visible and e.closing.cast.size()==7)
	verify("la banda sonora es exactamente la del inicio",game.music.playing and game.music.stream.resource_path==game.MENU_THEME and game.find_children("*","AudioStreamPlayer",true,false).filter(func(n):return n.stream!=null and n.stream.resource_path==game.MENU_THEME).size()==1)
	verify("guardar el montaje conserva la hora anterior",is_equal_approx(e.persistence_hour(game.hour),hour))
	e.closing.elapsed=14;e.closing._update(14)
	var camera:Vector3=e.closing.camera.global_position
	var car:Vector3=e.closing.cars[0].global_position
	e.closing.elapsed=21;e.closing._update(21)
	verify("la salida tiene cámara en movimiento y dos autos que se alejan",e.closing.cars.size()==2 and car.distance_to(e.closing.cars[0].global_position)>20 and camera.distance_to(e.closing.camera.global_position)>20)
	e.closing._update(40)
	verify("el montaje termina en una tarjeta con título y agradecimiento",e.closing.fade.color.a==1 and e.closing.title.text=="DEUDA DE SANGRE" and e.closing.subtitle.text.contains("Gracias por jugar"))
	e.end_session();await frames()
	verify("interrumpir los créditos restaura juego, cámara y hora sin completar el final",not e.closing.active and not paused and p.active and not p.cutscene and is_equal_approx(game.hour,hour) and not e.finished and e.phase=="ir_mariana")
	game._apply_save();await frames()
	verify("cargar un montaje interrumpido conserva las treinta bajas",e.phase=="ir_mariana" and e.defeated()==30 and e.boss_down and e.traitors_done and not e.finished)
	await at(r.Places.DOOR+Vector3(0,0,-1));verify("se puede retomar la despedida sin repetir los combates",e.try_interact())
	await end_scene(e)
	e.closing.ready_at=0
	var event:=InputEventJoypadButton.new();event.button_index=JOY_BUTTON_START;event.pressed=true
	e.closing._input(event);await frames()
	verify("Start permite omitir el montaje y confirmar el final una sola vez",e.finished and e.departure_seen and not e.is_active() and not paused and p.active and game.hud.visible)
	verify("el espacio de guardado identifica la historia completada",Slots.describe(1).contains("Historia completada"))
	var saved:Dictionary=e.serialize();e.restore(saved)
	verify("cargar el final nuevo no vuelve a reproducirlo",e.finished and e.departure_seen and e.phase.is_empty() and not e.scene_active())
	e.restore(old);await at(r.Places.DOOR+Vector3(0,0,-1));e.try_interact();await end_scene(e)
	e.closing.ready_at=0;e.closing.elapsed=e.Closing.DURATION-.1;e.closing._process(.2);await frames()
	verify("el montaje también termina automáticamente sin pulsar omitir",e.finished and e.departure_seen and not e.closing.active and not paused and p.active)
	var report:={"comprobaciones":checks,"fallos":failures,"motor":Engine.get_version_info().string,"cita":"ida y vuelta jugables con pasajera y guardado","ultimas_palabras":"Llaves y Carnicero individualmente antes de morir","final":"regreso manual, familia, montaje y música original","duracion_montaje":e.Closing.DURATION}
	var out:=FileAccess.open("res://pruebas/resultado_cita_y_final_v131.json",FileAccess.WRITE);out.store_string(JSON.stringify(report,"\t")+"\n");out.close()
	for n in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):n.stop();n.stream=null
	game.queue_free();await frames(10)
	print("RESULTADO_CITA_FINAL ",checks," comprobaciones; ",failures.size()," fallos")
	quit(0 if failures.is_empty() else 1)
