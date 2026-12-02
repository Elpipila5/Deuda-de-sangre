extends SceneTree
## Ejecutar con STORY_TEST_ROOT y XDG_DATA_HOME apuntando a una carpeta desechable.
const Place=preload("res://historia/fiesta_lugar.gd")
var game
var story
var player
var checks:=0
var failures:Array[String]=[]

func _init(): call_deferred("run")

func verify(label:String,valid:bool):
	checks+=1
	if not valid: failures.append(label)
	print("FIESTA ","OK " if valid else "FALLO ",label)

func frames():
	await physics_frame
	await process_frame

func position(local:Vector3):
	player.global_position=Place.world(local)
	player.velocity=Vector3.ZERO
	await frames()

func interact() -> bool:
	game.misiones.input_locked=false
	return game.misiones.try_interact()

func finish_scene():
	story.scene.ready_at=0
	story.scene.close()
	await frames()

func wait_until_alone():
	for i in 3600:
		story._process(1.0/60.0)
		if story.private_time>0: break
		if i%180==0: await frames()
	await frames()

func walkable(route:Array) -> bool:
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=player.col.shape
	query.collision_mask=1
	for i in range(route.size()-1):
		var a:Vector3=route[i]
		var b:Vector3=route[i+1]
		var count:=maxi(2,ceili(a.distance_to(b)/0.3))
		for j in count:
			query.transform=Transform3D(Basis(),Place.world(a.lerp(b,float(j)/count))+player.col.position)
			if not game.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():
				print("PASO BLOQUEADO ",a.lerp(b,float(j)/count))
				return false
	return true

func run():
	var sandbox:=OS.get_environment("STORY_TEST_ROOT")
	if sandbox.is_empty() or not OS.get_user_data_dir().begins_with(sandbox+"/"):
		push_error("Esta prueba necesita un directorio de usuario temporal.")
		quit(2)
		return
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 14: await process_frame
	game.set_process(false)
	game.menu.state="play"
	game.menu.root.hide()
	game._start_game()
	load("res://pruebas/datos_progreso.gd").fiesta(game.misiones)
	game.misiones.set_process(false)
	story=game.historia
	story.set_process(false)
	player=game.player
	player.set_physics_process(false)
	for n in get_nodes_in_group("npc")+get_nodes_in_group("car"): n.set_physics_process(false)
	player.health=100
	game.misiones.active_id="zen"
	verify("un encargo activo impide iniciar otra misión",not story.start())
	game.misiones.active_id=""
	game.misiones.open_journal()
	var buttons=game.misiones.journal.find_children("*","Button",true,false)
	verify("el diario conserva el acceso opcional a la historia",buttons.any(func(b):return b.text=="Ir con El Carnicero"))
	game.misiones.close_journal()
	var contact=game.misiones.contacts.carnicero
	player.global_position=contact.global_position+Vector3(0,0,2.2)
	await frames()
	verify("hablar con Carnicero abre sus trabajos sin iniciar otro encargo",interact() and is_instance_valid(game.misiones.journal) and story.phase.is_empty())
	buttons=game.misiones.journal.find_children("*","Button",true,false)
	verify("La fiesta aparece junto a los dos encargos de Carnicero",buttons.any(func(b):return b.text=="Empezar La fiesta") and buttons.filter(func(b):return b.text.begins_with("Aceptar:")).size()==2)
	verify("la lista de trabajos permite desplazarse con el foco",game.misiones.journal.find_children("*","ScrollContainer",true,false).any(func(s):return s.follow_focus))
	for button in buttons:
		if button.text=="Empezar La fiesta": button.pressed.emit();break
	verify("el cuchillo se entrega al aceptar y pertenece a la cámara del jugador",story.knife_issued and is_instance_valid(story.knife) and story.knife.get_parent()==player.cam)
	verify("aceptar con Carnicero abre directamente la cinemática principal",story.phase=="reunion" and game.misiones.director.active and not is_instance_valid(game.misiones.journal) and game.misiones.active_id.is_empty())
	var director=game.misiones.director
	director.input_ready_at=0
	var contact_shot:Vector3=director.stage.goal_look
	director.ui.reveal()
	director.advance()
	verify("el encuadre cambia del Carnicero a Moisés según quién habla",contact_shot.x>0.8 and director.stage.goal_look.x< -0.8 and director.stage.camera.position.x>0)
	director.skip()
	verify("el encargo lleva primero a la charla del guion en casa",story.phase=="preparativos" and game.navigation.destination().pos.is_equal_approx(story.FamilyPlace.FAMILY_DOOR))
	player.global_position=story.FamilyPlace.FAMILY_DOOR+Vector3(2,0,0)
	await frames()
	verify("Armando habla de los cursos de dibujo de Luis",interact() and story.scene.active and story.current_scene=="preparativos" and story.scene.lines.any(func(line):return str(line[1]).contains("cursos de dibujo")))
	var home_poses:Dictionary={}
	for id in story.scene.focus:home_poses[id]=story.scene.focus[id].global_transform
	for i in 6:await frames()
	verify("Moisés y Armando permanecen inmóviles durante la charla",story.scene.focus.keys().all(func(id):return story.scene.focus[id].global_transform.is_equal_approx(home_poses[id]) and not story.scene.focus[id].is_processing()))
	await finish_scene()
	verify("la charla termina sin dejar actores en casa",story.preparations_seen and not is_instance_valid(story.preparations_root))
	verify("el guardado recuerda la charla para no repetirla",game.Settings.Slots.read_config(game.Settings.Slots.active_slot).get_value("historia","fiesta").charla_armando)
	verify("la introducción inicia el viaje de noche",story.phase=="viaje" and is_equal_approx(game.hour,21.0))
	var saved_clock:float=game.hour
	game._update_day_night(120.0)
	verify("la misión mantiene su horario nocturno",is_equal_approx(game.hour,saved_clock))
	await position(Place.ENTRY+Vector3(0,0,2))
	story._process(0.0)
	verify("el padre de Mariana está en la fiesta desde la entrada",story.actors.has("ernesto") and story.actors.ernesto.visible and story.actors.ernesto.model.model_node.scene_file_path=="res://characters/fiesta/ernesto.glb")
	verify("el reparto se carga cerca del salón sin escolta",is_instance_valid(story.cast_root) and story.actors.size()==10 and not story.actors.has("escolta"))
	verify("Mariana usa el modelo adaptado de GitHub",story.actors.mariana.model.model_node.scene_file_path=="res://characters/fiesta/mariana.glb")
	var music_volume:float=game.Settings.data["music"]
	game.Settings.data["music"]=0.0
	story._process(0.0)
	verify("la música de la fiesta respeta el volumen de opciones",story.party_music.volume_db<=-80.0)
	game.Settings.data["music"]=music_volume
	await position(Vector3(0,0.1,-200))
	story._process(0.0)
	await frames()
	verify("el reparto lejano libera sus nodos durante el viaje",not is_instance_valid(story.cast_root) and story.phase=="viaje")
	await position(Place.ENTRY+Vector3(0,0,2))
	story._process(0.0)
	verify("los invitados reaparecen al volver al salón sin escolta",story.actors.size()==10 and not story.actors.has("escolta"))
	game.heat=2
	verify("la entrada exige perder a la policía",interact() and not story.scene.active)
	game.heat=0
	verify("el portero permite entrar a pie",interact() and story.current_scene=="entrada")
	await finish_scene()
	verify("cerrar escena restaura cámara y pausa",story.phase=="explorar" and not paused and root.get_camera_3d()==player.cam)
	var entry_route=[Vector3(0,0.1,-31),Vector3(-4,0.1,-18),Vector3(-4,0.1,-4),Vector3(8,0.1,-4),Vector3(8,0.1,4.7)]
	verify("entrada y acceso al invitado transitables",walkable(entry_route))
	await position(Vector3(8,0.1,4.7))
	verify("la búsqueda comienza con información del invitado",interact() and story.current_scene=="informacion")
	await finish_scene()
	var terrace_route=[Vector3(8,0.1,4.7),Vector3(8,0.1,-3),Vector3(-20,0.1,-3),Vector3(-20,0.1,4),Vector3(-28,0.1,4),Vector3(-28,0.1,9.5)]
	verify("la terraza se alcanza por la puerta lateral",walkable(terrace_route))
	await position(Vector3(-28,0.1,9.5))
	verify("encuentro con Mariana en la terraza",interact() and story.current_scene=="mariana")
	await finish_scene()
	verify("la llegada del objetivo sigue al intercambio de números",story.met_mariana and story.current_scene=="objetivo")
	verify("la cámara muestra al anfitrión cuando llega",story.scene.camera.global_position.distance_to(story.actors.ernesto.global_position)<8.0)
	await finish_scene()
	verify("el cuchillo no permite adelantar el asesinato",not story.can_use_knife() and not story.use_knife())
	await wait_until_alone()
	verify("el anfitrión llega solo al despacho, sin escolta",story.private_time>0 and not story.actors.has("escolta") and story.actors.ernesto.global_position.distance_to(Place.world(Place.PRIVATE))<0.1)
	verify("el padre de Mariana usa Diesel con caminar y caída",story.actors.ernesto.model.model_node.scene_file_path=="res://characters/fiesta/ernesto.glb" and story.actors.ernesto.model.has_action(["walk"]) and story.actors.ernesto.model.has_action(["caer"]))
	# Reubicar temporalmente al guardia de entrada comprueba visión y fallo sin crear escoltas.
	var guard=story.actors.guardia_puerta
	guard.global_position=Place.world(Vector3(24,0.1,17))
	guard.face_point(Place.world(Vector3(18,0.1,17)))
	await position(Vector3(18.6,0.1,17))
	verify("un biombo sólido bloquea la visión del guardia",not story.guard_sees(guard))
	guard.global_position=Place.world(Vector3(26,0.1,14))
	guard.face_point(Place.world(Vector3(26,0.1,22)))
	await position(Vector3(26,0.1,19))
	verify("un guardia orientado hacia el jugador puede verlo",story.guard_sees(guard))
	guard.face_point(Place.world(Vector3(26,0.1,8)))
	verify("un guardia de espaldas no detecta a través de la nuca",not story.guard_sees(guard))
	guard.face_point(Place.world(Vector3(26,0.1,22)))
	story._watch_guards(3.0)
	verify("ser descubierto falla sin completar ni pagar",story.phase=="fallida" and not story.paid)
	await frames()
	story.retry()
	verify("reintento conserva el encuentro de Mariana",story.phase=="seguir" and story.met_mariana and story.current_scene.is_empty() and story.suspicion==0)
	await frames()
	await position(Vector3(-28,0.1,9.5))
	await wait_until_alone()
	var ammo=player.res.duplicate()
	player._switch(0)
	verify("las armas de fuego permanecen guardadas en la fiesta",not player.weapon_equipped and player.res==ammo)
	await position(Place.PRIVATE+Vector3(0,0,-1.3))
	verify("cuchillo disponible detrás del objetivo a solas",story.can_use_knife())
	story._knife_view()
	verify("el cuchillo recibido permanece oculto incluso junto al objetivo",not story.knife.visible and story.knife.scene_file_path=="res://assets/historia/deer_knife.glb" and story.knife.get_parent()==player.cam)
	game.misiones.input_locked=false
	Input.action_press("shoot")
	story._process(0.0)
	Input.action_release("shoot")
	verify("RT o clic inicia el golpe y la revelación",story.target_down and story.current_scene=="revelacion" and story.scene.active)
	verify("el ataque usa deerKnife en la mano y una animación propia",story.actors.moises.model.has_action(["cuchillo"]) and is_instance_valid(story.scene.film_knife) and story.scene.film_knife.scene_file_path=="res://assets/historia/deer_knife.glb" and story.scene.hand_index>=0 and story.scene.intro_left>0.0)
	var interrupted:Dictionary=story.serialize()
	verify("el guardado excluye la misión en curso y el cuchillo",interrupted.fase.is_empty() and not interrupted.pagada and not interrupted.has("cuchillo") and not story.knife_issued and story.knife==null)
	story.scene._process(0.6)
	verify("el impacto activa la reacción de Ernesto",story.scene.impact_done and story.actors.ernesto.one_shot==story.actors.ernesto.model._resolve(["herido"]))
	story.scene._process(0.7)
	verify("la revelación continúa después del ataque",story.scene.intro_left==0.0 and story.scene.ui.visible and story.scene.film_knife==null)
	await finish_scene()
	verify("el asesinato abre la salida discreta",story.phase=="huir" and story.target_down and not story.paid)
	verify("el cuerpo conserva su pose y no colisiona",story.actors.ernesto.get_node("Presencia").collision_layer==0)
	game.save_game(player.global_position,false,false)
	var persisted:=ConfigFile.new()
	persisted.load(game.Settings.SAVE_PATH)
	verify("guardar en plena misión conserva una posición y hora fuera de la fiesta",persisted.get_value("historia","fiesta").fase.is_empty() and persisted.get_value("s","pos").is_equal_approx(story.previous_checkpoint) and is_equal_approx(persisted.get_value("s","hour"),story.previous_hour))
	var escape_route=[Vector3(24,0.1,20),Vector3(26,0.1,16),Vector3(26,0.1,12),Vector3(8,0.1,10),Vector3(8,0.1,-4),Vector3(-4,0.1,-4),Vector3(-4,0.1,-18),Vector3(0,0.1,-31),Place.EXIT]
	verify("salida transitable desde el despacho",walkable(escape_route))
	await position(Place.EXIT)
	story._process(0.0)
	verify("escapar abre los mensajes del día siguiente",story.phase=="mensajes" and story.current_scene=="mensajes" and story.scene.active)
	verify("el epílogo muestra el mensaje de Mariana en el teléfono",story.scene.phone.visible and story.scene.phone.shown.has(0))
	story.scene.ready_at=0
	story.scene.ui.reveal()
	story.scene.advance()
	verify("los pensamientos de Moisés no se envían al chat",story.scene.phone.shown.size()==1)
	for i in 3:
		story.scene.ui.reveal()
		story.scene.advance()
	verify("la conversación muestra sólo mensajes enviados o recibidos",story.scene.phone.shown.size()==4 and not story.scene.phone.shown.has(1))
	var money:int=game.money
	await finish_scene()
	verify("el cierre paga una sola recompensa y libera la ciudad",story.phase=="completada" and story.paid and game.money==money+story.Data.REWARD and not paused and not story.is_active())
	story._complete()
	verify("el cierre repetido no duplica dinero",game.money==money+story.Data.REWARD and not story.start())
	game._apply_save()
	verify("la historia completada persiste",story.phase=="completada" and story.met_mariana and story.target_down and story.paid)
	player.global_position=contact.global_position+Vector3(0,0,2.2)
	await frames()
	verify("Carnicero sigue ofreciendo encargos tras terminar la fiesta",interact() and is_instance_valid(game.misiones.journal))
	buttons=game.misiones.journal.find_children("*","Button",true,false)
	verify("la fiesta terminada no se vuelve a aceptar y conserva los otros tres trabajos",not buttons.any(func(b):return b.text=="Empezar La fiesta") and buttons.filter(func(b):return b.text.begins_with("Aceptar:")).size()==3)
	verify("la fiesta completada no ofrece repetición",not buttons.any(func(b):return b.text.begins_with("Rejugar La fiesta")))
	story._contact_replay()
	verify("la fiesta principal sólo se completa una vez",story.phase=="completada" and not story.replaying and not story.start())
	game.misiones.close_journal()
	game.misiones.open_journal()
	verify("el diario sigue disponible después de la historia",is_instance_valid(game.misiones.journal))
	game.misiones.close_journal()
	verify("el inventario conserva la munición",player.res==ammo)
	var completed:Dictionary=story.serialize()
	var legacy:Dictionary=completed.duplicate(true)
	legacy.version=1
	legacy.fase="seguir"
	legacy.checkpoint="seguir"
	legacy.pagada=false
	story.restore(legacy)
	verify("una partida antigua interrumpida descarta la misión sin cuchillo ni reparto",story.phase.is_empty() and not story.is_active() and story.knife==null and story.actors.is_empty())
	story.abandon()
	story.start()
	story.phase="viaje"
	story._checkpoint()
	var cars=get_nodes_in_group("car").filter(func(car):return car.get_script()==game.CarScript and not car.no_enter)
	if not cars.is_empty():
		player._enter_car(cars[0])
		story.fail("Prueba de reintento desde un vehículo")
		await frames()
		story.retry()
		verify("reintentar desde un coche restaura el jugador a pie",player.in_car==null and story.phase=="viaje" and player.global_position.distance_to(story.checkpoint_position)<0.3)
	else: verify("hay un vehículo disponible para probar reintentos",false)
	story.end_session()
	game._apply_save()
	verify("volver a cargar después de salir no reactiva una misión interrumpida",not story.is_active() and not story.knife_issued and story.knife==null and story.marker.is_empty() and story.actors.is_empty())
	story.restore(completed)
	for node in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):
		node.stop()
		node.stream=null
	await create_timer(0.2).timeout
	var result={"comprobaciones":checks,"fallos":failures,"motor":Engine.get_version_info().string,"metodo":"flujo real de diario, interacciones, cinemáticas, sigilo, colisiones y guardado"}
	var out=FileAccess.open("res://pruebas/resultado_fiesta.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(result,"\t")+"\n")
	out.close()
	print("RESULTADO_FIESTA ",JSON.stringify(result))
	game.queue_free()
	for i in 4: await process_frame
	quit(0 if failures.is_empty() else 1)
