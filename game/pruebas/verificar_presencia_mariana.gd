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
	print("PRESENCIA_MARIANA ","OK " if value else "FALLO ",label)
func frames(n:=3):
	for i in n:await process_frame
func at(pos:Vector3):
	p.global_position=pos
	p.velocity=Vector3.ZERO
	await physics_frame
	await frames()
	r._process(0)
func interact()->bool:
	m.input_locked=false
	return m.try_interact()
func present()->bool:
	return is_instance_valid(r.mariana) and r.mariana.is_visible_in_tree() and r.mariana.model.is_visible_in_tree() and r.mariana.model.is_ready()
func finish_scene():
	r.scene.ready_at=0
	r.scene.close()
	await frames()
	r._process(0)
	# Esta prueba se centra en presencia y duplicados; el recorrido se comprueba
	# por separado en verificar_cita_y_final_v131.gd.
	if r.phase in ["cita_ida","cita_vuelta"] and not r.scene.active:
		p._enter_car(r.date_car);r.date_car.set_physics_process(false)
		r.date_car.global_position=r.Places.DATE_PARKING if r.phase=="cita_ida" else r.Places.DATE_CAR
		r.date_car.speed=0;r._update_date();await frames()
func complete_core():
	a.completed={"zen":true,"llaves":true,"carnicero":true,"mudanza":true}
	a.moved=true
	a.confronted=true
	a.farewell_done=true
	a.nickname=true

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
	for c in [r,a,m,game.historia,game.world_cleanup]:c.set_process(false)
	p.set_physics_process(false)
	p.health=100000
	for node in get_nodes_in_group("npc")+get_nodes_in_group("car"):node.set_physics_process(false)
	await at(r.Places.DOOR+Vector3(0,0,-1.6))
	verify("antes de la fiesta no duplica a la Mariana de la historia",not present() and not r.house_available())
	game.historia._complete()
	await at(r.Places.DOOR+Vector3(0,0,-1.6))
	verify("después de la fiesta está en casa aun sin llamada ni misión",present() and not a.call_received and r.stage().is_empty())
	verify("usa el mismo modelo original que la fiesta",r.Data.MODELS.mariana=="fiesta/mariana.glb")
	verify("el personaje conserva su pose quieta y el nombre visible",not r.mariana.is_processing() and r.mariana.tag.visible and r.mariana.tag.text.contains("Mariana") and r.mariana.find_children("*","AnimationMixer",true,false).all(func(node):return not node.active))
	verify("hablar explica la espera sin abrir la misión antes de tiempo",interact() and not r.scene.active and not r.truth_done and not a.call_received and r.visit_status().contains("llamará"))
	m.active_id="zen"
	verify("si otro encargo bloquea la salida puede explicar el motivo",interact() and not r.scene.active and r.visit_status().contains("encargo actual"))
	m.active_id=""
	game.heat=2
	verify("la búsqueda policial explica el bloqueo sin ocultar a Mariana",present() and interact() and not r.scene.active and r.visit_status().contains("policía"))
	game.heat=0
	m.open_journal()
	var buttons:Array=m.journal.find_children("*","Button",true,false).filter(func(button):return button.text=="Marcar casa de Mariana")
	verify("el diario permite localizarla antes de la llamada",buttons.size()==1 and not buttons[0].disabled)
	buttons[0].pressed.emit()
	verify("el botón marca su casa con distancia y explica la espera",not is_instance_valid(m.journal) and r.marked=="casa_mariana" and game.navigation.destination().pos.is_equal_approx(r.Places.DOOR) and game.navigation.destination().objective.contains("llamará"))
	game.save_game(p.global_position,false,false)
	game._apply_save()
	await frames()
	verify("una partida anterior recupera el modelo y la marca de casa",present() and not a.call_received and r.marked=="casa_mariana" and not r.truth_done)
	await at(Vector3.ZERO)
	verify("alejarse oculta el modelo para el streaming",not present())
	await at(r.Places.DOOR+Vector3(0,0,-1.6))
	verify("regresar a casa vuelve a mostrarla",present())
	for i in 4:r._refresh_host()
	verify("las actualizaciones no duplican el personaje",game.find_children("MarianaEnCasa","Node3D",true,false).filter(func(node):return not node.is_queued_for_deletion()).size()==1)
	# El descanso y la llamada usan el flujo real, sin conceder la llamada a mano.
	a.moved=true
	a.elapsed_hours=63.9
	await at(a.Places.NEW_HOME_REST)
	verify("el descanso anterior al tercer día todavía no abre la cita",interact() and is_equal_approx(a.elapsed_hours,71.9) and not a.call_received)
	a._process(0)
	verify("antes de tres días la llamada permanece pendiente",not a.scene.active and not a.call_received)
	a._process(3.1)
	verify("el tiempo real de juego activa la llamada al cumplir tres días",a.scene.active and a.current_scene=="llamada" and not a.call_received)
	a.scene.ready_at=0
	a.scene.close()
	await frames()
	r._process(0)
	verify("terminar la llamada habilita y marca la salida",a.call_received and r.stage()=="cita" and game.navigation.destination().pos.is_equal_approx(r.Places.DOOR))
	await at(r.Places.DOOR+Vector3(0,0,-1.6))
	verify("Mariana está presente y cambia su nombre a la misión disponible",present() and r.mariana.tag.text.contains("Sin mentiras"))
	verify("hablar con ella abre la salida desde su casa",interact() and r.current_scene=="recoger")
	verify("la cinemática muestra una Mariana y oculta la que espera fuera",r.scene.focus.mariana.model.is_visible_in_tree() and not r.mariana.visible)
	await finish_scene()
	verify("el modelo correcto también aparece durante la confesión",r.current_scene=="confesion" and r.scene.focus.mariana.model.is_ready() and r.scene.focus.mariana.model.is_visible_in_tree())
	await finish_scene();await finish_scene()
	verify("al terminar la cita sigue físicamente en casa entre misiones",r.truth_done and present() and r.stage().is_empty())
	verify("hablar entre misiones explica los requisitos pendientes",interact() and not r.scene.active and r.visit_status().contains("Conversación con los Necios") and r.visit_status().contains(str(a.Data.JOBS.zen.titulo)))
	complete_core()
	r._process(0)
	verify("al desbloquear el encargo conjunto permanece en casa",r.stage()=="encargo" and present())
	verify("preguntar orienta a la reunión sin repetir la confesión",interact() and not r.scene.active and r.visit_status().contains("base"))
	await at(r.Places.BASE+Vector3(0,0,2.5))
	verify("después de la cita de una partida cargada se acepta el encargo conjunto",interact() and r.current_scene=="encargo" and r.scene.focus.has_all(["zen","llaves","carnicero"]))
	await finish_scene()
	for member in r.gang:
		if is_instance_valid(member):member.set_physics_process(false)
	if is_instance_valid(r.mission_car):r.mission_car.set_physics_process(false)
	verify("la reunión inicia la misión real con quince rivales y el cabecilla",r.phase=="combate" and r.gang.size()==16 and is_instance_valid(r.mission_car))
	await at(r.Places.DOOR+Vector3(0,0,-1.6))
	verify("la presencia no depende de que el encargo esté en curso",present() and interact() and r.visit_status().contains("La última carga"))
	r.phase=""
	r._cleanup_job()
	# Restauración de flags parciales de versiones anteriores.
	var old:Dictionary=a.serialize()
	old["encuentro"]=true
	old["llamada"]=false
	a.restore(old)
	verify("un encuentro antiguo conserva la llamada aunque faltara su campo",a.call_received and a.meeting_done)
	r.restore({})
	verify("una cita antigua permite la nueva confesión y muestra a Mariana",present() and r.stage()=="cita" and not r.truth_done)
	a.call_received=false
	r.restore({"version":1,"confesion":true})
	verify("la confesión guardada recupera su llamada sin perder avance",r.truth_done and a.call_received and a.meeting_done and present())
	a.call_received=false
	var money:int=game.money
	r.restore({"version":1,"carga":true})
	verify("un guardado con la carga completada recupera la secuencia previa",r.truth_done and r.joint_done and r.reward_paid and r.stage()=="despedida" and present() and game.money==money)
	verify("Mariana ofrece la última conversación después de cargar",interact() and r.current_scene=="despedida")
	await finish_scene()
	verify("la decisión de marcharse no hace desaparecer a Mariana",r.left_necios and present() and r.stage().is_empty())
	verify("hablar tras la decisión no repite misiones ni abre encargos",interact() and not r.scene.active and not m.can_accept("zen") and r.visit_status().contains("salida juntos"))
	r.mark_home()
	game.save_game(p.global_position,false,false)
	game._apply_save()
	await frames()
	verify("la visita y el personaje se conservan al cargar el final",r.left_necios and present() and r.marked=="casa_mariana" and game.navigation.destination().pos.is_equal_approx(r.Places.DOOR) and game.money==money)
	var hash1:=FileAccess.get_sha256(Slots.path_for(1))
	game.Settings.select_slot(2)
	game.pending_new_slot=true
	game._start_game()
	r._process(0) # El controlador funciona también durante la introducción en pausa.
	await frames()
	verify("otra partida no hereda el personaje ni las misiones completadas",not present() and not r.house_available() and not r.truth_done and not r.joint_done and FileAccess.get_sha256(Slots.path_for(1))==hash1)
	game.introduccion.cancel()
	game.Settings.select_slot(1)
	game._apply_save()
	await frames()
	verify("volver al espacio original restaura a Mariana sin duplicarla",present() and r.left_necios and game.find_children("MarianaEnCasa","Node3D",true,false).filter(func(node):return not node.is_queued_for_deletion()).size()==1)
	game.Settings.data.mission_details_visible=false
	r._refresh()
	verify("ocultar las indicaciones no oculta al personaje",not r.tracker_panel.visible and present())
	var report:={"version":"1.29.1","comprobaciones":checks,"fallos":failures,"motor":Engine.get_version_info().string,"regresion":"Mariana oculta antes de la llamada, entre misiones y después de la decisión","llamada":"flujo real después de 72 horas, sin adelantarla","modelo":"res://characters/fiesta/mariana.glb","guardados":"carga, migración de flags y espacios independientes"}
	var out:=FileAccess.open("res://pruebas/resultado_presencia_mariana.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(report,"\t")+"\n")
	out.close()
	for node in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):node.stop();node.stream=null
	game.queue_free()
	await frames(6)
	print("RESULTADO_PRESENCIA_MARIANA ",checks," comprobaciones; ",failures.size()," fallos")
	quit(0 if failures.is_empty() else 1)
