extends SceneTree
## Integración real: compra/selección/guardado, mira y misil guiado, radio por vehículo.
## Ejecutar con un XDG_DATA_HOME temporal para aislar los guardados de prueba.
var game
var p
var checks = 0
var failures: Array[String] = []
var had_save = false
var save_backup = PackedByteArray()

func _init():
	call_deferred("run")

func verify(label: String, condition: bool):
	checks += 1
	if not condition: failures.append(label)
	print("ARMAS_RADIO ", "OK " if condition else "FALLO ", label)

func settle():
	for i in 3: await process_frame

func hud():
	game.hud._process(0.0)

func key_select(key: int):
	var event = InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	p._unhandled_input(event)

func has_key(action: String, key: int) -> bool:
	return InputMap.action_get_events(action).any(func(e): return e is InputEventKey and e.physical_keycode == key)

func has_pad(action: String, button: int) -> bool:
	return InputMap.action_get_events(action).any(func(e): return e is InputEventJoypadButton and e.button_index == button)

func clear_inventory():
	p.holster_weapon()
	for i in p.owned.size(): p.owned[i] = false
	p.restore_weapon_order([])

func make_car(position: Vector3):
	var car = game.spawn_parked_at(position, 0.0, Color.BLUE, false, false)
	car.set_physics_process(false)
	return car

func run():
	seed(16112026)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 12: await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	game.menu.state = "play"
	game.menu.root.hide()
	game._start_game()
	p = game.player
	had_save = FileAccess.file_exists(game.Settings.SAVE_PATH)
	if had_save: save_backup = FileAccess.get_file_as_bytes(game.Settings.SAVE_PATH)
	p.set_physics_process(false)
	game.hud.set_process(false)
	for node in get_nodes_in_group("npc") + get_nodes_in_group("car"): node.set_physics_process(false)
	p.health = 10000.0
	game.misiones.input_locked = false
	game.misiones.unlock_at = 0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud()
	verify("inicio con manos libres y sin arma visible", not p.weapon_equipped and not p.vm.visible and p.gun == null)
	verify("pistola inicial conservada en el inventario", p.owned[0] and p.weapon_order == [0])
	verify("HUD sin mira ni municion al estar desarmado", game.hud.lbl_weapon.text == "Manos libres" and not game.hud.lbl_cross.visible and not game.hud.lbl_ammo.visible)
	verify("radio apagada al comenzar", not game.radio_on)
	var initial_ammo = p.mag.duplicate()
	p._shoot()
	p._start_reload()
	Input.action_press("aim")
	p._weapon_input()
	Input.action_release("aim")
	verify("manos libres no dispara ni recarga ni apunta", p.mag == initial_ammo and p.reload_t == 0.0 and not p.aiming and game.rockets.is_empty())

	game.money = 100000
	game.shop_ui.sel = 5
	var before_purchase = game.money
	game.shop_ui.buy()
	verify("compra de escopeta ocupa el siguiente espacio", p.weapon_order == [0, 5] and p.weapon_slot(5) == 2)
	verify("compra descuenta el precio correcto", game.money == before_purchase - game.shop_ui.CATALOG[5]["price"])
	verify("comprar no saca el arma automaticamente", not p.weapon_equipped and not p.vm.visible)
	game.shop_ui.buy()
	verify("armeria equipa al elegir EQUIPAR con manos libres", p.cur == 5 and p.weapon_equipped)
	p.holster_weapon()
	game.money = 0
	game.shop_ui.sel = 1
	game.shop_ui.buy()
	verify("compra rechazada no ocupa un espacio", not p.owned[1] and p.weapon_order == [0, 5] and game.money == 0)
	game.money = 100000
	game.shop_ui.sel = 7
	game.shop_ui.buy()
	game.shop_ui.sel = 2
	game.shop_ui.buy()
	verify("compras posteriores mantienen orden de adquisicion", p.weapon_order == [0, 5, 7, 2])
	key_select(KEY_2)
	hud()
	verify("tecla 2 equipa escopeta en vez del catalogo 2", p.cur == 5 and p.weapon_equipped and p.vm.visible)
	verify("HUD usa numero de inventario", game.hud.lbl_weapon.text == "2. Escopeta")
	key_select(KEY_3)
	verify("tecla 3 equipa bazooka comprada tercera", p.cur == 7)
	key_select(KEY_8)
	verify("espacio vacio no cambia de arma", p.cur == 7)
	p.step_weapon(1)
	verify("rueda rapida sigue orden de compra", p.cur == 2)
	p.step_weapon(1)
	verify("rueda rapida vuelve al primer espacio", p.cur == 0)
	p.step_weapon(-1)
	verify("rueda rapida anterior respeta orden", p.cur == 2)
	var kept_ammo = p.mag[5]
	p.give_weapon(5)
	verify("dar arma ya comprada no duplica ni recarga", p.weapon_order == [0, 5, 7, 2] and p.mag[5] == kept_ammo)
	var kept_order = p.weapon_order.duplicate()
	p.give_weapon(-1)
	p.give_weapon(99)
	verify("adquisiciones invalidas no alteran inventario", p.weapon_order == kept_order)
	p.holster_weapon()
	p.select_weapon(2)
	verify("se puede volver a equipar la misma arma guardada", p.weapon_equipped and p.cur == 2 and p.vm.visible)
	p.mag[2] = 1
	p._start_reload()
	p._viewmodel(0.1)
	verify("recarga real sigue funcionando", p.reload_t > 0.0 and p.rl_on)
	p.holster_weapon()
	hud()
	verify("guardar arma cancela recarga sin regalar municion", not p.weapon_equipped and p.reload_t == 0.0 and not p.rl_on and p.mag[2] == 1)
	verify("arma de tercera persona tambien se guarda", not p.tp_gun.visible)
	p.step_weapon(1)
	verify("cambio desde manos libres empieza en espacio 1", p.cur == 0 and p.weapon_equipped)
	p.holster_weapon()
	p.step_weapon(-1)
	verify("cambio anterior desde manos libres elige ultima compra", p.cur == 2 and p.weapon_equipped)
	p.holster_weapon()
	Input.action_press("wheel")
	p._wheel_update()
	verify("abrir rueda sin elegir conserva manos libres", p.wheel_open and p.wheel_sel == -1)
	Input.action_release("wheel")
	p._wheel_update()
	verify("soltar rueda sin elegir no equipa automaticamente", not p.weapon_equipped)
	Input.action_press("wheel")
	p._wheel_update()
	var angle = TAU * 2.0 / (p.weapon_order.size() + 1) - PI / 2.0
	p.wheel_vec = Vector2(cos(angle), sin(angle)) * 100.0
	p._wheel_update()
	verify("sector 2 de rueda corresponde a escopeta", p.wheel_sel == 5)
	Input.action_release("wheel")
	p._wheel_update()
	verify("soltar rueda equipa el arma elegida", p.cur == 5 and p.weapon_equipped)
	Input.action_press("wheel")
	p._wheel_update()
	p.wheel_vec = Vector2(0, -100)
	p._wheel_update()
	Input.action_release("wheel")
	p._wheel_update()
	verify("rueda tiene opcion para guardar el arma", not p.weapon_equipped)

	clear_inventory()
	game.shop_ui.sel = 5
	game.shop_ui.buy()
	verify("escopeta comprada sin otras armas recibe numero 1", p.weapon_order == [5] and p.weapon_slot(5) == 1)
	key_select(KEY_1)
	verify("tecla 1 funciona con primer arma distinta de pistola", p.cur == 5 and p.weapon_equipped)
	for id in [7, 6, 0, 2, 1, 4, 3]: p.give_weapon(id)
	var ordered = [5, 7, 6, 0, 2, 1, 4, 3]
	verify("ocho armas caben sin espacios reservados", p.weapon_order == ordered)
	for slot in 8:
		key_select(KEY_1 + slot)
		hud()
		verify("tecla y HUD coherentes en espacio " + str(slot + 1), p.cur == ordered[slot] and game.hud.lbl_weapon.text.begins_with(str(slot + 1) + ". "))
	p.mag[5] = 3
	p.res[7] = 7
	game.save_game(p.global_position)
	var saved = ConfigFile.new()
	saved.load(game.Settings.SAVE_PATH)
	verify("guardado contiene el orden de adquisicion", saved.get_value("s", "weapon_order") == ordered)
	p.restore_weapon_order([0, 1, 2, 3, 4, 5, 6, 7])
	p.mag[5] = 0
	p.res[7] = 0
	p.select_weapon(7)
	game._apply_save()
	hud()
	verify("cargar recupera orden y municion por arma", p.weapon_order == ordered and p.mag[5] == 3 and p.res[7] == 7)
	verify("cargar no equipa arma aunque guardaste armado", not p.weapon_equipped and not p.vm.visible and not p.tp_gun.visible and not game.hud.scope.visible)
	key_select(KEY_2)
	verify("teclas tras cargar mantienen los espacios", p.cur == 7 and p.weapon_equipped)
	var legacy = ConfigFile.new()
	legacy.set_value("s", "owned", [true, false, false, false, false, true, false, true])
	legacy.set_value("s", "cur", 7)
	legacy.set_value("s", "pos", Vector3.ZERO)
	legacy.save(game.Settings.SAVE_PATH)
	game._apply_save()
	verify("guardado antiguo se migra sin perder armas", p.weapon_order == [0, 5, 7] and p.owned[0] and p.owned[5] and p.owned[7])
	verify("guardado antiguo tambien empieza desarmado", not p.weapon_equipped)
	p.restore_weapon_order([7, 5, 7, -1, 90, 1, "0"])
	verify("orden invalido se repara sin duplicados ni armas ajenas", p.weapon_order == [7, 5, 0])
	p.restore_weapon_order("dato invalido")
	verify("orden malformado recupera todas las armas propias", p.weapon_order == [0, 5, 7])

	# Espacio abierto elevado: prueba real de raycast y cohete, sin obstáculos de la ciudad.
	p.global_position = Vector3(0, 300, 0)
	p.rotation = Vector3.ZERO
	p.head.rotation = Vector3.ZERO
	p.cam.position = Vector3.ZERO
	p.third_person = false
	var target = make_car(Vector3(0, 300, -40))
	await physics_frame
	await settle()
	p.cam.look_at(target.global_position + Vector3.UP * 0.8)
	p.select_weapon(7)
	p._viewmodel(1.0)
	verify("bazooka sigue visible sin apuntar", p.vm.visible)
	Input.action_press("aim")
	p._weapon_input()
	p._viewmodel(1.0 / 60.0)
	hud()
	verify("bazooka activa cuadricula en el primer cuadro", game.hud.rocket_scope.visible and not game.hud.lbl_cross.visible)
	verify("modelo bazooka no obstruye al apuntar", not p.vm.visible)
	verify("bloqueo se inicia en el mismo cuadro de apuntar", p.lock_target == target and p.lock_state == 1)
	for i in 60:
		p._weapon_input()
		p._viewmodel(1.0 / 60.0)
	hud()
	verify("zoom de bazooka ofrece campo mas amplio", absf(p.cam.fov - 32.0) < 0.01)
	verify("objetivo se fija despues de 0.6 segundos", p.lock_state == 2 and p.lock_target == target)
	verify("mensaje de bloqueo visible sobre la mira", game.hud.lbl_lock.text == "[ OBJETIVO BLOQUEADO ]" and game.hud.lbl_lock.get_index() > game.hud.scope.get_index())
	var wall = StaticBody3D.new()
	wall.collision_layer = 1
	var wall_shape = CollisionShape3D.new()
	wall_shape.shape = BoxShape3D.new()
	wall_shape.shape.size = Vector3(5, 5, 1)
	wall.add_child(wall_shape)
	game.add_child(wall)
	wall.global_position = Vector3(0, 301, -20)
	await physics_frame
	await settle()
	p._update_lock(1.0)
	verify("mira no fija objetivos a traves de una pared", p.lock_state == 0 and p.lock_target == null)
	wall.queue_free()
	await physics_frame
	await settle()
	for i in 40: p._update_lock(1.0 / 60.0)
	verify("bloqueo se recupera cuando hay linea de vision", p.lock_state == 2 and p.lock_target == target)
	p.mag[7] = 1
	p._shoot()
	verify("bazooka dispara el cohete con objetivo fijado", game.rockets.size() == 1 and game.rockets[0]["target"] == target and p.mag[7] == 0)
	target.global_position.x += 8.0
	game._physics_process(0.1)
	verify("misil conserva seguimiento teledirigido", game.rockets.size() == 1 and game.rockets[0]["dir"].x > 0.0)
	p._start_reload()
	p._viewmodel(0.1)
	hud()
	verify("recarga de bazooka no tapa la mira", p.reload_t > 0.0 and not p.vm.visible and game.hud.rocket_scope.visible)
	Input.action_release("aim")
	p._weapon_input()
	p.reload_t = 0.0
	p._viewmodel(1.0)
	hud()
	verify("soltar mira restaura arma y limpia bloqueo", p.vm.visible and not game.hud.rocket_scope.visible and p.lock_state == 0 and p.lock_target == null)
	p.give_weapon(6)
	p.select_weapon(6)
	Input.action_press("aim")
	for i in 60: p._weapon_input()
	p._viewmodel(1.0)
	hud()
	verify("sniper conserva su mira y zoom", game.hud.scope.visible and not p.vm.visible and absf(p.cam.fov - 18.0) < 0.01)
	Input.action_release("aim")
	p.holster_weapon()
	hud()
	verify("guardar arma apuntando quita mira y restaura FOV", not game.hud.scope.visible and not game.hud.rocket_scope.visible and not p.vm.visible and is_equal_approx(p.cam.fov, float(game.Settings.data["fov"])))
	for rocket in game.rockets: rocket["node"].queue_free()
	game.rockets.clear()
	target.queue_free()
	await settle()

	verify("radio tiene tecla G y cruceta abajo", has_key("radio_toggle", KEY_G) and has_pad("radio_toggle", JOY_BUTTON_DPAD_DOWN))
	verify("guardar arma tiene 0 y cruceta abajo", has_key("holster", KEY_0) and has_pad("holster", JOY_BUTTON_DPAD_DOWN))
	var parked = make_car(Vector3(15, 300, 0))
	p._enter_car(parked)
	await settle()
	hud()
	verify("coche estacionado entra con radio apagada", not game.radio_on and not parked.get_meta("radio_enabled"))
	verify("boton de radio visible con estado apagado", game.hud.radio_button.visible and game.hud.radio_button.text.contains("APAGADA"))
	var font = game.hud.radio_button.get_theme_font("font")
	verify("texto del boton cabe con teclado y mando", font.get_string_size("D-PAD ↓ · RADIO: ENCENDIDA", HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x < game.hud.radio_button.size.x - 12)
	verify("ayuda con nuevos controles cabe en pantalla", game.hud.help_panel.position.y + game.hud.help_panel.needed_size().y <= 720.0)
	game.hud.radio_button.pressed.emit()
	hud()
	verify("boton enciende radio del coche actual", game.radio_on and parked.get_meta("radio_enabled") and game.hud.radio_button.text.contains("ENCENDIDA"))
	game._update_music(1.0)
	verify("radio encendida reproduce musica", game.radio_player.playing and game.radio_level > 0.0)
	p._exit_car()
	game._update_music(1.0)
	verify("al bajar se detiene radio sin borrar estado del coche", not game.radio_on and not game.radio_player.playing and parked.get_meta("radio_enabled"))
	p._enter_car(parked)
	verify("al volver recuerda radio encendida", game.radio_on)
	paused = true
	game.toggle_radio()
	verify("pausa no cambia radio por entrada accidental", game.radio_on and parked.get_meta("radio_enabled"))
	paused = false
	p.cutscene = true
	game.toggle_radio()
	verify("cinematica no permite cambiar la radio", game.radio_on)
	p.cutscene = false
	Input.action_press("radio_toggle")
	p._physics_process(1.0 / 60.0)
	Input.action_release("radio_toggle")
	await settle()
	verify("tecla de radio apaga durante conduccion", not game.radio_on and not parked.get_meta("radio_enabled"))
	game._update_music(1.0)
	game.next_station(1)
	verify("cambiar emisora apagada no la enciende", not game.radio_on and not game.radio_player.playing)
	p._exit_car()
	p._enter_car(parked)
	verify("radio apagada se conserva al volver a entrar", not game.radio_on)
	p._exit_car()
	hud()
	verify("boton se oculta al salir del vehiculo", not game.hud.radio_button.visible)
	game.toggle_radio()
	verify("radio no se enciende caminando", not game.radio_on)
	var traffic = make_car(Vector3(30, 300, 0))
	traffic.start_ai(Vector2i(2, 2), Vector2i(1, 0), 0.5)
	traffic.global_position = Vector3(30, 300, 0)
	p._enter_car(traffic)
	verify("coche robado del trafico tiene radio encendida", game.radio_on and traffic.get_meta("radio_enabled") and not traffic.ai and traffic.driven)
	for npc in get_nodes_in_group("npc"): npc.set_physics_process(false)
	game.toggle_radio()
	p._exit_car()
	p._enter_car(traffic)
	verify("coche robado recuerda apagado manual", not game.radio_on and not traffic.get_meta("radio_enabled"))
	p._exit_car()
	var helicopter = get_nodes_in_group("car").filter(func(c): return c.get("is_heli") == true)[0]
	p._enter_car(helicopter)
	verify("helicoptero tambien empieza con radio apagada", not game.radio_on)
	game.toggle_radio()
	verify("radio se puede encender en helicoptero", game.radio_on and helicopter.get_meta("radio_enabled"))
	p._exit_car()
	p.select_weapon(0)
	Input.action_press("holster")
	p._physics_process(1.0 / 60.0)
	Input.action_release("holster")
	verify("atajo manos libres funciona sin activar radio", not p.weapon_equipped and not game.radio_on)
	game.Settings.data["radio"] = false
	p._enter_car(parked)
	game.toggle_radio()
	game._update_music(1.0)
	verify("opcion global de radio sigue respetandose", not game.radio_on and not game.radio_player.playing)
	p._exit_car()
	game.Settings.data["radio"] = true

	# Descargar un coche utilizado debe conservar el interruptor al reconstruirlo.
	game.population.register_car(traffic)
	var record = game.population.records.filter(func(r): return r["id"] == traffic.get_meta("population_id"))[0]
	p.global_position = Vector3(550, 0.3, 550)
	game.cam_pos = p.global_position
	game.population.update(0.0, true)
	await settle()
	verify("coche lejano conserva apagado en registro ligero", not is_instance_valid(traffic) and record["state"].get("radio_enabled", true) == false)
	p.global_position = Vector3(40, 300, 12)
	game.cam_pos = p.global_position
	for i in 40:
		game.population.update(0.0, true)
		await process_frame
	var restored = game.population._live(record)
	verify("coche reaparece con su interruptor conservado", is_instance_valid(restored) and restored.get_meta("radio_enabled", true) == false)
	if is_instance_valid(restored):
		restored.set_physics_process(false)
		p._enter_car(restored)
		verify("volver tras descarga no reactiva radio apagada", not game.radio_on)
		p._exit_car()
	p.select_weapon(0)
	p.respawn(Vector3(0, 300, 0))
	hud()
	verify("reaparecer tras muerte tambien deja manos libres", not p.weapon_equipped and not p.vm.visible and not p.tp_gun.visible)
	verify("reaparecer conserva armas y orden", p.weapon_order == [0, 5, 7, 6] and p.owned[7])
	print("RESULTADO_ARMAS_RADIO ", JSON.stringify({"comprobaciones": checks, "fallos": failures}))
	if had_save:
		var restore = FileAccess.open(game.Settings.SAVE_PATH, FileAccess.WRITE)
		restore.store_buffer(save_backup)
		restore.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(game.Settings.SAVE_PATH))
	for action in ["aim", "wheel", "radio_toggle", "holster"]: Input.action_release(action)
	paused = false
	for node in game.find_children("*", "AudioStreamPlayer", true, false) + game.find_children("*", "AudioStreamPlayer3D", true, false):
		node.stop()
		node.stream = null
	await create_timer(0.2).timeout
	game.queue_free()
	await settle()
	quit(0 if failures.is_empty() else 1)
