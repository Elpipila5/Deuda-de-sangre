extends SceneTree
## Eventos Xbox simulados: comprueba asignaciones reales y su comportamiento según el contexto.
var game
var p
var checks = 0
var failures: Array[String] = []

func _init(): call_deferred("run")

func verify(label: String, condition: bool):
	checks += 1
	if not condition: failures.append(label)
	print("MANDO ", "OK " if condition else "FALLO ", label)

func button(id: int, pressed: bool):
	var e = InputEventJoypadButton.new()
	e.button_index = id
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func axis(id: int, value: float):
	var e = InputEventJoypadMotion.new()
	e.axis = id
	e.axis_value = value
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func key(id: int, pressed: bool):
	var e = InputEventKey.new()
	e.keycode = id
	e.physical_keycode = id
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func mouse(id: int, pressed: bool):
	var e = InputEventMouseButton.new()
	e.button_index = id
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func settle():
	for i in 3: await process_frame

func reset_inputs():
	for id in range(JOY_BUTTON_MAX): button(id, false)
	for id in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]: axis(id, 0.0)
	for id in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT, KEY_SPACE, KEY_R, KEY_F, KEY_E]: key(id, false)
	mouse(MOUSE_BUTTON_LEFT, false)
	await settle()
	mouse(MOUSE_BUTTON_RIGHT, false)
	await settle()

func binding_buttons(action: String) -> Array:
	var values = []
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadButton: values.append(e.button_index)
	return values

func run():
	seed(18112026)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 12: await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	game.menu.state = "play"
	game.menu.root.hide()
	game._start_game()
	p = game.player
	p.set_physics_process(false)
	game.hud.set_process(false)
	for node in get_nodes_in_group("npc") + get_nodes_in_group("car"): node.set_physics_process(false)
	game.weather_kind = 0
	game.wx_rain = 0.0
	game.misiones.input_locked = false
	game.misiones.unlock_at = 0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var Hints = game.Hints
	var can_capture = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	print("ENTORNO_MANDO ", {"pantalla": DisplayServer.get_name(), "captura_raton": can_capture, "eventos_simulados": true})
	var expected = {"jump": JOY_BUTTON_A, "sprint": JOY_BUTTON_LEFT_STICK, "reload": JOY_BUTTON_X, "interact": JOY_BUTTON_Y, "mug": JOY_BUTTON_RIGHT_SHOULDER, "wheel": JOY_BUTTON_LEFT_SHOULDER, "weapon_prev": JOY_BUTTON_DPAD_LEFT, "weapon_next": JOY_BUTTON_DPAD_RIGHT, "holster": JOY_BUTTON_DPAD_DOWN, "radio_toggle": JOY_BUTTON_DPAD_DOWN, "radio_prev": JOY_BUTTON_DPAD_LEFT, "radio_next": JOY_BUTTON_DPAD_RIGHT, "help": JOY_BUTTON_BACK, "pause": JOY_BUTTON_START, "handbrake": JOY_BUTTON_RIGHT_SHOULDER, "fire_heli": JOY_BUTTON_RIGHT_SHOULDER, "rocket_heli": JOY_BUTTON_LEFT_SHOULDER, "mission_journal": JOY_BUTTON_RIGHT_STICK}
	for action in expected:
		verify("boton exclusivo de " + action, binding_buttons(action) == [expected[action]])
	var sizes = {}
	for action in InputMap.get_actions(): sizes[action] = InputMap.action_get_events(action).size()
	game._setup_input()
	var stable = true
	for action in sizes: stable = stable and InputMap.action_get_events(action).size() == sizes[action]
	verify("volver a configurar no duplica botones", stable)
	var reconnected = InputEventJoypadButton.new()
	reconnected.device = 3
	reconnected.button_index = JOY_BUTTON_A
	reconnected.pressed = true
	verify("salto admite mando con otro identificador", reconnected.is_action_pressed("jump"))
	reconnected.button_index = JOY_BUTTON_RIGHT_STICK
	verify("diario admite mando reconectado", reconnected.is_action_pressed("mission_journal"))
	button(JOY_BUTTON_A, true)
	verify("A activa salto y no carrera", Input.is_action_pressed("jump") and not Input.is_action_pressed("sprint"))
	verify("A acepta opciones de menu", Input.is_action_pressed("ui_accept"))
	button(JOY_BUTTON_A, false)
	await settle()
	button(JOY_BUTTON_B, true)
	verify("B corresponde a volver", Input.is_action_pressed("ui_cancel"))
	button(JOY_BUTTON_B, false)
	await settle()
	axis(JOY_AXIS_LEFT_X, 0.8)
	axis(JOY_AXIS_LEFT_Y, -0.9)
	verify("stick izquierdo mueve en dos ejes", Input.get_action_strength("move_right") > 0.5 and Input.get_action_strength("move_fwd") > 0.5)
	axis(JOY_AXIS_RIGHT_X, -0.8)
	axis(JOY_AXIS_RIGHT_Y, 0.9)
	verify("stick derecho genera entrada de camara", Input.get_action_strength("look_left") > 0.5 and Input.get_action_strength("look_down") > 0.5)
	reset_inputs()
	await settle()

	var floor = StaticBody3D.new()
	floor.collision_layer = 1
	var shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(40, 1, 40)
	floor.add_child(shape)
	game.add_child(floor)
	floor.global_position = Vector3(0, 299.5, 0)
	p.global_position = Vector3(0, 300.1, 0)
	p.yaw = 0.0
	p.pitch = 0.0
	p.velocity = Vector3.ZERO
	await physics_frame
	await settle()
	for i in 30: p._walk(1.0 / 60.0)
	verify("jugador apoyado en suelo de prueba", p.is_on_floor())
	button(JOY_BUTTON_A, true)
	p._walk(1.0 / 60.0)
	verify("A produce un salto real", p.velocity.y > 0.0 and not p.pad_sprinting)
	button(JOY_BUTTON_A, false)
	await settle()
	p.global_position = Vector3(0, 300.1, 0)
	p.velocity = Vector3.ZERO
	for i in 30: p._walk(1.0 / 60.0)
	axis(JOY_AXIS_LEFT_Y, -1.0)
	button(JOY_BUTTON_LEFT_STICK, true)
	p._walk(1.0 / 60.0)
	verify("L3 activa carrera sin saltar", p.pad_sprinting and p.velocity.y <= 0.0)
	button(JOY_BUTTON_LEFT_STICK, false)
	await settle()
	await settle()
	for i in 25: p._walk(1.0 / 60.0)
	verify("carrera continua al soltar L3", p.pad_sprinting and Vector2(p.velocity.x, p.velocity.z).length() > 8.0)
	button(JOY_BUTTON_LEFT_STICK, true)
	p._walk(1.0 / 60.0)
	button(JOY_BUTTON_LEFT_STICK, false)
	await settle()
	await settle()
	for i in 25: p._walk(1.0 / 60.0)
	verify("segundo clic L3 vuelve a caminar", not p.pad_sprinting and Vector2(p.velocity.x, p.velocity.z).length() < 6.0)
	button(JOY_BUTTON_LEFT_STICK, true)
	p._walk(1.0 / 60.0)
	button(JOY_BUTTON_LEFT_STICK, false)
	await settle()
	axis(JOY_AXIS_LEFT_Y, 0.0)
	p._walk(1.0 / 60.0)
	verify("soltar stick cancela carrera", not p.pad_sprinting)
	reset_inputs()
	await settle()
	p.global_position = Vector3(0, 400, 0)
	p.velocity = Vector3(0, -7.0, 0)
	p._walk(1.0 / 60.0)
	p.velocity.y = -7.0  # Tras teletransportar, move_and_slide actualiza el contacto anterior con el suelo.
	button(JOY_BUTTON_LEFT_STICK, true)
	p._walk(1.0 / 60.0)
	verify("L3 no abre paracaidas durante caida", not p.chute)
	button(JOY_BUTTON_LEFT_STICK, false)
	await settle()
	button(JOY_BUTTON_A, true)
	p._walk(1.0 / 60.0)
	verify("A abre el paracaidas", p.chute and p.canopy.visible)
	button(JOY_BUTTON_A, false)
	await settle()
	p.chute = false
	p.canopy.visible = false
	p.pad_sprinting = true
	paused = true
	verify("pausar cancela carrera activada", not p.pad_sprinting)
	paused = false
	reset_inputs()
	await settle()
	p.global_position = Vector3(0, 300.1, 0)
	p.velocity = Vector3.ZERO
	key(KEY_W, true)
	key(KEY_SHIFT, true)
	for i in 25: p._walk(1.0 / 60.0)
	verify("teclado conserva Shift para correr", not Hints.pad and Vector2(p.velocity.x, p.velocity.z).length() > 8.0)
	key(KEY_SHIFT, false)
	for i in 25: p._walk(1.0 / 60.0)
	verify("soltar Shift vuelve a caminar", Vector2(p.velocity.x, p.velocity.z).length() < 6.0)
	reset_inputs()
	await settle()

	p.select_weapon(0)
	p.cooldown = 0.0
	var ammo = p.mag[0]
	axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	p._weapon_input()
	verify("RT genera accion de disparo a pie", Input.is_action_pressed("shoot") and (p.mag[0] == ammo - 1 if can_capture else true))
	axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	p._weapon_input()
	verify("LT apunta a pie", p.aiming)
	axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	p._weapon_input()
	p.mag[0] = ammo - 1
	button(JOY_BUTTON_X, true)
	p._weapon_input()
	verify("X inicia recarga", p.reload_t > 0.0)
	button(JOY_BUTTON_X, false)
	await settle()
	p.holster_weapon()
	p.give_weapon(5)
	button(JOY_BUTTON_LEFT_SHOULDER, true)
	p._wheel_update()
	verify("LB abre rueda de armas", p.wheel_open)
	axis(JOY_AXIS_RIGHT_X, -1.0)
	p._wheel_update()
	var yaw_before = p.yaw
	p._pad_look(0.1)
	verify("stick derecho selecciona escopeta en la rueda", p.wheel_sel == 5 and p.yaw == yaw_before)
	button(JOY_BUTTON_LEFT_SHOULDER, false)
	await settle()
	p._wheel_update()
	verify("soltar LB equipa arma elegida", p.weapon_equipped and p.cur == 5)
	axis(JOY_AXIS_RIGHT_X, 0.0)
	button(JOY_BUTTON_DPAD_RIGHT, true)
	p._wheel_update()
	verify("cruceta derecha cambia al siguiente espacio", p.cur == 0)
	button(JOY_BUTTON_DPAD_RIGHT, false)
	await settle()
	button(JOY_BUTTON_DPAD_LEFT, true)
	p._wheel_update()
	verify("cruceta izquierda cambia al anterior", p.cur == 5)
	button(JOY_BUTTON_DPAD_LEFT, false)
	await settle()
	button(JOY_BUTTON_DPAD_DOWN, true)
	p._physics_process(1.0 / 60.0)
	verify("cruceta abajo guarda arma al caminar", not p.weapon_equipped and not game.radio_on)
	button(JOY_BUTTON_DPAD_DOWN, false)
	await settle()
	reset_inputs()
	await settle()

	var car = game.spawn_parked_at(Vector3(12, 300, 0), 0.0, Color.BLUE, false, false)
	car.set_physics_process(false)
	p.global_position = car.global_position + Vector3(-2, 0, 0)
	await settle()
	button(JOY_BUTTON_Y, true)
	p._physics_process(1.0 / 60.0)
	verify("Y entra en vehiculo", p.in_car == car)
	button(JOY_BUTTON_Y, false)
	await settle()
	await settle()
	axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	car.speed = 0.0
	car._drive(0.1)
	verify("RT acelera coche", car.speed > 0.0)
	axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	car._drive(0.1)
	verify("LT frena coche", car.speed < 0.0)
	axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	button(JOY_BUTTON_RIGHT_SHOULDER, true)
	car.speed = 20.0
	car._drive(0.1)
	verify("RB aplica freno de mano", car.speed < 18.0)
	button(JOY_BUTTON_RIGHT_SHOULDER, false)
	await settle()
	button(JOY_BUTTON_A, true)
	car.speed = 20.0
	car._drive(0.1)
	verify("A ya no activa freno de mano", car.speed > 18.0)
	button(JOY_BUTTON_A, false)
	await settle()
	axis(JOY_AXIS_LEFT_X, 0.8)
	var car_yaw = car.rotation.y
	car._drive(0.1)
	verify("stick izquierdo gira coche", car.rotation.y != car_yaw)
	axis(JOY_AXIS_LEFT_X, 0.0)
	button(JOY_BUTTON_DPAD_DOWN, true)
	p._physics_process(1.0 / 60.0)
	verify("cruceta abajo enciende radio del coche", game.radio_on and car.get_meta("radio_enabled"))
	button(JOY_BUTTON_DPAD_DOWN, false)
	await settle()
	var station = game.radio_station
	var weapon_id = p.cur
	button(JOY_BUTTON_DPAD_RIGHT, true)
	p._physics_process(1.0 / 60.0)
	verify("cruceta derecha cambia radio sin cambiar arma", game.radio_station == posmod(station + 1, game.STATIONS.size()) and p.cur == weapon_id)
	button(JOY_BUTTON_DPAD_RIGHT, false)
	await settle()
	button(JOY_BUTTON_DPAD_LEFT, true)
	p._physics_process(1.0 / 60.0)
	verify("cruceta izquierda vuelve a emisora anterior", game.radio_station == station)
	button(JOY_BUTTON_DPAD_LEFT, false)
	await settle()
	button(JOY_BUTTON_Y, true)
	p._physics_process(1.0 / 60.0)
	verify("Y sale de vehiculo", p.in_car == null and not car.driven)
	button(JOY_BUTTON_Y, false)
	await settle()
	reset_inputs()
	await settle()

	var heli = get_nodes_in_group("car").filter(func(n): return n.get("is_heli") == true)[0]
	heli.global_position = Vector3(300, 80, 300)
	heli.rotor_speed = 40.0
	heli.vy = 0.0
	heli.fire_cd = 0.0
	heli.rocket_cd = 0.0
	p._enter_car(heli)
	p._car_mode(0.0)
	await settle()
	var shots = heli.shots
	axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	heli._player(0.1)
	verify("RT sube helicoptero sin disparar", heli.vy > 0.0 and heli.shots == shots and game.rockets.is_empty())
	axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	heli.vy = 0.0
	heli._player(0.1)
	verify("LT baja helicoptero sin lanzar misil", heli.vy < 0.0 and game.rockets.is_empty())
	axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	button(JOY_BUTTON_RIGHT_SHOULDER, true)
	heli._weapons(0.1)
	verify("RB activa ametralladora del helicoptero", Input.is_action_pressed("fire_heli") and (heli.shots == shots + 1 if can_capture else true))
	button(JOY_BUTTON_RIGHT_SHOULDER, false)
	await settle()
	button(JOY_BUTTON_LEFT_SHOULDER, true)
	heli._weapons(0.1)
	verify("LB activa cohete del helicoptero", Input.is_action_pressed("rocket_heli") and (game.rockets.size() == 1 if can_capture else true))
	button(JOY_BUTTON_LEFT_SHOULDER, false)
	await settle()
	button(JOY_BUTTON_A, true)
	verify("A no cambia altura ni dispara helicoptero", not Input.is_action_pressed("heli_up") and not Input.is_action_pressed("fire_heli"))
	button(JOY_BUTTON_A, false)
	await settle()
	mouse(MOUSE_BUTTON_LEFT, true)
	heli.fire_cd = 0.0
	heli._weapons(0.1)
	verify("clic izquierdo conserva ametralladora del helicoptero", Input.is_action_pressed("fire_heli") and (heli.shots == shots + 2 if can_capture else true))
	mouse(MOUSE_BUTTON_LEFT, false)
	await settle()
	mouse(MOUSE_BUTTON_RIGHT, true)
	heli.rocket_cd = 0.0
	heli._weapons(0.1)
	verify("clic derecho conserva accion de cohete", Input.is_action_pressed("rocket_heli") and (game.rockets.size() == 2 if can_capture else true))
	mouse(MOUSE_BUTTON_RIGHT, false)
	await settle()
	p._exit_car()
	reset_inputs()
	await settle()

	button(JOY_BUTTON_RIGHT_STICK, true)
	verify("R3 abre diario", is_instance_valid(game.misiones.journal) and paused)
	button(JOY_BUTTON_RIGHT_STICK, false)
	await settle()
	await settle()
	var focus = root.get_viewport().gui_get_focus_owner()
	verify("diario entrega foco a boton navegable", focus is Button and focus.focus_mode == Control.FOCUS_ALL)
	button(JOY_BUTTON_DPAD_DOWN, true)
	await process_frame
	button(JOY_BUTTON_DPAD_DOWN, false)
	await settle()
	var next_focus = root.get_viewport().gui_get_focus_owner()
	verify("cruceta navega botones del diario", next_focus is Button and next_focus != focus)
	button(JOY_BUTTON_B, true)
	verify("B cierra diario", not is_instance_valid(game.misiones.journal) and not paused)
	button(JOY_BUTTON_B, false)
	await settle()
	game.misiones.input_locked = false
	game.misiones.unlock_at = 0
	game.money = 10000
	game.shop_ui.open()
	game.shop_ui.sel = 1
	button(JOY_BUTTON_A, true)
	verify("A compra arma en armeria", p.owned[1] and p.weapon_order.back() == 1)
	button(JOY_BUTTON_A, false)
	await settle()
	p.res[1] = 0
	button(JOY_BUTTON_X, true)
	verify("X compra municion en armeria", p.res[1] == game.shop_ui.CATALOG[1]["ammo_pack"])
	button(JOY_BUTTON_X, false)
	await settle()
	button(JOY_BUTTON_B, true)
	verify("B cierra armeria", not game.shop_ui.is_open and not paused)
	button(JOY_BUTTON_B, false)
	await settle()
	verify("inicia conversacion con mando", game.misiones._start_cinematic("zen", false, false))
	var director = game.misiones.director
	director.input_ready_at = 0
	button(JOY_BUTTON_A, true)
	verify("A revela linea de dialogo", director.ui.is_revealed())
	verify("dialogo indica A para continuar", director.ui.next_button.text.contains("[A]"))
	button(JOY_BUTTON_A, false)
	await settle()
	await settle()
	button(JOY_BUTTON_A, true)
	verify("segunda A avanza conversacion", director.line_index == 1 and director.active)
	button(JOY_BUTTON_A, false)
	await settle()
	button(JOY_BUTTON_START, true)
	verify("Menu omite conversacion y devuelve juego", not director.active and not paused and p.active and game.menu.state == "play")
	button(JOY_BUTTON_START, false)
	await settle()
	game.misiones.input_locked = false
	game.misiones.unlock_at = 0
	await settle()
	button(JOY_BUTTON_START, true)
	verify("Menu abre pausa durante juego", paused and game.menu.state == "pause")
	button(JOY_BUTTON_START, false)
	await settle()
	await settle()
	button(JOY_BUTTON_A, true)
	await process_frame
	button(JOY_BUTTON_A, false)
	await settle()
	verify("A acepta continuar desde pausa", not paused and game.menu.state == "play")
	button(JOY_BUTTON_START, true)
	button(JOY_BUTTON_START, false)
	await settle()
	button(JOY_BUTTON_B, true)
	verify("B vuelve desde pausa", not paused and game.menu.state == "play")
	button(JOY_BUTTON_B, false)
	await settle()
	Hints.pad = true
	verify("ayuda muestra A L3 y RB correctos", Hints.lab("jump") == "A" and Hints.lab("sprint") == "L3" and Hints.lab("handbrake") == "RB")
	verify("ayuda muestra helicoptero sin gatillos de armas", Hints.lab("heli_up") == "RT" and Hints.lab("heli_down") == "LT" and Hints.lab("fire_heli") == "RB" and Hints.lab("rocket_heli") == "LB")
	var table = game.hud.help_panel
	table.mode = "both"
	verify("tabla explica carrera con clic de stick", table.row_text("sprint", "") == "Correr (Shift mantener / L3 pulsar)")
	game.misiones._update_tracker()
	verify("encargos muestran controles del mando", game.misiones.tracker.text.contains("[R3]") and not game.misiones.tracker.text.contains("[J]"))
	key(KEY_W, true)
	verify("ayuda vuelve al teclado al usarlo", not Hints.pad and Hints.lab("jump") == "ESPACIO")
	key(KEY_W, false)
	print("RESULTADO_MANDO ", JSON.stringify({"comprobaciones": checks, "fallos": failures}))
	reset_inputs()
	paused = false
	for r in game.rockets: r["node"].queue_free()
	game.rockets.clear()
	for node in game.find_children("*", "AudioStreamPlayer", true, false) + game.find_children("*", "AudioStreamPlayer3D", true, false):
		node.stop()
		node.stream = null
	await create_timer(0.2).timeout
	game.queue_free()
	await settle()
	quit(0 if failures.is_empty() else 1)
