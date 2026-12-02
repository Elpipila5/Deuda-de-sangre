extends SceneTree
## Recorrido por el selector real, ocho escenas, omisión y migración entre partidas.
const Slots=preload("res://save_slots.gd")
const Settings=preload("res://settings.gd")
var game
var intro
var checks:=0
var failures:Array[String]=[]

func _init():call_deferred("run")
func verify(label:String,value:bool):
	checks+=1
	if not value:failures.append(label)
	print("INTRODUCCION ","OK " if value else "FALLO ",label)
func frames(count:=3):
	for i in count:await process_frame
func title():
	game.menu._finish_opening()
	game.menu.fade.color.a=0
	game.menu.busy=false
func freeze_world():
	game.set_process(false)
	game.set_physics_process(false)
	game.player.set_physics_process(false)
	for node in get_nodes_in_group("npc")+get_nodes_in_group("car"):node.set_physics_process(false)
func reload_title():
	game.menu._to_main_menu()
	await frames(18)
	game=current_scene
	intro=game.introduccion
	freeze_world()
	title()
func choose(mode:String,slot:int):
	game.menu._open_slots(mode)
	await frames()
	game.menu.slot_picker.choices[slot-1].pressed.emit()
	await create_timer(1.5).timeout
	intro.set_process(false)

func run():
	var sandbox:=OS.get_environment("STORY_TEST_ROOT")
	if sandbox.is_empty() or not OS.get_user_data_dir().begins_with(sandbox+"/"):quit(2);return
	var legacy:=ConfigFile.new()
	legacy.set_value("s","pos",Vector3(0,.3,14))
	legacy.set_value("s","money",777)
	legacy.set_value("misiones","datos",{"version":3,"veces_variante":{"zen:clasica":2}})
	Slots.write_config(legacy,1)
	var legacy_hash:=FileAccess.get_sha256(Slots.path_for(1))
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	await frames(18)
	intro=game.introduccion
	freeze_world()
	title()
	await choose("load",1)
	verify("una partida antigua carga sin introducirla de nuevo",not intro.active and intro.completed and game.menu.state=="play" and game.money==777 and game.misiones.normal_count("zen")==2)
	await reload_title()
	await choose("new",2)
	verify("crear una partida desde el menú reproduce la vista aérea",intro.active and intro.step==-1 and intro.aerial_ui.visible and not intro.scene.active and paused)
	verify("el jugador y la interfaz no interfieren con el montaje",not game.player.active and game.player.cutscene and game.player.invulnerable and not game.hud.visible and not game.misiones.overlay.visible and not game.player.vm.visible and not game.player.body.visible)
	verify("la transición del menú se completa durante la cinemática",not game.menu.busy and not game.menu.root.visible)
	verify("los controles de misión y los menús esperan a la introducción",game.misiones.blocks_player_input() and not game.can_open_ui())
	verify("el espacio nuevo conserva el inicio aunque se cierre el juego",not Slots.read_config(2).get_value("historia","introduccion").completada and Slots.read_config(2).get_value("s","pos").is_equal_approx(intro.entry_position()))
	intro._update_aerial(0)
	var from:Vector3=intro.camera.global_position
	intro._update_aerial(1)
	verify("la cámara aérea viaja desde la ciudad hasta el barrio",from.distance_to(intro.camera.global_position)>200 and intro.camera.global_position.distance_to(intro.Places.FAMILY)<40)
	await reload_title()
	await choose("load",2)
	verify("cargar un inicio interrumpido reanuda la introducción sin perder el espacio",intro.active and not intro.completed and Slots.active_slot==2 and game.money==500)
	intro._next()
	for index in intro.Data.STEPS.size():
		var id:String=intro.Data.STEPS[index]
		verify("se reproduce la escena "+id,intro.active and intro.step==index and intro.scene.active and intro.scene.scene_id=="introduccion_"+id)
		var all_speakers:=true
		for line in intro.scene.lines:
			var focus_key:String=line[2] if line.size()>2 else line[0]
			if not intro.scene.focus.has(focus_key):all_speakers=false
		verify("el reparto y cada plano existen: "+id,all_speakers)
		var poses:Dictionary={}
		for key in intro.cast:poses[key]=intro.cast[key].global_transform
		await frames(5)
		var stable:=true
		for key in intro.cast:
			if not intro.cast[key].global_transform.is_equal_approx(poses[key]):stable=false
		verify("los personajes permanecen quietos: "+id,stable)
		if id=="cena":verify("la presentación familiar usa los cuatro diseños originales",intro.cast.has_all(["moises","alejandro","natalia","armando","luis"]))
		if id=="base":verify("se presentan los tres contactos de las misiones existentes",intro.cast.has_all(["llaves","zen","carnicero"]))
		var changed_shots:=0
		var previous:=Vector3.INF
		for line_index in intro.scene.lines.size():
			intro.scene.index=line_index
			intro.scene.show_line()
			if previous!=Vector3.INF and not previous.is_equal_approx(intro.scene.camera.global_position):changed_shots+=1
			previous=intro.scene.camera.global_position
		if id=="cena":verify("el encuadre cambia según quien habla",changed_shots>=5)
		intro.scene.ready_at=0
		intro.scene.ui.reveal()
		intro.scene.advance()
		await frames()
	verify("terminar devuelve el control y la cámara al jugador",intro.completed and not intro.active and not paused and game.player.active and not game.player.cutscene and not game.player.invulnerable and game.get_viewport().get_camera_3d()==game.player.cam and game.menu.state=="play")
	verify("el recorrido acaba en la plaza con las manos libres",game.player.global_position.distance_to(intro.entry_position())<.05 and game.player.in_car==null and not game.player.vm.visible and game.hud.help_t<=0)
	var shape:=PhysicsShapeQueryParameters3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.3
	capsule.height=1.7
	shape.shape=capsule
	shape.collision_mask=1
	shape.transform=Transform3D(Basis(),intro.entry_position()+Vector3.UP*.88)
	verify("el punto de llegada queda fuera de árboles, muebles y la fuente",game.get_world_3d().direct_space_state.intersect_shape(shape,1).is_empty())
	verify("El Llaves queda marcado sin aceptar ni contar un encargo",game.misiones.marked_contact=="llaves" and game.misiones.active_id.is_empty() and game.misiones.party_progress()==0 and game.money==500)
	verify("el mapa señala la posición real de El Llaves",game.navigation.destination().pos.is_equal_approx(game.misiones.contacts.llaves.global_position))
	verify("los actores temporales desaparecen al devolver el control",not is_instance_valid(intro.stage) and not is_instance_valid(intro.camera) and intro.cast.is_empty() and intro.opening_poses.is_empty())
	verify("el final queda guardado en su propio espacio",Slots.read_config(2).get_value("historia","introduccion").completada and FileAccess.get_sha256(Slots.path_for(1))==legacy_hash)
	game._apply_save()
	verify("continuar tras verla no la repite y conserva el primer destino",not intro.active and intro.completed and game.misiones.marked_contact=="llaves")
	await reload_title()
	await choose("new",3)
	intro._next()
	intro.scene.ready_at=0
	intro.scene.ui.skip_button.pressed.emit()
	await frames()
	verify("Omitir introducción salta el montaje completo desde un diálogo",intro.completed and not intro.active and game.player.active and not paused and game.menu.state=="play" and game.misiones.marked_contact=="llaves")
	verify("omitir también guarda el punto de entrada a las misiones",Slots.read_config(3).get_value("historia","introduccion").completada and Slots.read_config(3).get_value("s","pos").is_equal_approx(intro.entry_position()))
	await reload_title()
	await choose("new",4)
	var escape:=InputEventJoypadButton.new()
	escape.button_index=JOY_BUTTON_START
	escape.pressed=true
	intro._input(escape)
	await frames()
	verify("Start del mando omite también la vista aérea y restaura controles",intro.completed and not intro.active and game.player.active and not paused and game.get_viewport().get_camera_3d()==game.player.cam)
	verify("cada partida nueva tiene su introducción independiente",Slots.read_config(2).get_value("historia","introduccion").completada and Slots.read_config(3).get_value("historia","introduccion").completada and Slots.read_config(4).get_value("historia","introduccion").completada and FileAccess.get_sha256(Slots.path_for(1))==legacy_hash)
	var report:={"comprobaciones":checks,"fallos":failures,"motor":Engine.get_version_info().string,"escenas":intro.Data.STEPS,"metodo":"selector real, recorrido completo, cámaras, reparto inmóvil, omisión y carga de cuatro espacios aislados"}
	var out:=FileAccess.open("res://pruebas/resultado_introduccion.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(report,"\t")+"\n")
	out.close()
	print("RESULTADO_INTRODUCCION ",JSON.stringify(report))
	for node in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):node.stop();node.stream=null
	game.queue_free()
	await frames(6)
	quit(0 if failures.is_empty() else 1)
