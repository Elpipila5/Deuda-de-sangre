extends SceneTree
## Flujo de mapa con teclado/mando, objetivos en movimiento y salto sobre barda real.
const Place=preload("res://historia/fiesta_lugar.gd")
var game
var player
var story
var nav
var checks:=0
var failures:Array[String]=[]

func _init(): call_deferred("run")

func verify(label:String,value:bool):
	checks+=1
	if not value: failures.append(label)
	print("GUIA ","OK " if value else "FALLO ",label)

func frames(count:=3):
	for i in count: await process_frame

func map_key():
	var event:=InputEventKey.new()
	event.physical_keycode=KEY_M
	event.keycode=KEY_M
	event.pressed=true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await frames()
	event=InputEventKey.new()
	event.physical_keycode=KEY_M
	event.keycode=KEY_M
	event.pressed=false
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func capture(filename:String):
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("STORY_TEST_ROOT")+"/"+filename)

func run():
	var sandbox:=OS.get_environment("STORY_TEST_ROOT")
	if sandbox.is_empty() or not OS.get_user_data_dir().begins_with(sandbox+"/"):
		quit(2)
		return
	if DisplayServer.get_name()!="headless": root.disable_3d=true
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await frames(14)
	game.set_process(false)
	game.set_physics_process(false)
	game.menu.state="play"
	game.menu.root.hide()
	game._start_game()
	load("res://pruebas/datos_progreso.gd").fiesta(game.misiones)
	game.misiones.set_process(false)
	game.misiones.input_locked=false
	player=game.player
	player.set_physics_process(false)
	player.health=100000
	story=game.historia
	story.set_process(false)
	nav=game.navigation
	for node in get_nodes_in_group("npc")+get_nodes_in_group("car"): node.set_physics_process(false)
	verify("el menú no muestra la versión de desarrollo",game.menu.root.find_children("*","Label",true,false).all(func(l):return not l.text.contains("14.17")))
	game.save_game(player.global_position,false,false)
	story.start()
	story.try_interact() # Lejos del contacto: no debe abrir una conversación.
	verify("aceptar entrega un cuchillo sin añadirlo al inventario permanente",story.knife_issued and player.WEAPONS.all(func(w):return not w.name.contains("Cuchillo")))
	story.phase="viaje"
	story._checkpoint()
	story._process(0)
	game.hud.help_t=0
	await frames()
	verify("el objetivo muestra tareas, distancia y cuchillo guardado al aceptar",story.tracker.text.contains(" m") and story.tracker.text.contains("Entra al Salón Aurora") and story.tracker.text.contains("Cuchillo guardado"))
	verify("la guía se dibuja dentro de la pantalla",story.tracker_panel.is_visible_in_tree() and root.get_visible_rect().encloses(story.tracker_panel.get_global_rect()))
	print("PANEL rect=",story.tracker_panel.get_global_rect()," viewport=",root.get_visible_rect())
	verify("el primer destino es la entrada del salón",nav.destination().pos.is_equal_approx(Place.world(Place.ENTRY)) and nav.destination().name.contains("Entrada"))
	await capture("guia_viaje.png")
	game.misiones.input_locked=false
	var toggle:=InputEventKey.new()
	toggle.physical_keycode=KEY_I
	toggle.keycode=KEY_I
	toggle.pressed=true
	Input.parse_input_event(toggle)
	Input.flush_buffered_events()
	await frames()
	verify("I oculta el panel y la flecha sin perder el destino del minimapa",not story.tracker_panel.visible and not nav.beacon.visible and nav.collapsed_hint.visible and not nav.destination().is_empty() and game.hud.minimap.is_visible_in_tree())
	await capture("indicaciones_ocultas.png")
	toggle=InputEventKey.new()
	toggle.physical_keycode=KEY_I
	toggle.keycode=KEY_I
	toggle.pressed=false
	Input.parse_input_event(toggle)
	Input.flush_buffered_events()
	game.menu.open_pause()
	verify("la pausa ofrece un botón para volver a mostrar las indicaciones",game.menu.details_button.is_visible_in_tree() and game.menu.details_button.text.begins_with("Mostrar"))
	game.menu.details_button.pressed.emit()
	game.menu.close_pause()
	story._process(0)
	verify("el botón de pausa restaura las indicaciones",story.tracker_panel.visible and game.Settings.data.mission_details_visible)
	var preference:=ConfigFile.new()
	preference.load(game.Settings.PATH)
	verify("la preferencia de indicaciones se conserva al guardar ajustes",preference.get_value("s","mission_details_visible",false))
	game.misiones.input_locked=false
	await map_key()
	verify("M abre el mapa real y pausa el mundo",nav.map_open and paused and game.menu.state=="world_map" and not player.active and nav.map_view.is_visible_in_tree())
	await capture("mapa_ciudad.png")
	nav.toggle_zoom()
	await frames()
	verify("el mapa permite ampliar el destino",nav.local_map and nav.map_view.zoom_button.text=="Ver toda la ciudad")
	await capture("mapa_salon.png")
	await map_key()
	verify("cerrar el mapa restaura la partida y el HUD",not nav.map_open and not paused and player.active and game.hud.visible and game.misiones.overlay.visible and (DisplayServer.get_name()=="headless" or Input.mouse_mode==Input.MOUSE_MODE_CAPTURED))
	print("MAPA cierre=",[nav.map_open,paused,player.active,game.hud.visible,game.misiones.overlay.visible,Input.mouse_mode])
	game.misiones.input_locked=false
	var pad:=InputEventJoypadButton.new()
	pad.button_index=JOY_BUTTON_DPAD_UP
	pad.pressed=true
	Input.parse_input_event(pad)
	Input.flush_buffered_events()
	await frames()
	verify("cruceta arriba abre el mapa con mando",nav.map_open)
	pad=InputEventJoypadButton.new()
	pad.button_index=JOY_BUTTON_DPAD_UP
	pad.pressed=false
	Input.parse_input_event(pad)
	Input.flush_buffered_events()
	nav.close_map()
	game.Hints.pad=false
	player.global_position=Place.world(Place.ENTRY)
	story._process(0)
	story.phase="seguir"
	story.actors.ernesto.show_tag("Anfitrión · objetivo",story.Data.COLOR)
	story._process(1)
	var before:Vector3=nav.destination().pos
	story._process(1)
	verify("el pin sigue al padre de Mariana cuando camina",not nav.destination().pos.is_equal_approx(before) and nav.destination().pos.is_equal_approx(story.actors.ernesto.global_position) and story.marker[0].is_equal_approx(story.actors.ernesto.global_position))
	story._knife_view()
	verify("el cuchillo se mantiene guardado al recorrer la fiesta",not story.knife.visible and story.knife_issued and not story.can_use_knife())
	for phase in ["viaje","explorar","mariana","seguir","huir"]:
		story.phase=phase
		story._refresh()
		await frames()
		verify("objetivos y aviso de interacción permanecen en pantalla: "+phase,root.get_visible_rect().encloses(story.tracker_panel.get_global_rect()) and story.tracker_panel.get_global_rect().end.y<610 and root.get_visible_rect().encloses(story.prompt.get_global_rect()))
	story.phase="viaje"
	verify("El Carnicero permanece en el parque y no forma parte de la fiesta",not story.actors.has("carnicero") and game.misiones.contacts.carnicero.global_position.distance_to(Place.CENTER)>300)
	story.fail("Prueba de limpieza")
	verify("fallar retira cuchillo, objetivos y reparto",not story.knife_issued and story.knife==null and story.marker.is_empty() and story.actors.is_empty())
	story.retry()
	verify("el reintento de esta sesión vuelve a entregar el cuchillo",story.phase=="viaje" and story.knife_issued)
	story.abandon()
	verify("abandonar retira el cuchillo y permite armas normales",not story.knife_issued and story.knife==null and not story.controls_weapons())
	player._switch(0)
	verify("el arma del jugador funciona de nuevo al abandonar",player.weapon_equipped)
	for id in game.misiones.Data.ORDER:
		game.misiones._accept(id,"clasica")
		var dest:Dictionary=nav.destination()
		verify("mapa y marcador comparten el objetivo de "+id,not dest.is_empty() and dest.pos.is_equal_approx(game.misiones._goal()) and dest.name==game.misiones._site_name())
		game.misiones._update_tracker()
		game.misiones.tracker_panel.show()
		await frames()
		verify("el encargo muestra sus instrucciones dentro de la pantalla: "+id,root.get_visible_rect().encloses(game.misiones.tracker_panel.get_global_rect()))
		game.misiones.restore({})
		await frames()
	load("res://pruebas/datos_progreso.gd").intermedias(game.misiones)
	game.misiones._accept("llaves","sin_foto")
	game.misiones.has_keys=true
	game.misiones.extra.unlock_cars()
	verify("el mapa conserva la zona de búsqueda sin revelar el auto correcto",nav.destination().search and nav.destination().pos.is_equal_approx(game.misiones.Locations.point("llaves",game.misiones.site_index,Vector3(0,0.08,-13))))
	game.misiones.restore({})
	await frames()
	load("res://pruebas/datos_progreso.gd").intermedias(game.misiones)
	game.misiones._accept("zen","ultimo_envio")
	game.misiones._update_tracker()
	game.misiones.extra.refresh_clock(true)
	await frames()
	verify("el reloj de entrega y el objetivo permanecen visibles sin superponerse",root.get_visible_rect().encloses(game.misiones.extra.clock.get_global_rect()) and not game.misiones.extra.clock.get_global_rect().intersects(game.misiones.tracker_panel.get_global_rect()))
	game.misiones.restore({})
	await frames()
	# Salto real sobre la barda trasera del Salón Aurora: 1.6 m de altura.
	player.health=100
	player.global_position=Place.world(Vector3(30,0.15,36.2))
	player.yaw=Place.YAW
	player.velocity=Vector3.ZERO
	for i in 18:
		player._walk(1.0/60.0)
		await physics_frame
	verify("el jugador comienza apoyado fuera de la barda",player.is_on_floor())
	Input.action_press("move_fwd")
	Input.action_press("jump")
	var highest:float=player.global_position.y
	for i in 75:
		player._walk(1.0/60.0)
		highest=maxf(highest,player.global_position.y)
		if i==0: Input.action_release("jump")
		await physics_frame
	Input.action_release("move_fwd")
	var end:Vector3=Place.local(player.global_position)
	verify("el salto supera la barda de la fiesta y aterriza dentro sin daño",highest>1.65 and end.z<33.5 and player.is_on_floor() and player.health==100)
	print("SALTO altura=",highest," posicion_local=",end)
	story.restore({})
	load("res://pruebas/datos_progreso.gd").fiesta(game.misiones)
	player.global_position=game.misiones.contacts.carnicero.global_position+Vector3(0,0,2)
	await physics_frame
	story.start()
	story.try_interact()
	verify("la introducción se abre para probar la salida durante el diálogo",game.misiones.director.active)
	story.end_session()
	verify("salir durante la introducción cancela cámara, pausa y cuchillo",not paused and not game.misiones.director.active and not story.is_active() and story.knife==null)
	game._apply_save()
	verify("continuar partida no conserva una fiesta incompleta",not story.is_active() and not story.knife_issued and story.actors.is_empty())
	var report:={"comprobaciones":checks,"fallos":failures,"salto_altura":highest,"salto_posicion_local":var_to_str(end),"motor":Engine.get_version_info().string}
	var out:=FileAccess.open("res://pruebas/resultado_guia_misiones.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(report,"\t")+"\n")
	out.close()
	print("RESULTADO_GUIA ",JSON.stringify(report))
	for node in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):
		node.stop()
		node.stream=null
	await create_timer(0.2).timeout
	game.queue_free()
	await frames(4)
	quit(0 if failures.is_empty() else 1)
