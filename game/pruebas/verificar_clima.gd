extends SceneTree
## Ejecutar: godot --headless --path . --script res://pruebas/verificar_clima.gd
## Pruebas del clima real, iluminación, reloj y opciones; no escribe ajustes ni partidas guardadas.

var game
var checks = 0
var failures: Array[String] = []

func _init():
	call_deferred("run")

func verify(label: String, condition: bool):
	checks += 1
	if not condition:
		failures.append(label)
	print("CLIMA ", "OK " if condition else "FALLO ", label)

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 12:
		await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	game.menu.state = "play"
	game.menu.root.hide()
	game._start_game()
	game.player.set_physics_process(false)
	for node in get_nodes_in_group("npc") + get_nodes_in_group("car"):
		node.set_physics_process(false)
	var original_settings = game.Settings.data.duplicate(true)
	game.thunder_t = 10000.0
	verify("arranque y tres contactos conservados", game.misiones.contacts.size() == 3)
	verify("zonas bajo techo conservadas", not game.rain_zones.is_empty() and game.precip_mats.size() == 2)
	verify("terreno y carreteras conservados", game.terrain_mat != null and not game.road_mats.is_empty())
	game.cam_pos = game.player.global_position
	game._update_precip_zones()
	verify("zonas enviadas a la lluvia", game.precip_mats[0].get_shader_parameter("za0").z > 0.0)

	game.rng.seed = 20461115
	var counts = {0: 0, 2: 0, 3: 0, 4: 0}
	var valid = true
	for i in 100000:
		var kind = game._pick_dynamic_weather()
		if not counts.has(kind):
			valid = false
		else:
			counts[kind] += 1
	print("DISTRIBUCION 100000 sorteos: ", counts)
	verify("dinamico nunca fuerza atardecer", valid)
	verify("nieve configurada exactamente al 20 por ciento", game.DYNAMIC_WEATHER_WEIGHTS[3] == [4, 20])
	verify("nieve estadisticamente cercana al 20 por ciento", absf(float(counts[4]) / 100000.0 - 0.2) < 0.005)
	verify("nieve menos frecuente que cada otro clima", counts[4] < counts[0] and counts[4] < counts[2] and counts[4] < counts[3])
	verify("despejado cercano al 30 por ciento", absf(float(counts[0]) / 100000.0 - 0.3) < 0.005)
	verify("nublado cercano al 25 por ciento", absf(float(counts[2]) / 100000.0 - 0.25) < 0.005)
	verify("lluvia cercana al 25 por ciento", absf(float(counts[3]) / 100000.0 - 0.25) < 0.005)

	game.Settings.data["cycle"] = false
	game.Settings.data["weather"] = 5
	game.Settings.data["hour"] = 22.5
	game._init_weather()
	verify("inicio dinamico conserva la hora", is_equal_approx(game.hour, 22.5) and game.dynamic and game.weather_kind != 1)
	game._update_day_night(30.0)
	verify("dinamico avanza sin depender de ajustes antiguos", is_equal_approx(game.hour, 23.5))
	game._apply_time(6.0)
	var saw_day = false
	var saw_night = false
	for i in 36:
		game._update_day_night(20.0)
		game._apply_time(game.hour)
		saw_day = saw_day or game.night < 0.01
		saw_night = saw_night or game.night > 0.99
	verify("ciclo completo incluye dia y noche", saw_day and saw_night)
	verify("24 horas duran doce minutos", absf(game.hour - 6.0) < 0.00001)
	game._apply_time(23.8)
	game._update_day_night(12.0)
	verify("paso continuo por medianoche", absf(game.hour - 0.2) < 0.00001)
	game._apply_time(10.0)
	game._update_day_night(3.0)
	var large_step_hour = game.hour
	game._apply_time(10.0)
	for i in 180:
		game._update_day_night(1.0 / 60.0)
	verify("velocidad independiente de FPS", absf(game.hour - large_step_hour) < 0.00001)
	var held_hour = game.hour
	paused = true
	game._update_day_night(100.0)
	verify("reloj detenido durante pausa", is_equal_approx(game.hour, held_hour))
	paused = false
	for state in ["cinematic", "missions", "title"]:
		game.menu.state = state
		game._update_day_night(100.0)
		verify("reloj detenido en " + state, is_equal_approx(game.hour, held_hour))
	game.menu.state = "play"
	game._apply_time(22.25)
	for i in 100:
		game.dyn_timer = 0.0
		game._update_weather(0.0)
	verify("cambios atmosfericos no saltan la hora", is_equal_approx(game.hour, 22.25))
	verify("intervalo de cambios entre 90 y 200 segundos", game.dyn_timer >= 90.0 and game.dyn_timer <= 200.0)

	for kind in [0, 2, 3, 4]:
		var day_color: Color
		for test_hour in [12.0, 0.0]:
			game.Settings.data["weather"] = kind
			game._update_weather(0.0)
			game._apply_time(test_hour)
			for i in 100:
				game._update_weather(0.1)
			game._weather_tick()
			var label = "clima %d a las %02d h" % [kind, int(test_hour)]
			verify(label + " conserva hora", is_equal_approx(game.hour, test_hour))
			verify(label + " iluminacion", game.night < 0.01 if test_hour == 12.0 else game.night > 0.99)
			verify(label + " lluvia", game.rain_fx.emitting == (kind == 3))
			verify(label + " nieve", game.snow_fx.emitting == (kind == 4))
			verify(label + " superficies", is_equal_approx(float(game.terrain_mat.get_shader_parameter("wet")), game.wx_wet) and is_equal_approx(float(game.road_mats[0].get_shader_parameter("snow")), game.wx_snowc))
			var sky_color: Color = game.sky_mat.get_shader_parameter("top_color")
			if test_hour == 12.0:
				day_color = sky_color
			else:
				verify("cielo nocturno mas oscuro en clima " + str(kind), sky_color.get_luminance() < day_color.get_luminance())
	game.Settings.data["weather"] = 0
	game._update_weather(0.0)
	game._apply_time(0.0)
	verify("nombre de cielo claro de noche", game.weather_name() == "Despejado")
	game._apply_time(12.0)
	verify("nombre de cielo claro de dia", game.weather_name() == "Soleado")
	game._update_day_night(30.0)
	verify("clima fijo permite reloj detenido", is_equal_approx(game.hour, 12.0))
	game.Settings.data["cycle"] = true
	game._update_day_night(30.0)
	verify("clima fijo permite activar ciclo", is_equal_approx(game.hour, 13.0))
	game.Settings.data["weather"] = 1
	game._update_weather(0.0)
	game._update_day_night(100.0)
	verify("atardecer manual conserva hora fija", is_equal_approx(game.hour, game.ATARDECER_HOUR))
	game.Settings.data["weather"] = 5
	game._update_weather(0.0)
	verify("activar dinamico desde atardecer conserva hora", is_equal_approx(game.hour, game.ATARDECER_HOUR) and game.weather_kind != 1)

	game.Settings.data["cycle"] = false
	game.menu._build_options()
	verify("opcion automatica visible y marcada", game.menu.cycle_control.button_pressed and game.menu.cycle_control.disabled)
	game.menu._changed("weather", 2)
	verify("clima fijo devuelve control del ciclo", not game.menu.cycle_control.button_pressed and not game.menu.cycle_control.disabled)
	game.menu._changed("cycle", true)
	verify("casilla manual se mantiene funcional", game.Settings.data["cycle"] and game.menu.cycle_control.button_pressed)
	game.menu._changed("weather", 5)
	verify("volver a dinamico reactiva ciclo automatico", game.dynamic and game.menu.cycle_control.button_pressed and game.menu.cycle_control.disabled)
	game.Settings.data = original_settings
	print("RESULTADO_CLIMA ", JSON.stringify({"comprobaciones": checks, "fallos": failures, "distribucion": counts}))
	# Dar tiempo al hilo de audio para liberar las reproducciones antes de cerrar la prueba.
	for node in game.find_children("*", "AudioStreamPlayer", true, false) + game.find_children("*", "AudioStreamPlayer3D", true, false):
		node.stop()
		node.stream = null
	await create_timer(0.2).timeout
	game.queue_free()
	for i in 4:
		await process_frame
	quit(0 if failures.is_empty() else 1)
