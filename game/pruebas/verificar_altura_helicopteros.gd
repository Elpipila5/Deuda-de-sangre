extends SceneTree
## Vuela con la IA real sobre el mapa y comprueba el cruce de un edificio físico.
var game
var player
var own_heli
var enemy
var checks = 0
var failures: Array[String] = []
var samples: Array = []

func _init(): call_deferred("run")

func verify(label: String, valid: bool):
	checks += 1
	if not valid: failures.append(label)
	print("ALTURA ", "OK " if valid else "FALLO ", label)

func set_flight(height: float, x := 475.0, z := 475.0):
	player.in_car = own_heli
	own_heli.global_position = Vector3(x, height, z)
	player.global_position = own_heli.global_transform * own_heli.seat

func fly(seconds: float) -> Dictionary:
	var highest = enemy.global_position.y
	var biggest_step = 0.0
	for i in int(seconds * 60.0):
		var before = enemy.global_position
		enemy._physics_process(1.0 / 60.0)
		highest = maxf(highest, enemy.global_position.y)
		biggest_step = maxf(biggest_step, enemy.global_position.distance_to(before))
	return {"highest": highest, "biggest_step": biggest_step}

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 12: await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	game.misiones.set_process(false)
	player = game.player
	player.set_physics_process(false)
	player.dead = false
	player.health = 100000.0
	for node in get_nodes_in_group("npc") + get_nodes_in_group("car"):
		node.set_physics_process(false)
	own_heli = game.spawn_heli("player")
	own_heli.set_physics_process(false)
	set_flight(140.0)
	# Ejecuta la entrada real de refuerzos: antes aparecía 90 m sobre el jugador.
	game.menu.state = "play"
	game.heat = 3.5
	game.heli_timer = 0.0
	game._process(0.0)
	var incoming = get_nodes_in_group("police_heli")
	verify("el juego genera el refuerzo policial", incoming.size() == 1)
	enemy = incoming[0]
	enemy.set_physics_process(false)
	game.heat = 0.0
	verify("el refuerzo entra bajo el techo de 150 m", enemy.global_position.y <= 150.0)
	verify("entrada sin 90 m de ventaja sobre tu helicoptero", enemy.global_position.y <= own_heli.global_position.y + 6.01)
	for height in [60.0, 100.0, 140.0, 160.0]:
		set_flight(height)
		enemy.start_police(Vector3(340.0, height + 90.0, 475.0))
		var stats = fly(25.0)
		var expected = minf(height + 6.0, 150.0)
		verify("combate cercano a tu altura a %s m" % height, absf(enemy.global_position.y - expected) < 0.7)
		verify("persecucion respeta techo a %s m" % height, stats.highest <= 150.01)
		verify("vuelo continuo sin teletransporte a %s m" % height, stats.biggest_step <= 40.0 / 60.0 + 0.001)
		samples.append({"altura_jugador": height, "altura_enemigo": enemy.global_position.y, "pico": stats.highest})
	set_flight(60.0)
	var descent = fly(15.0)
	verify("al bajar el jugador el enemigo tambien desciende", absf(enemy.global_position.y - 66.0) < 0.7)
	verify("descenso suave sin salto de posicion", descent.biggest_step <= 40.0 / 60.0 + 0.001)
	var peak = 0.0
	for height in [120.0, 80.0, 120.0, 80.0, 120.0, 80.0]:
		set_flight(height)
		peak = maxf(peak, fly(12.0).highest)
	verify("ascensos repetidos no acumulan altura extra", peak <= 126.01 and absf(enemy.global_position.y - 86.0) < 0.7)
	player.in_car = null
	player.global_position = Vector3(475.0, 0.0, 475.0)
	enemy.start_police(Vector3(440.0, 900.0, 475.0))
	fly(20.0)
	verify("persecucion a pie baja en zonas despejadas", enemy.global_position.y < 55.0)
	# Un tejado real a 95 m obliga a anticipar la subida antes de cruzar la fachada.
	var building = StaticBody3D.new()
	building.collision_layer = 1
	var collision = CollisionShape3D.new()
	var box = BoxShape3D.new()
	box.size = Vector3(32.0, 95.0, 40.0)
	collision.shape = box
	building.add_child(collision)
	game.add_child(building)
	building.global_position = Vector3(430.0, 47.5, 450.0)
	for i in 3: await physics_frame
	set_flight(42.0, 485.0, 450.0)
	enemy.start_police(Vector3(390.0, 80.0, 450.0))
	enemy.angle = PI
	enemy.orbit_dir = 0.0
	var start_x = enemy.global_position.x
	fly(0.25)
	verify("espera a subir antes de atravesar un edificio", enemy.global_position.x - start_x < 0.1)
	var hull = PhysicsShapeQueryParameters3D.new()
	var hull_node = enemy.find_children("*", "CollisionShape3D", false, false)[0]
	hull.shape = hull_node.shape
	hull.collision_mask = 1
	var collisions = 0
	for i in 1200:
		enemy._physics_process(1.0 / 60.0)
		hull.transform = enemy.global_transform * hull_node.transform
		if not enemy.get_world_3d().direct_space_state.intersect_shape(hull, 1).is_empty(): collisions += 1
	verify("fuselaje cruza el tejado sin entrar en la colision", collisions == 0)
	verify("se aproxima al objetivo despues de librar el tejado", enemy.global_position.x > 435.0)
	verify("sobre edificio sube solo para mantener despeje", enemy.global_position.y >= 106.5 and enemy.global_position.y < 108.0)
	samples.append({"cruce_tejado": 95.0, "altura_enemigo": enemy.global_position.y, "contactos_fisicos": collisions})
	set_flight(160.0, 0.0, 0.0)
	enemy.start_police(Vector3(160.0, 250.0, 0.0))
	var downtown = fly(30.0)
	verify("centro de la ciudad no suma hasta 140 m al jugador", downtown.highest <= 150.01 and absf(enemy.global_position.y - 150.0) < 0.7)
	enemy.start_police(Vector3(900.0, 900.0, 900.0))
	verify("refuerzos permanecen dentro de los limites del mapa", absf(enemy.global_position.x) <= 550.0 and absf(enemy.global_position.z) <= 550.0)
	verify("entrada extrema tampoco supera el techo de combate", enemy.global_position.y <= 150.0)
	var result = {"comprobaciones": checks, "fallos": failures, "motor": Engine.get_version_info().string, "muestras": samples, "metodo": "IA real en mapa 3D y consultas fisicas contra tejado"}
	var output = FileAccess.open("res://pruebas/resultado_altura_helicopteros.json", FileAccess.WRITE)
	output.store_string(JSON.stringify(result, "\t") + "\n")
	output.close()
	print("RESULTADO_ALTURA_HELICOPTEROS ", JSON.stringify(result))
	player.in_car = null
	for node in game.find_children("*", "AudioStreamPlayer", true, false) + game.find_children("*", "AudioStreamPlayer3D", true, false):
		node.stop()
		node.stream = null
	await create_timer(0.2).timeout
	game.queue_free()
	for i in 3: await process_frame
	quit(0 if failures.is_empty() else 1)
