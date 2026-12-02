extends SceneTree
const Places=preload("res://historia/acto_tres_lugares.gd")
const Slots=preload("res://save_slots.gd")
var game
var a
var p
var m
var checks:=0
var failures:Array[String]=[]

func _init():call_deferred("run")
func verify(label:String,value:bool):
	checks+=1
	if not value:failures.append(label)
	print("ACTO_III ","OK " if value else "FALLO ",label)
func frames(count:=3):
	for i in count:await process_frame
func at(pos:Vector3):
	p.global_position=pos
	p.velocity=Vector3.ZERO
	await physics_frame
	await process_frame
func interact()->bool:
	m.input_locked=false
	return m.try_interact()
func end_scene():
	a.scene.ready_at=0
	a.scene.close()
	await frames()
func end_brief():
	m.director._finish(true)
	await frames()
func accept(id:String):
	await at(m.contacts[id].global_position+Vector3(0,0,2.2))
	m.input_locked=false
	m.open_offer(id)
	var choices=m.journal.find_children("*","Button",true,false)
	var found:=false
	for button in choices:
		if button.text=="Aceptar: "+str(a.Data.JOBS[id].titulo):button.pressed.emit();found=true;break
	verify("el contacto permite aceptar el nuevo encargo: "+id,found and m.director.active and a.pending_brief==id)
	await end_brief()
	verify("la introducción activa su misión: "+id,a.active_id==id)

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
	a=game.acto_tres
	p=game.player
	m=game.misiones
	a.set_process(false)
	m.set_process(false)
	game.historia.set_process(false)
	p.set_physics_process(false)
	p.health=100000
	for node in get_nodes_in_group("npc")+get_nodes_in_group("car"):node.set_physics_process(false)
	verify("los tres encargos y la mudanza esperan a la fiesta",not a.unlocked() and not a.start_job("zen") and not a.start_move())
	game.historia._complete()
	verify("terminar la fiesta desbloquea el Acto III sin sumar repeticiones",a.unlocked() and a.completed.is_empty() and m.party_progress()==0)
	var basic:Dictionary=m.serialize()
	await accept("zen")
	verify("el vecino real y el destino coinciden",is_instance_valid(a.visitor) and game.navigation.destination().pos.is_equal_approx(a.visitor.global_position))
	await at(a.visitor.global_position+Vector3(0,0,2))
	verify("el paquete se recupera hablando, sin combate",interact() and a.scene.active and a.current_scene=="vecino")
	await end_scene()
	verify("recuperarlo exige volver con Zen para cobrar",a.phase=="volver" and not a.completed.get("zen",false))
	await at(m.contacts.zen.global_position+Vector3(0,0,2))
	var money:int=game.money
	verify("Zen recibe la entrega mediante su conversación",interact() and m.director.active)
	await end_brief()
	verify("Zen paga una sola vez y completa el encargo",a.completed.get("zen",false) and game.money==money+3000 and not a.is_active())
	a._complete_job("zen")
	verify("un cierre duplicado no vuelve a pagar",game.money==money+3000 and not a.start_job("zen"))
	verify("los encargos nuevos no alteran el requisito de 30",m.serialize().get("veces_variante",{})==basic.get("veces_variante",{}))
	await accept("llaves")
	verify("hay un auto propio y tres rivales físicos",is_instance_valid(a.race_car) and a.rivals.size()==3 and a.rivals.all(func(c):return c is CharacterBody3D and c.no_enter))
	p._enter_car(a.race_car)
	a._update_race(.01)
	verify("subir al auto inicia una cuenta regresiva",a.phase=="salida" and a.countdown>2.5)
	a._update_race(3.1)
	verify("la salida activa simultáneamente a los rivales",a.phase=="carrera" and a.rivals.all(func(c):return c.running))
	a.race_car.set_physics_process(false)
	for c in a.rivals:c.set_physics_process(false)
	a.race_car.global_position=Places.ROUTE[-1]
	a._update_race(.1)
	verify("ir directamente a la meta no gana sin los controles",a.gate_index==0 and a.phase=="carrera")
	a.race_previous=Places.RACE_START
	for gate in Places.ROUTE:
		a.race_car.global_position=gate
		a._update_race(2)
	verify("los ocho controles en orden permiten ganar",a.phase=="volver" and a.gate_index==8)
	p._exit_car()
	await at(m.contacts.llaves.global_position+Vector3(0,0,2))
	verify("el ganador vuelve a entregar a El Llaves",interact() and m.director.active)
	await end_brief()
	verify("la carrera entrega su recompensa y limpia los autos",a.completed.get("llaves",false) and a.rivals.is_empty() and not is_instance_valid(a.race_car))
	# Segunda partida de prueba: una derrota auténtica no se puede cobrar.
	var progress:Dictionary=a.serialize()
	a.completed.erase("llaves")
	await accept("llaves")
	p._enter_car(a.race_car)
	a._update_race(.01)
	a._update_race(3.1)
	a.rivals[0].finished=true
	a._update_race(.1)
	verify("un rival que termina primero causa derrota",not a.is_active() and not a.completed.get("llaves",false) and a.failure_reason.contains("primero"))
	a.restore(progress)
	await accept("carnicero")
	verify("la banda tiene exactamente veinte objetivos protegidos del streaming",a.gang.size()==20 and a.gang.all(func(n):return is_instance_valid(n) and n.is_in_group("mission_critical")))
	var shape:=PhysicsShapeQueryParameters3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.28
	capsule.height=1.7
	shape.shape=capsule
	shape.collision_mask=1
	var positions_clear:=true
	for member in a.gang:
		shape.transform=Transform3D(Basis(),member.global_position+Vector3.UP*.88)
		if not game.get_world_3d().direct_space_state.intersect_shape(shape,1).is_empty():positions_clear=false
	verify("los veinte puestos están fuera de paredes y cajas",positions_clear)
	a.gang[0].take_damage(200,Vector3.ZERO,true)
	a.gang[1].take_damage(200,Vector3.ZERO,true)
	a._update_gang()
	var saved:Dictionary=a.serialize()
	a.restore(saved)
	verify("guardar y cargar conserva las dos bajas sin duplicar enemigos",a.gang_down.filter(func(v):return v).size()==2 and a.gang.filter(func(v):return is_instance_valid(v)).size()==18)
	for member in a.gang:
		if is_instance_valid(member):member.take_damage(200,Vector3.ZERO,true)
	a._update_gang()
	verify("el pago se habilita sólo al completar veinte bajas",a.phase=="volver" and not a.completed.get("carnicero",false))
	await at(m.contacts.carnicero.global_position+Vector3(0,0,2))
	verify("El Carnicero abre la entrega final",interact() and m.director.active)
	await end_brief()
	verify("los tres encargos completos abren la visita por el apodo",a.all_jobs_done() and a.marked=="base")
	await at(Places.BASE)
	verify("la base ofrece la escena del apodo",interact() and a.current_scene=="apodo")
	await end_scene()
	verify("el apodo se registra una sola vez",a.nickname)
	await at(Places.FAMILY_REST)
	var first_rest:float=a.elapsed_hours
	verify("también se puede descansar en la cama de la casa familiar",interact() and is_equal_approx(a.elapsed_hours,first_rest+8))
	await at(Places.FAMILY_DOOR)
	verify("la mudanza empieza en la casa familiar",interact() and a.active_id=="mudanza" and a.scene.active)
	verify("la escena usa a padres y hermanos con sus modelos",a.scene.focus.has_all(["alejandro","natalia","armando","luis","moises"]) and a.family.armando.model.is_ready() and a.family.luis.model.is_ready())
	for id in ["alejandro","natalia","armando","luis"]:
		var textured:=false
		for part in a.family[id].find_children("*","MeshInstance3D",true,false):
			for surface in part.mesh.get_surface_count():
				var mat=part.get_active_material(surface)
				if mat is BaseMaterial3D and mat.albedo_texture is Texture2D:textured=true
		verify("el diseño original incluye textura: "+id,textured)
	await end_scene()
	verify("los padres desaparecen al acabar la discusión",not a.family.has("alejandro") and not a.family.has("natalia") and a.family.has_all(["armando","luis"]))
	a.restore(a.serialize())
	a._ensure_family()
	verify("cargar después de la discusión no recrea a los padres",a.confronted and not a.farewell_done and not a.family.has("alejandro") and not a.family.has("natalia") and a.family.size()==2)
	verify("se reutiliza el camión de carga y no se conduce vacío",a.move_truck.get("is_cargo_truck")==true and a.move_truck.no_enter and a.phase=="empacar")
	await at(Places.BAG)
	verify("recoger las pertenencias incluye la despedida de los hermanos",interact() and a.current_scene=="hermanos")
	verify("la despedida muestra solo a Moisés y sus hermanos",a.scene.focus.size()==3 and a.scene.focus.has_all(["moises","armando","luis"]) and not a.scene.focus.has("alejandro") and not a.scene.focus.has("natalia"))
	await end_scene()
	a._ensure_family()
	verify("la despedida retira a la familia sin volver a crearla",a.farewell_done and a.family.is_empty() and not is_instance_valid(a.family_root))
	for i in 3:
		await at(Places.BAG)
		verify("se recoge la caja %d"%(i+1),interact() and a.carrying)
		await at(a._truck_back())
		verify("la caja %d se carga físicamente en el camión"%(i+1),interact() and a.loaded==i+1 and not a.carrying)
	verify("tres cajas habilitan el viaje en el mismo camión",a.phase=="conducir" and not a.move_truck.no_enter and a.truck_cargo.get_child_count()==3)
	p._enter_car(a.move_truck)
	game.save_game(p.global_position,false,false)
	var exit_position:Vector3=Slots.read_config(1).get_value("s","pos")
	game._apply_save()
	verify("guardar dentro del camión reanuda a su lado sin perder la carga",p.in_car==null and a.phase=="conducir" and a.loaded==3 and p.global_position.distance_to(exit_position)<.5)
	var move_saved:Dictionary=a.serialize()
	move_saved.camion.pos=Places.NEW_HOME_PARKING+Vector3(15,0,0)
	a.restore(move_saved)
	verify("la mudanza conserva vehículo, carga y fase al cargar",a.phase=="conducir" and a.loaded==3 and a.move_truck.global_position.is_equal_approx(move_saved.camion.pos))
	a.move_truck.global_position=Places.NEW_HOME_PARKING
	a.move_truck.speed=0
	a._update_move()
	verify("estacionar despacio habilita descargar",a.phase=="descargar")
	for i in 3:
		await at(a._truck_back())
		verify("se descarga la caja %d"%(i+1),interact() and a.unloaded==i+1)
	await at(Places.NEW_HOME_DOOR)
	verify("la mudanza se cierra dentro de la nueva casa",interact() and a.current_scene=="mudanza")
	await end_scene()
	verify("la mansión se vuelve hogar y punto de reaparición",a.moved and not a.is_active() and game.checkpoint_pos.distance_to(Places.NEW_HOME_DOOR)<1)
	await at(Places.FAMILY_ROOM)
	a._process(0)
	verify("volver a la casa después de la mudanza no reaparece a la familia",a.family.is_empty() and not is_instance_valid(a.family_root))
	game._apply_save()
	a._ensure_family()
	verify("el guardado posterior a la mudanza mantiene la casa sin el reparto anterior",a.moved and a.farewell_done and a.family.is_empty() and not is_instance_valid(a.family_root))
	var previous_hours:float=a.elapsed_hours
	game.menu.state="pause"
	a.advance_time(720)
	verify("estar en pausa no adelanta los días de la llamada",is_equal_approx(a.elapsed_hours,previous_hours))
	game.menu.state="play"
	a.advance_time(30)
	verify("treinta segundos de juego equivalen a una hora narrativa",is_equal_approx(a.elapsed_hours,previous_hours+1))
	a.elapsed_hours=71.9
	a.call_received=false
	m.input_locked=false
	a._maybe_call()
	verify("Mariana no llama antes de tres días",not a.scene.active and not a.call_received)
	a.elapsed_hours=72.1
	m.active_id="zen"
	a._maybe_call()
	verify("una misión activa aplaza la llamada sin perderla",not a.scene.active and not a.call_received)
	m.active_id=""
	a._maybe_call()
	verify("Mariana llama cuando hay tres días y el jugador está libre",a.scene.active and a.current_scene=="llamada" and a.scene.phone.call_status.visible)
	await end_scene()
	var redemption=game.redencion
	redemption._sync_story()
	verify("la llamada fija la casa donde empieza la cita",a.call_received and not a.meeting_done and game.navigation.destination().pos.is_equal_approx(redemption.Places.DOOR))
	shape.transform=Transform3D(Basis(),redemption.Places.DOOR+Vector3.UP*.88)
	verify("la puerta del encuentro queda libre de tráfico, árboles y muebles",game.get_world_3d().direct_space_state.intersect_shape(shape,1).is_empty())
	await at(redemption.Places.DOOR+Vector3(0,0,-1))
	m.input_locked=false
	verify("la salida empieza al recoger a Mariana en casa",interact() and redemption.current_scene=="recoger")
	redemption.scene.ready_at=0
	redemption.scene.close()
	await frames()
	p._enter_car(redemption.date_car);redemption.date_car.set_physics_process(false)
	redemption.date_car.global_position=redemption.Places.DATE_PARKING;redemption.date_car.speed=0
	redemption._update_date();await frames()
	verify("la cita lleva la conversación al puesto junto al parque",redemption.current_scene=="confesion" and redemption.scene.focus.mariana.global_position.distance_to(Places.DATE)<2)
	redemption.scene.ready_at=0
	redemption.scene.close()
	await frames()
	p._enter_car(redemption.date_car);redemption.date_car.set_physics_process(false)
	redemption.date_car.global_position=redemption.Places.DATE_CAR;redemption.date_car.speed=0
	redemption._update_date();await frames()
	redemption.scene.ready_at=0
	redemption.scene.close()
	await frames()
	a._maybe_call()
	verify("el encuentro y la llamada no se repiten",a.meeting_done and redemption.truth_done and not a.scene.active and not redemption.scene.active)
	await at(Places.NEW_HOME_REST)
	var before:float=a.elapsed_hours
	verify("la nueva casa permite descansar ocho horas",interact() and is_equal_approx(a.elapsed_hours,before+8))
	var state:Dictionary=a.serialize()
	var old_move:Dictionary=state.duplicate(true)
	old_move.version=1
	old_move.erase("despedida")
	a.restore(old_move)
	a._ensure_family()
	verify("una mudanza completada en V1.28.2 también retira a la familia",a.moved and a.confronted and a.farewell_done and a.family.is_empty())
	var old_loading:Dictionary=move_saved.duplicate(true)
	old_loading.version=1
	old_loading.erase("despedida")
	a.restore(old_loading)
	a._ensure_family()
	verify("una mudanza antigua que ya iba en camino no repite la despedida ni los padres",a.phase=="conducir" and a.farewell_done and a.family.is_empty())
	a.restore(state)
	game.save_game(p.global_position,false,false)
	var slot1_hash:=FileAccess.get_sha256(Slots.path_for(1))
	game.Settings.select_slot(2)
	game.historia.restore({})
	a.restore({})
	game.save_game(p.global_position,false,false)
	verify("otra partida empieza sin llamadas, mudanza ni encargos del Acto III",not a.unlocked() and not a.moved and not a.call_received and a.completed.is_empty() and FileAccess.get_sha256(Slots.path_for(1))==slot1_hash)
	game.Settings.select_slot(1)
	game._apply_save()
	verify("la partida original recupera toda la continuación",a.completed==state.completadas and a.moved and a.nickname and a.call_received and a.meeting_done and is_equal_approx(a.elapsed_hours,state.horas))
	game.Settings.data.mission_details_visible=false
	a.marked="base"
	a._refresh()
	verify("ocultar las indicaciones también oculta el nuevo panel",not a.tracker_panel.visible)
	var report:={"comprobaciones":checks,"fallos":failures,"motor":Engine.get_version_info().string,"misiones_nuevas":3,"extra":"Mudanza con camión de carga","llamada_horas":72}
	var out:=FileAccess.open("res://pruebas/resultado_acto_tres.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(report,"\t")+"\n")
	out.close()
	print("RESULTADO_ACTO_III ",JSON.stringify(report))
	for node in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):node.stop();node.stream=null
	game.queue_free()
	await frames(6)
	quit(0 if failures.is_empty() else 1)
