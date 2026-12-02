extends SceneTree
var game
var checks = 0
var failures: Array[String] = []

func _init():
	call_deferred("run")

func verify(label: String, condition: bool):
	checks += 1
	if not condition: failures.append(label)
	print("POBLACION_AUDIO ", "OK " if condition else "FALLO ", label)

func record_for(node) -> Dictionary:
	for record in game.population.records:
		if record["id"] == node.get_meta("population_id", -1): return record
	return {}

func settle():
	for i in 3: await process_frame

func fill_nearby():
	for i in 20:
		game.population.update(0.0, true)
		await process_frame

func finish_cinematic():
	game.misiones.director._finish(true)
	game.misiones.input_locked = false
	game.misiones.unlock_at = 0

func run():
	seed(8151926)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.rng.seed = 927161
	for i in 12: await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	game.menu.state = "play"
	game.menu.root.hide()
	game._start_game()
	game.player.set_physics_process(false)
	game.player.health = 100000.0
	for node in get_nodes_in_group("npc") + get_nodes_in_group("car"): node.set_physics_process(false)
	game.cam_pos = game.player.global_position
	var initial = game.population.statistics()
	print("INITIAL_POPULATION ", initial)
	verify("NPC lejanos descargados al inicio", initial["npc_saved"] > 0 and initial["npc_active"] > 0)
	verify("autos lejanos descargados al inicio", initial["car_saved"] > 0 and initial["car_active"] > 0)
	verify("trafico alto aumentado a 28", game.Settings.data["traffic"] == 28)
	verify("tres contactos conservados", game.misiones.contacts.size() == 3)
	var no_objects = true
	for record in game.population.records:
		for value in record["state"].values():
			if value is Object: no_objects = false
	verify("catalogo sin modelos o nodos retenidos", no_objects)
	var npc = get_nodes_in_group("npc").filter(func(n): return n.faction == "civ" and n.mode == "wander")[0]
	npc.health = 27.0
	npc.mugged = true
	var npc_record = record_for(npc)
	var npc_pos = npc.global_position
	var npc_model = npc.current_model_file
	var car = get_nodes_in_group("car").filter(func(n): return n.get_script() == game.CarScript and not n.driven and not n.dead)[0]
	car.health = 63.0
	var car_record = record_for(car)
	var car_pos = car.global_position
	var car_color = car.body_mat.albedo_color
	var car_variant = car.variant
	var loaded_nodes = game.find_children("*", "", true, false).size()
	var loaded_skeletons = game.find_children("*", "Skeleton3D", true, false).size()
	var loaded_memory = Performance.get_monitor(Performance.MEMORY_STATIC)
	game.player.global_position = Vector3(550, 0.3, 550)
	game.cam_pos = game.player.global_position
	game.population.update(0.0, true)
	await settle()
	var unloaded_nodes = game.find_children("*", "", true, false).size()
	var unloaded_skeletons = game.find_children("*", "Skeleton3D", true, false).size()
	print("MEMORY_COMPARE ", {"loaded_nodes": loaded_nodes, "unloaded_nodes": unloaded_nodes, "loaded_skeletons": loaded_skeletons, "unloaded_skeletons": unloaded_skeletons, "loaded_static_bytes": loaded_memory, "unloaded_static_bytes": Performance.get_monitor(Performance.MEMORY_STATIC)})
	verify("NPC libera su nodo real", not is_instance_valid(npc) and game.population._live(npc_record) == null)
	verify("auto libera su nodo real", not is_instance_valid(car) and game.population._live(car_record) == null)
	verify("menos nodos y esqueletos residentes", unloaded_nodes < loaded_nodes and unloaded_skeletons < loaded_skeletons)
	verify("estado NPC conservado", npc_record["state"]["health"] == 27.0 and npc_record["state"]["mugged"])
	verify("estado auto conservado", car_record["state"]["health"] == 63.0 and car_record["state"]["variant"] == car_variant)
	game.player.global_position = npc_pos + Vector3(5, 0, 12)
	game.cam_pos = game.player.global_position
	await fill_nearby()
	var restored_npc = game.population._live(npc_record)
	verify("NPC reaparece al volver", is_instance_valid(restored_npc))
	if is_instance_valid(restored_npc):
		restored_npc.set_physics_process(false)
		verify("NPC mantiene su modelo", restored_npc.current_model_file == npc_model)
		verify("NPC mantiene salud y asalto", restored_npc.health == 27.0 and restored_npc.mugged)
	game.player.global_position = car_pos + Vector3(10, 0, 10)
	game.cam_pos = game.player.global_position
	await fill_nearby()
	var restored_car = game.population._live(car_record)
	verify("auto reaparece al volver", is_instance_valid(restored_car))
	if is_instance_valid(restored_car):
		restored_car.set_physics_process(false)
		verify("auto mantiene modelo color y salud", restored_car.variant == car_variant and restored_car.body_mat.albedo_color.is_equal_approx(car_color) and restored_car.health == 63.0)
		restored_car.driven = true
		game.player.in_car = restored_car
		game.player.global_position = Vector3(550, 0.3, 550)
		game.cam_pos = game.player.global_position
		game.population.update(0.0, true)
		await settle()
		verify("auto ocupado no desaparece", is_instance_valid(restored_car))
		game.player.in_car = null
		restored_car.driven = false
	var fighting = game.spawn_npc(Vector3(-400, 0, 0), false, true, Vector3(-400, 0, 0), "rival")
	fighting.set_physics_process(false)
	fighting.mode = "chase"
	game.population.update(0.0, true)
	await settle()
	verify("persecucion activa protegida", is_instance_valid(fighting))
	fighting.mode = "wander"
	game.population.update(0.0, true)
	await settle()
	verify("NPC liberado al terminar combate lejano", not is_instance_valid(fighting))
	var dead_car = game.spawn_parked_at(Vector3(540, 0, 540), 0, Color.RED)
	dead_car.set_physics_process(false)
	dead_car.dead = true
	var dead_record = record_for(dead_car)
	game.population.update(0.0, true)
	game.player.global_position = Vector3.ZERO
	game.cam_pos = Vector3.ZERO
	game.population.update(0.0, true)
	await settle()
	verify("restos de auto lejano se liberan", not is_instance_valid(dead_car))
	verify("auto destruido no resucita", dead_record["retired"])
	var before_count = game.population.records.size()
	for i in 8: game._refill_npcs()
	verify("descarga no provoca relleno ilimitado", game.population.records.size() <= before_count + 1)
	var edge = game.spawn_npc(Vector3(0, 0.05, 450), false, true, Vector3(0, 0.05, 450))
	edge.set_physics_process(false)
	var edge_record = record_for(edge)
	game.player.global_position = Vector3(game.population.NPC_UNLOAD+5.0, 0.3, 450)
	game.cam_pos = game.player.global_position
	game.population.update(0.0, true)
	await settle()
	verify("descarga NPC fuera del radio de descarga vigente", not is_instance_valid(edge))
	game.player.global_position = Vector3((game.population.NPC_LOAD+game.population.NPC_UNLOAD)*0.5, 0.3, 450)
	game.cam_pos = game.player.global_position
	game.population.update(0.0, true)
	await settle()
	verify("histeresis evita recarga en el borde", game.population._live(edge_record) == null)
	game.player.global_position = Vector3(game.population.NPC_LOAD-10.0, 0.3, 450)
	game.cam_pos = game.player.global_position
	await fill_nearby()
	edge = game.population._live(edge_record)
	verify("recarga NPC dentro del radio de carga vigente", is_instance_valid(edge))
	if is_instance_valid(edge):
		edge.set_physics_process(false)
		game.player.global_position = edge.global_position + Vector3((game.population.NPC_LOAD+game.population.NPC_UNLOAD)*0.5, 0, 0)
		game.cam_pos = game.player.global_position
		game.population.update(0.0, true)
		await settle()
		verify("NPC cargado permanece en zona intermedia", is_instance_valid(edge))
	var blocker = game.spawn_parked_at(Vector3(520, 0.05, 500), 0, Color.BLUE, false, false)
	blocker.set_physics_process(false)
	await physics_frame
	var spot = {"position": blocker.global_position, "rotation": Vector3.ZERO}
	verify("auto no reaparece encima de otro", not game.population._can_restore(spot, "car"))
	spot["position"] = blocker.global_position + Vector3(4, 0, 0)
	verify("autos contiguos pueden reaparecer", game.population._can_restore(spot, "car"))
	blocker.rotation.y = PI / 2.0
	spot["position"] = blocker.global_position + Vector3(3, 0, 0)
	verify("colision de autos girados detectada", not game.population._can_restore(spot, "car"))
	blocker.queue_free()
	var catalog_size = game.population.records.size()
	for lap in 3:
		game.player.global_position = Vector3(550, 0.3, 550)
		game.cam_pos = game.player.global_position
		game.population.update(0.0, true)
		await settle()
		game.player.global_position = npc_pos + Vector3(5, 0, 12)
		game.cam_pos = game.player.global_position
		await fill_nearby()
	verify("volver varias veces no duplica el catalogo", game.population.records.size() <= catalog_size)

	var missions = game.misiones
	for id in ["carnicero", "zen", "llaves"]:
		missions.input_locked = false
		verify(id + " cinematica inicial", missions._start_cinematic(id, false, false))
		finish_cinematic()
		var mission_car = missions.mission_car
		var guards = missions.guards.duplicate()
		game.player.global_position = Vector3(550, 0.3, 550)
		game.cam_pos = game.player.global_position
		game.population.update(0.0, true)
		await settle()
		verify(id + " guardias protegidos", guards.all(func(g): return is_instance_valid(g)))
		if id == "carnicero":
			verify("objetivo Carnicero protegido", is_instance_valid(missions.target))
			missions.target.take_damage(1000.0, game.player.global_position, true)
			for guard in guards: guard.take_damage(1000.0, game.player.global_position, true)
			missions._update_objective()
		elif id == "zen":
			for guard in guards: guard.take_damage(1000.0, game.player.global_position, true)
			game.player.global_position = missions.receiver.global_position + Vector3(0, 0, -1.5)
			await physics_frame
			missions.input_locked = false
			verify("paquetes recuperables", missions.try_interact())
		else:
			verify("auto de mision protegido", is_instance_valid(mission_car) and not mission_car.has_meta("population_id"))
			game.player.global_position = missions.key_pickup.global_position + Vector3(0, 0, -1.5)
			await physics_frame
			missions.input_locked = false
			verify("llaves recogidas", missions.try_interact() and missions.has_keys)
			game.player._enter_car(mission_car)
			mission_car.global_position = missions.Data.DEFINITIONS["llaves"]["entrega"]
			mission_car.speed = 0.0
			missions._update_objective()
			game.player._exit_car()
		verify(id + " objetivo completado", missions.phase == "volver")
		var money = game.money
		verify(id + " cinematica final", missions._start_cinematic(id, true, false))
		finish_cinematic()
		verify(id + " recompensa unica", game.money == money + missions.Data.DEFINITIONS[id]["recompensa"] and missions.active_id == "")
		await settle()

	verify("cuatro canciones adjuntas", game.STATIONS.size() == 4)
	for i in game.STATIONS.size():
		game._set_station(i, false)
		verify("radio MP3 " + str(i), game.radio_player.stream is AudioStreamMP3 and game.radio_player.stream.loop and game.radio_player.stream.get_length() > 100.0)
	game._set_station(game.STATIONS.size() - 1, false)
	game.next_station(1)
	verify("radio siguiente circula", game.radio_station == 0)
	game.next_station(-1)
	verify("radio anterior circula", game.radio_station == game.STATIONS.size() - 1)
	game.misiones.input_locked = false
	game.shop_ui.open()
	game.menu.hover_last_ms = -1000
	var shop_sounds = game.menu.hover_play_count
	var motion = InputEventMouseMotion.new()
	motion.position = game.shop_ui.view.row_rect(0).get_center()
	game.shop_ui.view._gui_input(motion)
	verify("sonido en filas de armeria", game.menu.hover_play_count == shop_sounds + 1)
	game.shop_ui.close()
	game.misiones.input_locked = false
	game.misiones.open_journal()
	var journal_buttons = game.misiones.journal.find_children("*", "Button", true, false)
	verify("diario con sonido de seleccion", not journal_buttons.is_empty() and journal_buttons[0].has_meta("hover_sound_bound"))
	game.misiones.close_journal()
	game.menu.root.show()
	game.menu._go_title()
	var button = game.menu.panel_main.find_children("*", "Button", true, false)[0]
	game.menu.hover_last_ms = -1000
	var sounds = game.menu.hover_play_count
	button.mouse_entered.emit()
	verify("sonido al pasar raton", game.menu.hover_play_count == sounds + 1 and game.menu.hover_player.playing)
	button.mouse_entered.emit()
	verify("sonido sin duplicados inmediatos", game.menu.hover_play_count == sounds + 1)
	verify("efecto MP3 corto sin bucle", game.menu.hover_player.stream is AudioStreamMP3 and not game.menu.hover_player.stream.loop and game.menu.hover_player.stream.get_length() < 1.0)
	game.menu.state = "play"
	game.menu.open_pause()
	verify("sonido funciona en pausa", paused and game.menu.hover_player.can_process())
	game.menu._build_options()
	verify("opciones nuevas tienen sonido", game.menu.tabs.get_tab_bar().has_meta("hover_sound_bound"))
	paused = false
	print("RESULTADO_POBLACION_AUDIO ", JSON.stringify({"comprobaciones": checks, "fallos": failures, "inicial": initial, "final": game.population.statistics()}))
	for node in game.find_children("*", "AudioStreamPlayer", true, false) + game.find_children("*", "AudioStreamPlayer3D", true, false):
		node.stop()
		node.stream = null
	await create_timer(0.2).timeout
	game.queue_free()
	await settle()
	quit(0 if failures.is_empty() else 1)
