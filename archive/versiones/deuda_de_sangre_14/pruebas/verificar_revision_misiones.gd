extends SceneTree
## Regresión de entregas en vehículo, migración y alertas por visión en tres zonas.
var game
var m
var p
var checks = 0
var failures: Array[String] = []
func _init(): call_deferred("run")
func verify(label: String, valid: bool):
	checks += 1
	if not valid: failures.append(label)
	print("REVISION ", "OK " if valid else "FALLO ", label)
func settle():
	for i in 3: await process_frame
func unlock():
	m.input_locked = false
	m.unlock_at = 0
func freeze():
	for n in get_nodes_in_group("npc") + get_nodes_in_group("car"): n.set_physics_process(false)
	p.set_physics_process(false)
	p.health = 100000.0
func move_to(pos: Vector3):
	if p.in_car != null: p._exit_car()
	p.global_position = pos
	p.velocity = Vector3.ZERO
	game.cam_pos = pos
	unlock()
	await physics_frame
	await settle()
func reset():
	m.restore({})
	unlock()
	freeze()
	await settle()
func start(id: String, variant: String):
	load("res://pruebas/datos_progreso.gd").intermedias(m)
	m._accept(id, variant)
	freeze()
	unlock()
	await physics_frame
	await settle()
func kill_guards():
	for g in m.guards:
		if is_instance_valid(g) and g.mode != "dead": g.take_damage(1000.0,p.global_position,true)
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
	p = game.player
	m.set_process(false)
	freeze()
	unlock()
	await start("llaves", "sin_foto")
	m.has_keys = true
	m.extra.unlock_cars()
	for car in m.extra.cars:
		await move_to(car.global_position+Vector3(2.7,0,0))
		m._update_marker()
		verify("ningun candidato revela el suelo ni lleva letrero", not m.marker_visual.visible and car.find_children("*","Label3D",true,false).is_empty())
	await move_to(m.guards[0].global_position+Vector3(0,0,4))
	verify("Llaves nunca tiene escena de deteccion", not m.arrival.check_encounter() and not paused)
	await reset()
	await start("zen", "ultimo_envio")
	var zone = m.site_index
	var guard = m.guards[0]
	await move_to(m.Locations.point("zen",zone,Vector3(-18,0.1,-37)))
	verify("pared del recinto bloquea deteccion", not m.arrival.can_see(guard))
	await move_to(guard.global_position+Vector3(0,0,5))
	verify("enemigo puede verte en el patio", m.arrival.can_see(guard))
	m.extra.time_remaining = 145.5
	var old_camera = game.get_viewport().get_camera_3d()
	var old_body = p.body.visible
	var old_vm = p.vm.visible
	verify("vision inicia alerta de Zen", m.arrival.check_encounter() and m.arrival.active and paused)
	verify("alerta protege jugador y bloquea juego", not p.active and p.invulnerable and p.cutscene and m.blocks_player_input())
	verify("dialogo de Zen reclama la droga", m.arrival.subtitle.text.contains("nuestra droga") and m.arrival.subtitle.text.contains("Mátenlo"))
	m._process(50.0)
	verify("alerta no consume plazo de Zen", is_equal_approx(m.extra.time_remaining,145.5))
	m.arrival._process(4.0)
	verify("alerta termina automaticamente", not paused and not m.arrival.active and game.menu.state == "play")
	verify("restaura camara HUD y visibilidad de armas", game.get_viewport().get_camera_3d() == old_camera and game.hud.visible and p.body.visible == old_body and p.vm.visible == old_vm and not p.cutscene and not p.invulnerable and p.active)
	unlock()
	verify("no repite alerta de la misma zona", not m.arrival.check_encounter())
	var save = m.serialize()
	m.restore(save)
	freeze()
	unlock()
	await settle()
	verify("cargar conserva alerta ya vista", m.alerts_seen.has(str(zone)) and not m.arrival.check_encounter())
	kill_guards()
	m._update_objective()
	p._enter_car(m.extra.cargo_car)
	m._update_objective()
	verify("vehiculo robado se conserva como objetivo critico", m.extra.cargo_car.is_in_group("mission_critical") and m.phase == "entregar")
	# Otra camara breve mientras conduce: RT no debe dejar bloqueado al jugador.
	m.arrival.play(m.contacts["zen"])
	m.arrival.input_ready_at = 0
	var event = InputEventJoypadButton.new()
	event.button_index = JOY_BUTTON_A
	event.pressed = true
	m.arrival._input(event)
	verify("A omite alerta y devuelve control del vehiculo", not m.arrival.active and not paused and not m.blocks_player_input() and p.in_car == m.extra.cargo_car)
	m.extra.cargo_car.dead = true
	m._update_objective()
	verify("destruir carga cancela y expulsa del vehiculo", m.active_id.is_empty() and p.in_car == null)
	await reset()
	await start("zen","ultimo_envio")
	var legacy = m.serialize()
	legacy["extra"].erase("camioneta")
	legacy["fase"] = "entregar"
	legacy["extra"]["tiempo"] = 90.0
	await move_to(Vector3(20,0.2,25))
	m.restore(legacy)
	freeze()
	unlock()
	await settle()
	verify("entrega antigua migra a camioneta y conserva plazo", m.active_variant == "ultimo_envio" and m.phase == "entregar" and is_instance_valid(m.extra.cargo_car) and (m.extra.cargo_car.global_position.distance_to(p.global_position) < 10.0 or m.extra.cargo_car.global_position.distance_to(m.Locations.objective("zen",m.site_index)) < 4.0) and m.extra.time_remaining == 90.0 and m._living_guards() == 0)
	await reset()
	await start("carnicero","lista_negra")
	var zones = m.extra.target_sites.duplicate()
	for current_zone in zones:
		guard = m.guards.filter(func(g): return g.get_meta("mission_zone_index") == current_zone)[0]
		await move_to(guard.global_position+Vector3(0,0,4))
		verify("deteccion independiente en refugio "+str(current_zone), m.arrival.check_encounter() and m.arrival.active and m.arrival.subtitle.text.contains("cabrón"))
		m.arrival.cancel()
		unlock()
	verify("tres refugios dejan tres alertas vistas", m.alerts_seen.size() == 3)
	save = m.serialize()
	m.restore(save)
	freeze()
	unlock()
	await settle()
	verify("guardado conserva zonas y alertas de tres refugios", m.extra.target_sites == zones and m.alerts_seen.size() == 3)
	m.extra.targets[1].take_damage(1000.0,p.global_position,true)
	legacy = m.serialize()
	legacy["extra"].erase("zonas")
	for target in legacy["extra"]["objetivos"]:
		if not target.get("muerto",false): target["pos"] = m.Locations.objective("carnicero",m.site_index)
	m.restore(legacy)
	freeze()
	unlock()
	await settle()
	verify("lista antigua redistribuye supervivientes sin revivir bajas", m.extra.targets_down == [false,true,false] and m.extra.targets[1] == null and m.extra.targets[0].global_position.distance_to(m.extra.targets[2].global_position) > 300.0)
	# Cargar una partida durante la escena debe restaurar pausa y cámara antes de recrear actores.
	guard = m.guards.filter(func(g): return is_instance_valid(g))[0]
	m.arrival.play(guard)
	var during = m.serialize()
	m.restore(during)
	freeze()
	unlock()
	await settle()
	verify("cargar durante alerta restaura juego y camara", not m.arrival.active and not paused and p.active and game.menu.state == "play" and game.get_viewport().get_camera_3d() == p.cam)
	await reset()
	# Decorados detallados, agrupados y construidos sólo cuando se solicitan.
	var counts = {}
	for id in m.Data.ORDER:
		verify("abre decorado "+id, m._start_cinematic(id,false,true))
		var stage = m.director.stage
		counts[id] = {"piezas":stage.decoration_instances,"grupos":stage.find_children("*","MultiMeshInstance3D",true,false).size()}
		verify("decorado propio y cuatro grupos de objetos "+id, stage.theme == id and stage.prop_groups.size() == 4 and stage.decoration_instances > 100)
		verify("geometria del decorado agrupada "+id, counts[id]["grupos"] < 50 and counts[id]["grupos"]*3 < counts[id]["piezas"])
		verify("actores y cuatro planos utilizables "+id, stage.actors.size() == 2 and stage.shots.size() == 4 and stage.camera.fov == 51.0)
		verify("ciudad no se dibuja detras del decorado "+id, game.get_viewport().disable_3d and m.director.viewport.own_world_3d)
		for shot in stage.shots:
			stage.set_shot(shot,true)
			verify("camara finita "+id+" "+shot, stage.camera.transform.is_finite())
		var remembered = stage
		m.director._finish(true)
		unlock()
		verify("cerrar devuelve renderizado y pausa "+id, not game.get_viewport().disable_3d and not paused and stage.process_mode == Node.PROCESS_MODE_DISABLED and m.director.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED)
		m._start_cinematic(id,false,true)
		verify("reabrir reutiliza sala "+id, m.director.stage == remembered)
		m.director._finish(true)
		unlock()
	verify("taller incluye carroceria real del juego", m.director.stages["llaves"].has_node("AutoEnElevador"))
	verify("salas tienen decoracion distinta", counts["llaves"]["piezas"] != counts["zen"]["piezas"] and counts["zen"]["piezas"] != counts["carnicero"]["piezas"])
	# Camioneta accesible en los tres almacenes; pérdida del objetivo falla sin pagar.
	var cargo_sites = {}
	await reset()
	await start("zen","ultimo_envio")
	var cargo_template = m.serialize()
	for desired in 3:
		var cargo_state = cargo_template.duplicate(true)
		cargo_state["ubicacion"] = desired
		cargo_state["guardias"] = []
		cargo_state["extra"]["camioneta"] = {}
		m.restore(cargo_state)
		freeze()
		unlock()
		await physics_frame
		await settle()
		cargo_sites[m.site_index] = true
		verify("carga aparece dentro del almacen "+str(m.site_index), is_instance_valid(m.extra.cargo_car) and m.extra.cargo_car.global_position.distance_to(m.Locations.objective("zen",m.site_index)) < 4.0 and m._living_guards() == 6)
	verify("camioneta funciona en los tres almacenes", cargo_sites.size() == 3)
	print("RESULTADO_REVISION_MISIONES ",JSON.stringify({"comprobaciones":checks,"fallos":failures,"decorados":counts}))
	m.fail("Fin de pruebas")
	paused = false
	for node in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):
		node.stop()
		node.stream = null
	await create_timer(0.2).timeout
	game.queue_free()
	await settle()
	quit(0 if failures.is_empty() else 1)
