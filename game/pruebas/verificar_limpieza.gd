extends SceneTree
const Places=preload("res://historia/acto_tres_lugares.gd")
var game
var p
var cleanup
var checks:=0
var failures:Array[String]=[]

func _init():call_deferred("run")
func verify(label:String,value:bool):
	checks+=1
	if not value:failures.append(label)
	print("LIMPIEZA ","OK " if value else "FALLO ",label)
func frames(n:=3):
	for i in n:await process_frame
func step(seconds:float):
	cleanup.elapsed=0.0
	cleanup._process(seconds)
func car(pos:=Vector3(620,0.1,420),ambient:=false):
	var node=game.spawn_parked_at(pos,0,Color("708492"),false,ambient)
	node.set_physics_process(false)
	return node
func unused_record(node):
	var id:int=int(node.get_meta("population_id"))
	for record in game.population.records:
		if record.id==id:return record
	return {}
func store_car(node):
	var record=unused_record(node)
	record.state=game.population._snapshot(node,"car")
	record.node=null
	p.forget_vehicle(node)
	node.queue_free()
	await frames()
	return record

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
	p=game.player
	p.set_physics_process(false)
	p.health=100000
	cleanup=game.world_cleanup
	cleanup.set_process(false)
	game.historia.set_process(false)
	game.acto_tres.set_process(false)
	game.misiones.set_process(false)
	for node in get_nodes_in_group("npc")+get_nodes_in_group("car"):node.set_physics_process(false)
	game.misiones.open_journal()
	var labels=game.misiones.journal.find_children("*","Label",true,false)
	verify("el diario no anuncia capítulos ni sucesos futuros antes de la fiesta",not labels.any(func(label):return label.text.contains("DESPUÉS DE LA FIESTA") or label.text.contains("tercer día") or label.text.contains("mudanza")))
	game.misiones.close_journal()
	game.historia.restore({"fase":"completada","pagada":true})
	game.acto_tres.restore({})
	game.misiones.open_journal()
	labels=game.misiones.journal.find_children("*","Label",true,false)
	verify("el diario no adelanta cuándo llamará Mariana ni cuenta días narrativos",not labels.any(func(label):return label.text.contains("Mariana vuelve") or label.text.contains("Tiempo transcurrido")))
	verify("la mudanza se descubre después de hablar con la familia",labels.any(func(label):return label.text=="CASA FAMILIAR · VISITA PENDIENTE") and not labels.any(func(label):return label.text.begins_with("MUDANZA")))
	game.misiones.close_journal()
	game.historia.restore({})
	game.acto_tres.restore({})
	var initial_money:int=game.money
	var cash=game.spawn_cash(Vector3(600,0,400),125)
	step(19.8)
	verify("el dinero sigue disponible antes de veinte segundos",is_instance_valid(cash) and not cash.is_queued_for_deletion() and cash.is_in_group("pickup"))
	step(.2)
	verify("a los veinte segundos el dinero deja de poder recogerse",cash.is_queued_for_deletion() and not cash.is_in_group("pickup") and not game.pickups.has(cash))
	game.collect(cash)
	verify("el dinero vencido no se acredita al jugador",game.money==initial_money)
	await frames()
	verify("el dinero vencido libera su nodo",not is_instance_valid(cash))
	cash=game.spawn_cash(Vector3(600,0,400),80)
	game.collect(cash)
	game.collect(cash)
	verify("recoger el dinero lo paga una sola vez",game.money==initial_money+80 and cash.is_queued_for_deletion() and not game.pickups.has(cash))
	await frames()
	step(20)
	verify("la limpieza posterior no vuelve a pagar ni usa una referencia liberada",game.money==initial_money+80)
	cash=game.spawn_cash(Vector3(600,0,400),30)
	paused=true
	step(100)
	verify("pausar el juego detiene la caducidad del dinero",not cash.is_queued_for_deletion() and is_zero_approx(float(cash.get_meta("cleanup_elapsed",0))))
	paused=false
	game.menu.state="pause"
	step(100)
	verify("el menú de pausa tampoco consume los veinte segundos",not cash.is_queued_for_deletion())
	game.menu.state="play"
	p.cutscene=true
	step(100)
	verify("los diálogos y las cinemáticas conservan el dinero pendiente",not cash.is_queued_for_deletion())
	p.cutscene=false
	p.active=false
	step(100)
	verify("no transcurre tiempo de limpieza antes de jugar",not cash.is_queued_for_deletion())
	p.active=true
	step(20)
	verify("reanudar el juego vuelve a consumir el tiempo pendiente",cash.is_queued_for_deletion())
	await frames()
	var ammo=game.spawn_pickup("ammo",Vector3(600,0,400))
	var armor=game.spawn_pickup("armor",Vector3(600,0,402))
	step(120)
	verify("la munición y el chaleco no reciben la caducidad del dinero",not ammo.is_queued_for_deletion() and not armor.is_queued_for_deletion() and ammo.is_in_group("pickup") and armor.is_in_group("pickup"))
	var wreck=car()
	wreck.set_meta("cleanup_abandoned",true)
	wreck.set_meta("cleanup_elapsed",50.0)
	wreck.take_damage(10000,Vector3.ZERO,false,true)
	verify("una explosión real deja el carro destruido para su limpieza",wreck.dead)
	verify("la destrucción inicia un minuto nuevo para los restos",is_zero_approx(float(wreck.get_meta("cleanup_elapsed",-1))))
	step(59.8)
	verify("el carro destruido sigue presente antes del minuto",not wreck.is_queued_for_deletion())
	p.near_car=wreck
	p.interact_kind="car"
	step(.2)
	verify("al minuto se retiran los restos y el aviso de subir",wreck.is_queued_for_deletion() and p.near_car==null and p.interact_kind.is_empty())
	game.hud._process(0)
	verify("el HUD puede actualizarse antes de liberar el carro",p.near_car==null)
	await frames()
	verify("los restos ya no quedan en el escenario",not is_instance_valid(wreck))
	var driven=car(Vector3(630,0.1,420))
	p._enter_car(driven)
	driven.set_physics_process(false)
	step(120)
	verify("un carro ocupado nunca desaparece al cumplir el minuto",is_instance_valid(driven) and not driven.is_queued_for_deletion() and p.in_car==driven)
	p._exit_car()
	step(59.8)
	verify("el minuto de abandono empieza cuando bajas del carro",not driven.is_queued_for_deletion())
	step(.2)
	verify("un carro usado y abandonado se elimina al minuto",driven.is_queued_for_deletion())
	await frames()
	var reused=car(Vector3(640,0.1,420))
	p._enter_car(reused)
	reused.set_physics_process(false)
	p._exit_car()
	step(50)
	p._enter_car(reused)
	reused.set_physics_process(false)
	verify("volver a subir reinicia el tiempo de abandono",is_zero_approx(float(reused.get_meta("cleanup_elapsed",-1))))
	step(120)
	p._exit_car()
	step(59.8)
	verify("volver a dejarlo da un minuto nuevo completo",not reused.is_queued_for_deletion())
	step(.2)
	await frames()
	verify("el nuevo abandono termina limpiándose",not is_instance_valid(reused))
	var parked=car(Vector3(650,0.1,420))
	var traffic=car(Vector3(660,0.1,420))
	traffic.ai=true
	traffic.set_meta("cleanup_abandoned",true)
	var mission=car(Vector3(670,0.1,420))
	mission.add_to_group("mission_critical")
	mission.set_meta("cleanup_abandoned",true)
	var locked=car(Vector3(680,0.1,420))
	locked.no_enter=true
	locked.set_meta("cleanup_abandoned",true)
	step(120)
	verify("los estacionados originales no desaparecen todos al iniciar",not parked.is_queued_for_deletion())
	verify("el tráfico que circula no se confunde con un abandono",not traffic.is_queued_for_deletion())
	verify("los vehículos útiles de misión quedan protegidos",not mission.is_queued_for_deletion())
	verify("los vehículos cerrados y pendientes de sus llaves se conservan",not locked.is_queued_for_deletion())
	mission.dead=true
	step(60)
	verify("un vehículo de misión destruido también termina retirándose",mission.is_queued_for_deletion())
	await frames()
	p.global_position=game.spawn_point
	var streamed=car(Vector3(700,0.1,420),true)
	streamed.set_meta("cleanup_abandoned",true)
	streamed.set_meta("cleanup_elapsed",27.0)
	var record=await store_car(streamed)
	verify("la descarga por distancia conserva el tiempo de abandono",record.state.cleanup_abandoned and is_equal_approx(float(record.state.cleanup_elapsed),27.0))
	step(32.8)
	verify("el tiempo sigue avanzando aunque el carro no esté cargado",is_equal_approx(float(record.state.cleanup_elapsed),59.8) and not record.retired)
	verify("volver a cargar el carro conserva el tiempo que quedaba",game.population._restore(record))
	var restored=game.population._live(record)
	verify("el carro restaurado no obtiene otro minuto gratis",is_instance_valid(restored) and is_equal_approx(float(restored.get_meta("cleanup_elapsed",0)),59.8))
	restored.set_physics_process(false)
	step(.2)
	verify("al caducar se retira también su registro de población",restored.is_queued_for_deletion() and record.retired and record.state.is_empty())
	await frames()
	game.population.update(0,true)
	verify("regresar a la zona no resucita el mismo carro",not game.population.records.any(func(r):return r.id==record.id))
	var far_car=car(Vector3(710,0.1,420),true)
	far_car.set_meta("cleanup_abandoned",true)
	far_car.set_meta("cleanup_elapsed",58.0)
	var far_record=await store_car(far_car)
	step(2)
	verify("un abandono vence a distancia sin necesidad de reaparecer",far_record.retired and far_record.state.is_empty())
	var real=car(Vector3(720,0.1,420))
	real.dead=true
	real.set_meta("cleanup_elapsed",59.75)
	var real_cash=game.spawn_cash(Vector3(600,0,400),55)
	real_cash.set_meta("cleanup_elapsed",19.75)
	cleanup.elapsed=0
	cleanup.set_process(true)
	await create_timer(.65).timeout
	cleanup.set_process(false)
	verify("el temporizador se ejecuta en fotogramas reales del juego",not is_instance_valid(real) and not is_instance_valid(real_cash))
	verify("el dinero que desaparece en tiempo real no se cobra",game.money==initial_money+80)
	# Los datos de partida mantienen la nueva charla sin repetirla en un reintento.
	var story=game.historia
	load("res://pruebas/datos_progreso.gd").fiesta(game.misiones)
	verify("la historia conserva el requisito de las treinta entregas",game.misiones.party_progress()==30)
	story.preparations_seen=true
	var saved:Dictionary=story.serialize()
	story.restore(saved)
	verify("guardar conserva que Armando ya habló antes de la fiesta",story.preparations_seen and not story.paid)
	verify("la fiesta aún se puede aceptar después de cargar esa charla",story.start())
	story.current_scene="encargo"
	story._brief_finished(false)
	verify("reintentar no obliga a repetir la visita a Armando",story.phase=="viaje" and not story.scene.active)
	story.abandon()
	story.restore({"fase":"completada","pagada":true})
	verify("una partida antigua posterior a la fiesta no retrocede a preparativos",story.paid and story.preparations_seen and story.phase=="completada")
	story.restore({})
	verify("otra partida vacía tiene su propia charla pendiente",not story.preparations_seen and not story.paid)
	var report:={"comprobaciones":checks,"fallos":failures,"motor":Engine.get_version_info().string,"vehiculos_segundos":60,"dinero_segundos":20,"metodo":"recolección, explosión, entrada y salida del jugador, pausa, streaming, retorno y fotogramas reales"}
	var out:=FileAccess.open("res://pruebas/resultado_limpieza.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(report,"\t")+"\n")
	out.close()
	print("RESULTADO_LIMPIEZA ",JSON.stringify(report))
	for node in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):node.stop();node.stream=null
	game.queue_free()
	await frames(6)
	quit(0 if failures.is_empty() else 1)
