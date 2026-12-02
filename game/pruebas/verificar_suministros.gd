extends SceneTree
var game
var p
var m
var checks = 0
var failures: Array[String] = []
func _init(): call_deferred("run")
func verify(label: String, valid: bool):
	checks += 1
	if not valid: failures.append(label)
	print("SUMINISTROS ","OK " if valid else "FALLO ",label)
func settle():
	for i in 3: await process_frame
func unlock():
	m.input_locked = false
	m.unlock_at = 0
func freeze():
	for node in get_nodes_in_group("npc")+get_nodes_in_group("car"): node.set_physics_process(false)
	p.set_physics_process(false)
func move_to(pos: Vector3):
	if p.in_car != null: p._exit_car()
	p.global_position = pos
	p.velocity = Vector3.ZERO
	unlock()
	await physics_frame
	await settle()
func bounds(node: Node3D) -> AABB:
	var first = true
	var box = AABB()
	for mesh in node.find_children("*","MeshInstance3D",true,false):
		if not mesh.is_visible_in_tree(): continue
		var bb = node.global_transform.affine_inverse()*mesh.global_transform*mesh.mesh.get_aabb()
		box = bb if first else box.merge(bb)
		first = false
	return box
func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 14: await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	game.menu.state = "play"
	game.menu.root.hide()
	game._start_game()
	p = game.player
	m = game.misiones
	m.set_process(false)
	freeze()
	unlock()
	var caps = [160,120,200,240,240,96,60,20]
	for i in 8:
		p.give_weapon(i)
		verify("capacidad de arma "+str(i),p.ammo_capacity(i) == caps[i])
		p.res[i] = caps[i]-1
		verify("caja respeta ultimo espacio "+str(i),p.add_ammo_to(i,1000) == 1 and p.res[i] == caps[i])
		verify("reserva llena rechaza mas balas "+str(i),p.add_ammo_to(i,10) == 0)
		p.mag[i] = 0
		p.cur = i
		p._finish_reload()
		verify("recargar transfiere balas reales "+str(i),p.mag[i] == p.WEAPONS[i]["mag"] and p.res[i] == caps[i]-p.WEAPONS[i]["mag"])
	p.owned[4] = false
	p.res[4] = 0
	verify("recogidas no regalan municion de armas sin comprar",p.add_ammo_to(4,100) == 0 and p.res[4] == 0)
	p.owned[4] = true
	for i in 8: p.res[i] = 99999; p.mag[i] = 99999
	p.clamp_ammo()
	verify("normalizacion de inventario antiguo aplica todos los limites",p.res == caps and p.mag[7] == 1 and p.mag[0] == 8)
	var pickup_counts = {"health":0,"armor":0,"ammo":0}
	for node in game.pickups:
		var kind = str(node.get_meta("type"))
		if pickup_counts.has(kind): pickup_counts[kind] += 1
	verify("se eliminaron los cuadros de vida del mapa",pickup_counts["health"] == 0 and game.spawn_pickup("health",Vector3.ZERO) == null)
	verify("solo seis chalecos y ocho cajas gratuitos",pickup_counts["armor"] == 6 and pickup_counts["ammo"] == 8)
	var ammo = game.pickups.filter(func(n): return n.get_meta("type") == "ammo")[0]
	game.collect(ammo)
	verify("caja llena no se consume sin recibir balas",ammo.visible and ammo.is_in_group("pickup"))
	p.res[2] = 195
	game.collect(ammo)
	verify("caja rellena hasta el limite y se oculta",p.res[2] == 200 and not ammo.visible)
	for kind in ["armor","ammo","health","cash"]:
		var a = game.SupplyModels.make(kind,0.72)
		var b = game.SupplyModels.make(kind,0.72)
		verify("modelo real fusionado y compartido "+kind,a.mesh is ArrayMesh and a.mesh == b.mesh and a.mesh.get_surface_count() <= 3 and a.mesh.get_aabb().size.length() > 0.5)
		a.free(); b.free()
	var cash = game.spawn_pickup("cash",p.global_position,37)
	var money = game.money
	game.collect(cash)
	verify("modelo de dinero conserva su recompensa",game.money == money+37 and cash.is_queued_for_deletion())
	var shop = game.shop_ui
	shop.open()
	game.money = 500
	p.armor = 20.0
	var slots = p.weapon_order.duplicate()
	shop.sel = 8
	shop._update_preview()
	verify("armeria ofrece nueve opciones y vista de chaleco",shop.item_count() == 9 and shop.pivot.get_children().any(func(n): return n.name == "Modelo_armor"))
	shop.buy()
	verify("compra de chaleco cuesta 80 y completa escudo",p.armor == 100.0 and game.money == 420 and p.weapon_order == slots)
	shop.buy()
	verify("chaleco completo no cobra de nuevo",game.money == 420)
	p.armor = 0.0
	game.money = 79
	shop.buy()
	verify("chaleco sin dinero no cobra ni cambia escudo",p.armor == 0.0 and game.money == 79)
	game.money = 500
	for i in 8:
		shop.sel = i
		p.res[i] = caps[i]-1
		var cost = shop.ammo_cost()
		money = game.money
		shop.buy_ammo()
		verify("compra parcial cobra solo lo recibido "+str(i),p.res[i] == caps[i] and game.money == money-cost and cost > 0 and cost <= shop.CATALOG[i]["ammo_price"])
		money = game.money
		shop.buy_ammo()
		verify("reserva llena no cobra en tienda "+str(i),game.money == money)
	shop.sel = 7
	var down = InputEventJoypadButton.new()
	down.button_index = JOY_BUTTON_DPAD_DOWN
	down.pressed = true
	shop._input(down)
	verify("cruceta alcanza la opcion del chaleco",shop.sel == 12)
	shop.close()
	verify("expendedoras repartidas por la ciudad y armeria",game.vending.machines.size() == 33)
	var accessible = 0
	for machine in game.vending.machines:
		var point = machine.global_position+machine.global_basis.z*1.7
		if game.vending.reachable(machine,point): accessible += 1
	verify("33 frentes de expendedoras accesibles sin paredes",accessible == 33)
	var machine = game.vending.machines[0]
	await move_to(machine.global_position+machine.global_basis.z*1.7)
	p.near_vending = game.vending.nearest(p.global_position)
	p.near_car = null
	p.near_shop = null
	p.near_save = null
	p._update_interact_kind()
	verify("proximidad asigna interaccion con expendedora",p.near_vending == machine and p.interact_kind == "vending")
	p.health = 23.0
	game.money = 100
	p._interact()
	verify("F o Y compra 50 de vida por 15",p.health == 73.0 and game.money == 85)
	game.vending.last_buy_ms = -1000
	p._interact()
	verify("vida no supera 100 al comprar",p.health == 100.0 and game.money == 70)
	verify("vida llena no consume dinero",not game.vending.buy(machine) and game.money == 70)
	p.health = 10.0
	game.money = 14
	verify("compra sin fondos conserva vida y dinero",not game.vending.buy(machine) and p.health == 10.0 and game.money == 14)
	game.money = 100
	await move_to(machine.global_position-machine.global_basis.z*1.7)
	verify("no se compra a traves de la espalda de la maquina",not game.vending.buy(machine) and game.money == 100)
	await move_to(Vector3(0,0.3,16))
	verify("no se compra a distancia",not game.vending.buy(machine))
	# Guardado real con reservas antiguas fuera del nuevo rango.
	var config = ConfigFile.new()
	config.set_value("s","pos",p.global_position)
	config.set_value("s","owned",[true,true,true,true,true,true,true,true])
	config.set_value("s","mag",[999,999,999,999,999,999,999,999])
	config.set_value("s","res",[999,999,999,999,999,999,999,999])
	config.save(game.Settings.SAVE_PATH)
	game._apply_save()
	freeze()
	unlock()
	verify("cargar partidas antiguas respeta limites",p.res == caps and p.mag[7] == 1 and not p.weapon_equipped)
	m._accept("zen","ultimo_envio")
	freeze()
	await settle()
	var truck = m.extra.cargo_car
	verify("Zen usa camion militar aportado con seis ruedas",truck.is_cargo_truck and truck.wheel_nodes.size() == 6 and truck.has_node("CamionMilitarVisual"))
	verify("camion tiene escala y colision adecuadas",is_equal_approx(bounds(truck).size.z,5.8) and truck.get_child(0).shape.size.z >= 5.8)
	truck.no_enter = false
	p._enter_car(truck)
	truck.speed = 8.0
	var wheel_rotation = truck.wheel_nodes[0].rotation.x
	truck._spin_wheels(0.1)
	verify("ruedas del camion giran sin perder ejes",truck.wheel_pivots.size() == 6 and not is_equal_approx(wheel_rotation,truck.wheel_nodes[0].rotation.x))
	verify("faros del camion alineados con el frente",truck.lights.size() == 2 and truck.lights[0].position.z < -2.9)
	var initial_speed = truck.speed
	Input.action_press("veh_accel",0.6)
	truck._drive(0.1)
	Input.action_release("veh_accel")
	verify("camion responde al acelerador analogico",truck.speed > initial_speed)
	p._exit_car()
	verify("camion no se elimina con el trafico distante",truck.is_in_group("mission_critical") and not truck.has_meta("population_id"))
	truck.health = 125.0
	truck.set_meta("radio_enabled",true)
	var saved = m.serialize()
	m.restore(saved)
	freeze()
	unlock()
	await settle()
	verify("guardar conserva salud superior a 100 y radio del camion",m.extra.cargo_car.health == 125.0 and m.extra.cargo_car.get_meta("radio_enabled"))
	m.fail("Fin de prueba de camion")
	var tank_a = game.TankScript.new()
	var tank_b = game.TankScript.new()
	for tank in [tank_a,tank_b]:
		tank.setup(game)
		game.add_child(tank)
		tank.global_position = Vector3(520,1.0,520)
		tank.set_physics_process(false)
	verify("tanque detallado conserva torreta y boca de fuego",tank_a.has_node("BlindajeYOrugas") and tank_a.turret.has_node("TorretaDetallada") and is_instance_valid(tank_a.muzzle))
	verify("tanques comparten malla y tienen materiales de daño propios",tank_a.get_node("BlindajeYOrugas").mesh == tank_b.get_node("BlindajeYOrugas").mesh and tank_a.mats[0] != tank_b.mats[0])
	tank_a.take_damage(100.0,Vector3.ZERO,true,false)
	verify("blindaje del tanque conserva resistencia a balas",is_equal_approx(tank_a.health,594.0))
	money = game.money
	tank_a.take_damage(1000.0,Vector3.ZERO,true,true)
	verify("explosivos destruyen tanque y conservan recompensa",tank_a.dead and game.money == money+750)
	verify("daño visual no oscurece el otro tanque",tank_b.mats[0].albedo_color != tank_a.mats[0].albedo_color)
	game.hud._process(0.0)
	verify("HUD muestra vida escudo y limite de reserva",game.hud.lbl_hp_value.text == str(int(ceil(p.health))) and game.hud.lbl_ar_value.text == str(int(ceil(p.armor))))
	print("RESULTADO_SUMINISTROS ",JSON.stringify({"comprobaciones":checks,"fallos":failures,"reservas":caps,"expendedoras":game.vending.machines.size(),"frentes_accesibles":accessible,"pickups":pickup_counts}))
	paused = false
	for node in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):
		node.stop()
		node.stream = null
	await create_timer(0.2).timeout
	game.queue_free()
	await settle()
	quit(0 if failures.is_empty() else 1)
