extends SceneTree
## Integración de las nuevas variantes, sus pistas, reloj, objetivos y persistencia.
var game
var m
var p
var checks = 0
var failures: Array[String] = []

func _init(): call_deferred("run")
func verify(label: String, value: bool):
	checks += 1
	if not value: failures.append(label)
	print("ENCARGOS ", "OK " if value else "FALLO ", label)
func settle():
	for i in 3: await process_frame
func unlock():
	m.input_locked = false
	m.unlock_at = 0
func freeze_actors():
	for n in get_nodes_in_group("npc") + get_nodes_in_group("car"): n.set_physics_process(false)
	p.set_physics_process(false)
	p.health = 100000.0
func finish_scene():
	m.director._finish(true)
	unlock()
	freeze_actors()
func move_to(pos: Vector3):
	if p.in_car != null: p._exit_car()
	p.global_position = pos
	p.velocity = Vector3.ZERO
	game.cam_pos = pos
	unlock()
	await physics_frame
	await settle()
func reset_mission():
	if m.director.active: finish_scene()
	if is_instance_valid(m.journal): m.close_journal()
	m.restore({})
	load("res://pruebas/datos_progreso.gd").intermedias(m)
	unlock()
	freeze_actors()
	await settle()
func start(id: String, variant: String, context: Dictionary = {}):
	load("res://pruebas/datos_progreso.gd").intermedias(m)
	m._accept(id, variant, context)
	unlock()
	freeze_actors()
	await physics_frame
	await settle()
func kill_guards():
	for guard in m.guards:
		if is_instance_valid(guard) and guard.mode != "dead": guard.take_damage(1000.0, p.global_position, true)
func contains_object(value) -> bool:
	if value is Object: return true
	if value is Array:
		for item in value:
			if contains_object(item): return true
	if value is Dictionary:
		for item in value.values():
			if contains_object(item): return true
	return false
func pad(button: int, pressed: bool):
	var event = InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
func no_static_overlap(node, half_height: float = 0.8) -> bool:
	var shape = SphereShape3D.new()
	shape.radius = 0.22
	var query = PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	query.transform.origin = node.global_position + Vector3.UP * half_height
	return game.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func run():
	var sandbox:=OS.get_environment("STORY_TEST_ROOT")
	if sandbox.is_empty() or not OS.get_user_data_dir().begins_with(sandbox+"/"):
		push_error("Esta prueba necesita un directorio de usuario temporal.")
		quit(2)
		return
	seed(18112026)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 12: await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	game.menu.state = "play"
	game.menu.root.hide()
	game._start_game()
	m = game.misiones
	load("res://pruebas/datos_progreso.gd").intermedias(m)
	m.selected_variants["llaves"]="sin_foto"
	p = game.player
	m.set_process(false)
	freeze_actors()
	unlock()
	verify("tres contactos y encargos originales conservados", m.contacts.size() == 3 and m.Data.ORDER.size() == 3)
	verify("tres variantes nuevas disponibles", m.Data.VARIANTS.size() == 3)
	verify("guiones originales conservan sus titulos", m.Data.DEFINITIONS["zen"]["titulo"] == "Paquetes perdidos" and m.Data.DEFINITIONS["llaves"]["titulo"] == "Cambio de dueño" and m.Data.DEFINITIONS["carnicero"]["titulo"] == "Una deuda pendiente")
	var slots = {}
	var body_types = {}
	var paints = {}
	var deductions_unique = true
	for sample in 300:
		var ctx = m.extra.prepare_context("llaves", "sin_foto")
		var right = ctx["candidatos"][ctx["correcto"]]
		slots[ctx["correcto"]] = true
		body_types[right["modelo"]] = true
		paints[right["pintura"]] = true
		var matches = 0
		for choice in ctx["candidatos"]:
			if choice == right: matches += 1
			else: deductions_unique = deductions_unique and ((choice["modelo"] == right["modelo"]) != (choice["pintura"] == right["pintura"]))
		deductions_unique = deductions_unique and matches == 1
	verify("cada pista sola deja duda y las dos dan un solo auto", deductions_unique)
	verify("el auto correcto no ocupa un lugar fijo", slots.size() == 3)
	verify("colores y carrocerias varian entre encargos", body_types.size() == 3 and paints.size() == 4)

	# Selector accesible por el mismo RB que se usa para hablar.
	await move_to(m.contacts["llaves"].global_position + Vector3(0, 0, -1.5))
	verify("hablar abre selector de encargos", m.try_interact() and is_instance_valid(m.journal) and paused)
	var buttons = m.journal.find_children("*", "Button", true, false)
	verify("selector ofrece nuevo clasico y volver", buttons.size() == 3 and buttons.any(func(b): return b.text.contains("Sin foto")) and buttons.any(func(b): return b.text.contains("Cambio de dueño")))
	verify("selector no crea autos antes de aceptar", m.extra.cars.is_empty() and m.active_id.is_empty())
	pad(JOY_BUTTON_A, true)
	await process_frame
	pad(JOY_BUTTON_A, false)
	await settle()
	verify("A acepta la nueva variante desde el selector", m.director.active and m.pending_variant == "sin_foto")
	var prepared = m.pending_context.duplicate(true)
	var spoken = ""
	for line in m.director.lines: spoken += line["texto"]
	verify("dialogo dice las dos pistas reales", spoken.contains(prepared["color"]) and spoken.contains(prepared["carroceria"]) and not spoken.contains("{color}"))
	finish_scene()
	await settle()
	verify("inicia Llaves con tres candidatos", m.active_id == "llaves" and m.active_variant == "sin_foto" and m.extra.cars.size() == 3)
	verify("pistas de la conversacion coinciden con la mision", m.extra.specs == prepared["candidatos"] and m.extra.correct_index == prepared["correcto"])
	verify("no permite aceptar otro encargo simultaneo", not m._start_cinematic("zen", false, false, "ultimo_envio"))
	verify("candidatos protegidos de descarga ambiental", m.extra.cars.all(func(c): return c.is_in_group("mission_critical") and not c.has_meta("population_id")))
	verify("autos cerrados hasta recoger llaves", m.extra.cars.all(func(c): return c.no_enter))
	var appearance_ok = true
	for i in 3:
		var spec = m.extra.specs[i]
		var car = m.extra.cars[i]
		appearance_ok = appearance_ok and car.variant == spec["modelo"] and car.body_mat.albedo_color.is_equal_approx(m.extra.COLORS[spec["pintura"]]["color"])
	verify("modelos y colores 3D coinciden con las pistas", appearance_ok)
	var correct = m.extra.correct_index
	var wrong = (correct + 1) % 3
	await move_to(m.key_pickup.global_position + Vector3(0, 0, -1.5))
	verify("se pueden recoger llaves de los candidatos", m.try_interact() and m.has_keys)
	verify("las mismas llaves abren los tres candidatos", m.extra.cars.all(func(c): return not c.no_enter))
	m._update_marker()
	verify("busqueda sin aro ni flecha en el suelo", not m.marker_visual.visible)
	verify("candidatos sin letreros ni marcas propias", m.extra.cars.all(func(c): return c.find_children("*", "Label3D", true, false).is_empty()))
	await move_to(m.extra.cars[wrong].global_position + Vector3(2.7, 0, 0))
	verify("examinar candidato es una interaccion valida", m._near_interaction() == "variant_revisar:" + str(wrong) and m.try_interact())
	var car = m.extra.cars[wrong]
	var paint = car.body_mat.albedo_color
	car.repair()
	verify("taller conserva el color que funciona como pista", car.body_mat.albedo_color.is_equal_approx(paint))
	var money = game.money
	p._enter_car(car)
	car.global_position = m.Data.DEFINITIONS["llaves"]["entrega"]
	car.speed = 0.0
	m._update_objective()
	verify("auto equivocado es rechazado sin fallar la mision", m.active_id == "llaves" and m.phase != "volver" and m.extra.checked == [wrong])
	verify("auto equivocado no paga recompensa", game.money == money)
	m._update_objective()
	verify("no repite rechazo por cada cuadro", m.extra.checked == [wrong])
	verify("auto descartado devuelve la guia a la busqueda", m.extra.search_zone())
	var other = (correct + 2) % 3
	m.extra.cars[other].health = 63.0
	m.extra.cars[other].set_meta("radio_enabled", true)
	var save = m.serialize()
	verify("estado nuevo no conserva nodos ni materiales", not contains_object(save))
	verify("guardado identifica variante y auto verdadero", save["version"] == 3 and save["variante"] == "sin_foto" and save["extra"]["correcto"] == correct)
	m.restore(save)
	freeze_actors()
	unlock()
	await settle()
	verify("cargar no cambia las pistas ni la respuesta", m.active_variant == "sin_foto" and m.extra.specs == prepared["candidatos"] and m.extra.correct_index == correct)
	verify("cargar conserva candidatos descartados y llaves", m.extra.checked == [wrong] and m.has_keys)
	verify("cargar conserva salud y radio de cada candidato", m.extra.cars[other].health == 63.0 and m.extra.cars[other].get_meta("radio_enabled"))
	m.extra.cars[other].dead = true
	m._update_objective()
	verify("destruir un señuelo permite seguir", m.active_id == "llaves")
	var dead_save = m.serialize()
	m.restore(dead_save)
	freeze_actors()
	unlock()
	await settle()
	verify("señuelo destruido no resucita al cargar", m.extra.cars[other] == null and is_instance_valid(m.extra.cars[correct]))
	car = m.extra.cars[correct]
	p._enter_car(car)
	car.global_position = m.Data.DEFINITIONS["llaves"]["entrega"]
	car.speed = 3.0
	m._update_objective()
	verify("entrega requiere detener el auto", m.phase != "volver")
	car.speed = 0.0
	m._update_objective()
	verify("auto que cumple ambas pistas permite cobrar", m.phase == "volver" and game.money == money)
	p._exit_car()
	await move_to(m.contacts["llaves"].global_position + Vector3(0, 0, -1.5))
	verify("se puede hablar para cerrar mision de pistas", m.try_interact() and m.director.active and m.pending_action == "complete")
	finish_scene()
	verify("Llaves paga exactamente la recompensa nueva", game.money == money + m.Data.VARIANTS["llaves"]["recompensa"] and m.active_id.is_empty())
	verify("registra la variante completada", m.variant_completions.get("llaves:sin_foto", 0) == 1 and m.completions.get("llaves", 0) == 6)
	m._cinematic_finished(true)
	verify("no permite doble cobro", game.money == money + m.Data.VARIANTS["llaves"]["recompensa"])
	verify("finalizar libera todos los candidatos", m.extra.cars.is_empty())
	await reset_mission()
	await start("llaves", "sin_foto")
	m.has_keys = true
	m.extra.unlock_cars()
	p._enter_car(m.extra.cars[m.extra.correct_index])
	m.extra.cars[m.extra.correct_index].dead = true
	money = game.money
	m._update_objective()
	verify("destruir auto correcto falla sin pagar", m.active_id.is_empty() and game.money == money and p.in_car == null)

	# Reloj de Zen: corre al jugar, se guarda y termina en el destinatario correcto.
	await reset_mission()
	verify("acepta cinematica contrarreloj", m._start_cinematic("zen", false, false, "ultimo_envio"))
	m._process(120.0)
	verify("briefing no consume tiempo de la mision", m.active_id.is_empty() and m.extra.time_remaining == 0.0)
	finish_scene()
	await settle()
	verify("Zen comienza con tres minutos y medio", m.active_variant == "ultimo_envio" and is_equal_approx(m.extra.time_remaining, 210.0))
	verify("contacto de entrega distinto de Zen", is_instance_valid(m.extra.courier) and m.extra.courier != m.contacts["zen"])
	m._process(1.0)
	verify("tiempo avanza y reloj es visible", is_equal_approx(m.extra.time_remaining, 209.0) and m.extra.clock.visible and m.extra.clock.text.contains("03:29"))
	var held = m.extra.time_remaining
	paused = true
	m._process(70.0)
	verify("pausa congela el plazo", is_equal_approx(m.extra.time_remaining, held))
	paused = false
	m.open_journal()
	m._process(70.0)
	verify("diario congela el plazo", is_equal_approx(m.extra.time_remaining, held))
	m.close_journal()
	unlock()
	game.shop_ui.open()
	m._process(70.0)
	verify("armeria congela el plazo", is_equal_approx(m.extra.time_remaining, held))
	game.shop_ui.close()
	unlock()
	await move_to(m.extra.courier.global_position + Vector3(0, 0, -1.5))
	verify("no entrega antes de recuperar paquetes", not m.try_interact() and m.phase == "objetivo")
	verify("camion militar contiene carga visible", is_instance_valid(m.extra.cargo_car) and m.extra.cargo_car.is_cargo_truck and m.extra.cargo_car.has_node("CargaDeZen"))
	verify("seis guardias custodian la camioneta", m._living_guards() == 6 and m.extra.cargo_car.no_enter)
	verify("contacto utiliza modelo gangster", m.Actor.MODELS["contacto_zen"].ends_with("rival_hombre.glb"))
	kill_guards()
	m._update_objective()
	verify("despejar deposito desbloquea camioneta", not m.extra.cargo_car.no_enter and m.phase == "objetivo")
	p._enter_car(m.extra.cargo_car)
	m._update_objective()
	verify("robar la camioneta cambia a entrega", m.phase == "entregar" and p.in_car == m.extra.cargo_car)
	verify("objetivo al conducir cambia al cajon de la calle", m._goal().is_equal_approx(m.Data.VARIANTS["zen"]["estacionamiento"]))
	m.extra.cargo_car.health = 57.0
	m.extra.cargo_car.set_meta("radio_enabled", true)
	m.extra.time_remaining = 62.0
	m.extra.warned = false
	m._process(3.0)
	verify("aviso al quedar un minuto", m.extra.warned and is_equal_approx(m.extra.time_remaining, 59.0))
	m.extra.time_remaining = 37.5
	save = m.serialize()
	m.restore(save)
	freeze_actors()
	unlock()
	await settle()
	verify("guardar y cargar no reinicia el cronometro", m.active_variant == "ultimo_envio" and m.phase == "entregar" and is_equal_approx(m.extra.time_remaining, 37.5))
	verify("cargar conserva carga salud radio y aviso", is_instance_valid(m.extra.cargo_car) and m.extra.cargo_car.health == 57.0 and m.extra.cargo_car.get_meta("radio_enabled") and m.extra.warned)
	verify("cargar entrega no repone escoltas", m._living_guards() == 0)
	await move_to(m.extra.courier.global_position + Vector3(0, 0, -1.5))
	verify("ir a pie sin camioneta no entrega la carga", m.try_interact() and m.phase == "entregar")
	m.extra.cargo_car.global_position = m.Data.VARIANTS["zen"]["estacionamiento"]+Vector3(0,0.05,0)
	m.extra.cargo_car.speed = 5.0
	verify("entrega exige estacionar camioneta", m.try_interact() and m.phase == "entregar")
	m.extra.cargo_car.speed = 0.0
	m.extra.time_remaining = 0.2
	verify("entrega real antes del vencimiento", m.try_interact() and m.phase == "volver" and m.extra.courier == null)
	m._process(500.0)
	verify("entrega a tiempo detiene cuenta regresiva", m.active_id == "zen" and m.phase == "volver" and not m.extra.clock.visible)
	money = game.money
	verify("cierre de Zen disponible despues de entregar", m._start_cinematic("zen", true, false))
	finish_scene()
	verify("Zen paga entrega cumplida una sola vez", game.money == money + m.Data.VARIANTS["zen"]["recompensa"])
	await reset_mission()
	await start("zen", "ultimo_envio")
	m.extra.time_remaining = 1.25
	money = game.money
	m._process(2.0)
	verify("vencer plazo falla sin dar recompensa", m.active_id.is_empty() and game.money == money)
	verify("fallo de reloj limpia contacto camioneta y HUD", m.extra.courier == null and m.extra.cargo_car == null and not m.extra.clock.visible)
	await start("zen", "ultimo_envio")
	save = m.serialize()
	save["extra"]["tiempo"] = 0.0
	m.restore(save)
	verify("guardado vencido no regala otro plazo", m.active_id.is_empty())
	await start("zen", "ultimo_envio")
	m.extra.time_remaining = 200.0
	for i in 60: m.extra.advance_time(1.0 / 60.0)
	var frames_time = m.extra.time_remaining
	m.extra.time_remaining = 200.0
	m.extra.advance_time(1.0)
	verify("cronometro independiente de cuadros por segundo", absf(m.extra.time_remaining - frames_time) < 0.0001)

	# Tres blancos, orden libre y bajas conservadas al cargar.
	await reset_mission()
	await start("carnicero", "lista_negra")
	verify("Carnicero crea tres objetivos distintos", m.extra.targets.size() == 3 and m.extra.targets.all(func(t): return is_instance_valid(t)))
	verify("objetivos protegidos de descarga ambiental", m.extra.targets.all(func(t): return t.is_in_group("mission_critical") and not t.has_meta("population_id")))
	verify("contador inicial muestra cero de tres", m._objective_text().contains("0/3"))
	verify("cada objetivo en un refugio distinto", m.extra.target_sites.has(0) and m.extra.target_sites.has(1) and m.extra.target_sites.has(2) and m.extra.targets[0].global_position.distance_to(m.extra.targets[1].global_position) > 300 and m.extra.targets[1].global_position.distance_to(m.extra.targets[2].global_position) > 300)
	verify("dos escoltas por refugio", m.guards.size() == 6 and m.guards.filter(func(g): return g.get_meta("mission_zone_index") == m.extra.target_sites[0]).size() == 2)
	var model_names = {}
	for target in m.extra.targets: model_names[target.current_model_file] = true
	verify("reutiliza modelos masculino y femenino", model_names.size() == 2)
	var objects = m.extra.targets.duplicate()
	p.global_position = Vector3(550, 0.3, 550)
	game.cam_pos = p.global_position
	game.population.update(0.0, true)
	await settle()
	verify("alejarse no elimina blancos de la mision", objects.all(func(t): return is_instance_valid(t)))
	m.extra.targets[2].take_damage(1000.0, p.global_position, true)
	m.extra.targets[0].take_damage(1000.0, p.global_position, true)
	verify("puedes eliminar objetivos fuera de orden", m.extra.targets_down == [true, false, true])
	verify("dos bajas no completan el encargo", m.phase == "objetivo" and m._objective_text().contains("2/3"))
	m.extra.targets[1].health = 42.0
	save = m.serialize()
	m.restore(save)
	freeze_actors()
	unlock()
	await settle()
	verify("cargar no resucita objetivos eliminados", m.extra.targets_down == [true, false, true] and m.extra.targets[0] == null and m.extra.targets[2] == null)
	verify("cargar conserva salud del objetivo pendiente", m.extra.targets[1].health == 42.0)
	verify("marcador guia al objetivo restante", m._goal().is_equal_approx(m.extra.targets[1].global_position))
	m.extra.targets[1].take_damage(1000.0, p.global_position, true)
	verify("tercera baja completa lista con escoltas opcionales", m.phase == "volver" and m.extra.targets_down.count(true) == 3 and m._living_guards() > 0)
	money = game.money
	verify("cierre del encargo multiple disponible", m._start_cinematic("carnicero", true, false))
	finish_scene()
	verify("Carnicero paga la lista completa", game.money == money + m.Data.VARIANTS["carnicero"]["recompensa"] and m.variant_completions.get("carnicero:lista_negra", 0) == 1)
	await reset_mission()
	await start("carnicero", "lista_negra")
	m.extra.targets[0].take_damage(1000.0, p.global_position, false)
	await settle()
	verify("baja ajena no cuenta como trabajo del jugador", m.active_id.is_empty())
	await start("carnicero", "lista_negra")
	m.extra.targets[0].take_damage(1000.0, p.global_position, false)
	m.fail("Prueba de cambio de encargo")
	m._accept("zen", "ultimo_envio")
	freeze_actors()
	await settle()
	verify("fallo diferido anterior no cancela nuevo encargo", m.active_id == "zen" and m.active_variant == "ultimo_envio")

	# Validar los tres recintos de cada tipo y un guardado real en ConfigFile.
	var sites = {"llaves": {}, "carnicero": {}}
	for id in sites:
		await reset_mission()
		await start(id, m.Data.VARIANTS[id]["id"])
		var site_template = m.serialize()
		for desired in 3:
			var site_state = site_template.duplicate(true)
			site_state["ubicacion"] = desired
			site_state["guardias"] = []
			site_state["extra"]["autos"] = []
			site_state["extra"]["objetivos"] = []
			site_state["extra"]["zonas"] = [desired,(desired+1)%3,(desired+2)%3]
			m.restore(site_state)
			freeze_actors()
			unlock()
			await physics_frame
			await settle()
			sites[id][m.site_index] = true
			var nodes = m.extra.cars if id == "llaves" else m.extra.targets
			verify(id + " ubicacion transitable " + str(m.site_index), m.active_id == id and nodes.all(func(n): return is_instance_valid(n) and no_static_overlap(n)))
	verify("pistas funcionan en las tres mansiones", sites["llaves"].size() == 3)
	verify("tres blancos funcionan en los tres refugios", sites["carnicero"].size() == 3)
	var config = ConfigFile.new()
	config.set_value("misiones", "datos", m.serialize())
	var temp_path = "user://prueba_nuevos_encargos.cfg"
	config.save(temp_path)
	var loaded = ConfigFile.new()
	loaded.load(temp_path)
	m.restore(loaded.get_value("misiones", "datos", {}))
	freeze_actors()
	verify("ConfigFile restaura nueva variante sin perder objetivos", m.active_variant == "lista_negra" and m.extra.targets.size() == 3)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
	await reset_mission()
	var legacy = {"version": 2, "completadas": ["zen"], "veces": {"zen": 2}, "activa": "carnicero", "fase": "objetivo", "ubicacion": 0, "guardias": [], "objeto": {}}
	m.restore(legacy)
	freeze_actors()
	verify("partida anterior sigue con su mision clasica", m.active_variant == "clasica" and m.active_id == "carnicero" and is_instance_valid(m.target))
	verify("partida anterior conserva sus recompensas completadas", m.completions.get("zen", 0) == 2 and m.completed.has("zen"))
	verify("conteos antiguos se asignan a la variante clasica", m.variant_completions.get("zen:clasica",0) == 2 and m.variant_completions.get("zen:ultimo_envio",0) == 0)
	await reset_mission()
	m.open_journal()
	verify("diario permite elegir nuevos encargos", m.journal.find_children("*", "Button", true, false).filter(func(b): return b.text == "Elegir intermedia").size() == 3)
	m._select_variant("zen", "ultimo_envio")
	verify("elegir en diario marca contacto sin aceptar a distancia", m.active_id.is_empty() and m.selected_variants["zen"] == "ultimo_envio" and m.marked_contact == "zen")
	print("RESULTADO_NUEVOS_ENCARGOS ", JSON.stringify({"comprobaciones": checks, "fallos": failures, "recintos": sites}))
	if is_instance_valid(m.journal): m.close_journal()
	m.fail("Fin de pruebas")
	paused = false
	for node in game.find_children("*", "AudioStreamPlayer", true, false) + game.find_children("*", "AudioStreamPlayer3D", true, false):
		node.stop()
		node.stream = null
	await create_timer(0.2).timeout
	game.queue_free()
	await settle()
	quit(0 if failures.is_empty() else 1)
