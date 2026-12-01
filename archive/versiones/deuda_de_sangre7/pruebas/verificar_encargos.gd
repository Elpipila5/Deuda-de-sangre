extends SceneTree
## Prueba de integración sin modificar partidas: godot --headless --path . --script res://pruebas/verificar_encargos.gd
const Loc=preload("res://misiones/locaciones.gd")
const Data=preload("res://misiones/encargos.gd")
var game
var m
var passed:int=0
var failed:int=0
func _initialize():
	call_deferred("run")
func check(condition:bool,label:String):
	if condition:
		passed+=1
		print("PASS "+label)
	else:
		failed+=1
		push_error("FAIL "+label)
func frames(n:int=2):
	for i in n:
		await physics_frame
		await process_frame
func run():
	var settings=load("res://settings.gd")
	settings.data["peds"]=22
	settings.data["traffic"]=0
	settings.data["textures"]=0
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	while game.misiones==null:await process_frame
	await frames(3)
	game.menu.state="play"
	game.menu.root.hide()
	game._start_game()
	game.player.invulnerable=true
	m=game.misiones
	# Los NPC de ambiente quedan quietos para que no alteren las pruebas reproducibles.
	for npc in get_nodes_in_group("npc"):npc.set_physics_process(false)
	for car in get_nodes_in_group("car"):car.set_physics_process(false)
	game.set_process(false)
	game.set_physics_process(false)
	game.player.set_physics_process(false)
	m.set_process(false)
	check(not ResourceLoader.exists("res://mission_manager.gd"),"Campaña anterior retirada")
	check(m.contacts.size()==3,"Tres contactos recuperados")
	for id in Data.ORDER:
		for index in 3:
			await geometry(id,index)
	# Las seis cinemáticas conservan cámara, pausa y progreso.
	for id in Data.ORDER:
		for closing in [false,true]:
			var old_pos:Transform3D=game.player.cam.global_transform
			var old_money:int=game.money
			m._start_cinematic(id,closing,true)
			await process_frame
			check(paused and m.director.active,"Cinemática "+id+str(closing))
			m.director.input_ready_at=0
			m.director.skip()
			check(not paused and game.player.cam.global_transform==old_pos and game.player.active,"Restauración de cámara y controles "+id+str(closing))
			check(game.money==old_money and m.active_id.is_empty(),"Ensayo sin recompensas ni aceptación "+id+str(closing))
	m.input_locked=false
	# Zen: no recoger antes de derrotar guardias; muertes y ubicación persistentes.
	m._accept("zen")
	freeze_guards()
	check(m._living_guards()==4,"Zen tiene cuatro guardias")
	m.open_journal()
	check(paused and game.menu.state=="missions","Diario pausa el mundo")
	m.close_journal()
	check(not paused and game.menu.state=="play","Diario restaura el mundo")
	m.input_locked=false
	game.player.global_position=m.receiver.global_position+Vector3(0,0,-2)
	await frames()
	m.try_interact()
	check(m.phase=="objetivo","Paquetes protegidos hasta eliminar guardias")
	m.guards[0].take_damage(500,game.player.global_position,true)
	m.guards[1].take_damage(500,game.player.global_position,true)
	var config:=ConfigFile.new()
	config.set_value("misiones","datos",m.serialize())
	var decoded:=ConfigFile.new()
	check(decoded.parse(config.encode_to_text())==OK,"Estado de misión se puede escribir y leer como ConfigFile")
	var saved:Dictionary=decoded.get_value("misiones","datos")
	var site:int=m.site_index
	m.restore(saved)
	freeze_guards()
	await frames()
	check(m.site_index==site and m._living_guards()==2,"Guardado: ubicación y bajas de Zen")
	for guard in m.guards:
		if is_instance_valid(guard):guard.take_damage(500,game.player.global_position,true)
	game.player.global_position=m.receiver.global_position+Vector3(0,0,-2)
	await frames()
	m.input_locked=false
	m.try_interact()
	check(m.phase=="volver" and not is_instance_valid(m.receiver),"Zen: recuperación y regreso")
	m.restore(m.serialize())
	await frames()
	check(m.phase=="volver" and m._living_guards()==0,"Zen: regreso conserva paquetes al cargar")
	await finish("zen")
	m._accept("zen")
	freeze_guards()
	check(m.site_index!=site,"Repetición de Zen cambia el lugar")
	m.fail("Prueba de abandono")
	await frames()
	check(m.active_id.is_empty() and m.guards.is_empty(),"Abandono limpia objetivos y enemigos")
	# Carnicero: matar sólo al objetivo no basta y el cadáver puede desaparecer.
	m._accept("carnicero")
	freeze_guards()
	check(m._living_guards()==5,"Carnicero tiene cinco escoltas")
	m.target.take_damage(500,game.player.global_position,true)
	check(m.target_down and m.phase=="objetivo","Carnicero exige eliminar los escoltas")
	m.target.queue_free()
	await frames()
	m._update_objective()
	check(m.active_id=="carnicero","La desaparición del cadáver no pierde el objetivo")
	saved=m.serialize()
	m.restore(saved)
	freeze_guards()
	await frames()
	check(m.target_down and not is_instance_valid(m.target),"Objetivo muerto no reaparece al cargar")
	for guard in m.guards:
		if is_instance_valid(guard):guard.take_damage(500,game.player.global_position,true)
	check(m.phase=="volver","Carnicero: objetivo y cinco escoltas eliminados")
	await finish("carnicero")
	# Llaves: entrar en residencia, recoger llave, sacar coche, entrega y guardado.
	m._accept("llaves")
	freeze_guards()
	check(is_instance_valid(m.key_pickup) and m.mission_car.no_enter,"Coche cerrado hasta recoger las llaves interiores")
	game.player._enter_car(m.mission_car)
	check(game.player.in_car==null,"La cerradura impide entrar sin llave")
	game.player.global_position=m.key_pickup.global_position+Vector3(0,-0.86,-2.4)
	await frames()
	m.input_locked=false
	m.try_interact()
	check(m.has_keys and not m.mission_car.no_enter,"Recoger llaves dentro de mansión con E")
	game.player._enter_car(m.mission_car)
	m._update_objective()
	check(m.phase=="conducir","Sólo el carro de misión avanza a conducir")
	saved=m.serialize()
	game.player._exit_car()
	m.restore(saved)
	freeze_guards()
	await frames()
	check(m.has_keys and m.phase=="conducir" and is_instance_valid(m.mission_car),"Guardar/cargar auto y llaves")
	game.player._enter_car(m.mission_car)
	m.mission_car.position=Data.DEFINITIONS["llaves"]["entrega"]
	m.mission_car.speed=5
	m._update_objective()
	check(m.phase=="conducir","Entrega exige detenerse")
	m.mission_car.speed=0
	m._update_objective()
	check(m.phase=="volver","Carro correcto y detenido habilita cierre")
	game.player._exit_car()
	await finish("llaves")
	# Repetición, guardado de historial y recuperación tras fracaso.
	for id in Data.ORDER:
		var last:int=int(m.last_sites[id])
		m._accept(id)
		freeze_guards()
		check(m.site_index!=last and m.active_id==id,"Encargo completado se repite: "+id)
		m.fail("Prueba de muerte")
		await frames()
	m.restore(m.serialize())
	check(m._total_completions()==3 and m.completed.size()==3,"Historial de pagos y repeticiones persistente")
	m.restore({"version":1,"completadas":["zen"],"activa":"llaves","fase":"objetivo"})
	check(m.completed.has("zen") and m.active_id.is_empty(),"Partidas antiguas: logros conservados sin objetivos obsoletos")
	print("RESULTADO: %d comprobaciones correctas; %d fallos"%[passed,failed])
	game.queue_free()
	await frames(3)
	quit(0 if failed==0 else 1)
func freeze_guards():
	for guard in m.guards:
		if is_instance_valid(guard):guard.set_physics_process(false)
	if is_instance_valid(m.target):m.target.set_physics_process(false)
	if is_instance_valid(m.mission_car):m.mission_car.set_physics_process(false)
func finish(id:String):
	var before:int=game.money
	m._start_cinematic(id,true,false)
	await process_frame
	m.director.input_ready_at=0
	m.director.skip()
	check(m.active_id.is_empty() and game.money==before+int(Data.DEFINITIONS[id]["recompensa"]),"Cierre y recompensa: "+id)
	m._cinematic_finished(false)
	check(game.money==before+int(Data.DEFINITIONS[id]["recompensa"]),"No hay pago duplicado: "+id)
	m.input_locked=false
	await frames()
func geometry(id:String,index:int):
	var pos:Vector3=Loc.objective(id,index)
	check(pos.distance_to(Data.DEFINITIONS[id]["contacto"])>350,"Destino lejano: "+id+str(index))
	var route:Array=[Vector3(0,0,-43),Vector3(0,0,-7),Vector3(0,0,10)]
	if id=="llaves":route=[Vector3(0,0,-43),Vector3(0,0,-7),Vector3(-10,0,-7),Vector3(-10,0,11)]
	check(clear_route(id,index,route,Vector3(0.65,1.7,0.65)),"Acceso a pie libre: "+id+str(index))
	if id=="llaves":
		var car_route:Array=[Vector3(18,0,10),Vector3(18,0,-22),Vector3(0,0,-22),Vector3(0,0,-44)]
		check(clear_route(id,index,car_route,Vector3(2.3,1.35,4.9)),"Salida de cochera transitable: "+str(index))
	var saved:Dictionary={"version":2,"activa":id,"fase":"objetivo","ubicacion":index}
	m.restore(saved)
	freeze_guards()
	await frames()
	check(m.active_id==id and m._living_guards()==(5 if id=="carnicero" else 4),"Objetivos y guardias válidos: "+id+str(index))
	var patrol_clear:bool=true
	var basis:=Basis(Vector3.UP,float(Loc.get_site(id,index)["giro"]))
	var center:Vector3=Loc.get_site(id,index)["centro"]
	for points in Loc.guard_posts(id,index):
		var patrol_route:Array=[]
		for point in points:patrol_route.append(basis.inverse()*(point-center))
		patrol_clear=patrol_clear and clear_route(id,index,patrol_route,Vector3(0.7,1.7,0.7))
	check(patrol_clear,"Patrullas sin obstáculos: "+id+str(index))
	# Verificar fuego real y protección de paredes utilizando el guardia del acceso.
	var g=m.guards[0]
	game.player.invulnerable=false
	game.player.health=100
	game.player.global_position=g.post+Vector3(0,0,4)
	for attempt in 30:
		g.shoot_cd=0
		g._cop(0.016,game.player)
		if game.player.health<100:break
	check(game.player.health<100,"Guardias infligen daño: "+id+str(index))
	game.player.health=100
	game.player.global_position=Loc.point(id,index,Vector3(-42,0.08,-19))
	for attempt in 10:
		g.shoot_cd=0
		g._cop(0.016,game.player)
	check(game.player.health==100,"Los muros bloquean los tiros: "+id+str(index))
	game.player.invulnerable=true
	game.player.health=100
	m.fail("Cambiar recinto de prueba")
	await frames()
func clear_route(id:String,index:int,route:Array,size:Vector3)->bool:
	var shape:=BoxShape3D.new()
	shape.size=size
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=shape
	query.collision_mask=1
	var basis:=Basis(Vector3.UP,float(Loc.get_site(id,index)["giro"]))
	for i in range(1,route.size()):
		var a:Vector3=route[i-1]
		var b:Vector3=route[i]
		for t in range(int(a.distance_to(b)*2)+1):
			var point:Vector3=Loc.point(id,index,a.lerp(b,minf(float(t)/maxf(a.distance_to(b)*2,1),1)))
			query.transform=Transform3D(basis,point+Vector3.UP*(size.y/2+0.12))
			var hits:Array=game.get_world_3d().direct_space_state.intersect_shape(query,1)
			if not hits.is_empty():
				print("OBSTACULO ",id,index," ",point," ",hits[0]["collider"].get_path())
				return false
	return true
