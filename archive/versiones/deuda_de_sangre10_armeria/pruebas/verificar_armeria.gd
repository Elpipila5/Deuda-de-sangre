extends SceneTree
## Pruebas del traslado, la interfaz comercial y la alternancia del objetivo.
var game
var passed:int=0
var failed:int=0
func _initialize():call_deferred("run")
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
	while game.shop_ui==null:await process_frame
	await frames(5)
	game.menu.state="play"
	game.menu.root.hide()
	game._start_game()
	game.player.invulnerable=true
	game.set_process(false)
	game.set_physics_process(false)
	game.player.set_physics_process(false)
	for npc in get_nodes_in_group("npc"):npc.set_physics_process(false)
	for car in get_nodes_in_group("car"):car.set_physics_process(false)
	var shop=game.shop_ui
	var player=game.player
	check(game.shop_points.size()==1,"Una sola armería")
	var counter:Vector3=game.shop_points[0].global_position
	check(counter.z>game.HALF+40,"Tienda fuera de las manzanas, en la salida sur")
	check(game.nearest_shop(Vector3(14.5,0,-3.9),5)==null,"La tienda ya no está en el parque")
	check(game.markers.filter(func(marker):return marker[2]=="shop" and marker[0].distance_to(counter)<0.1).size()==1,"Mapa señala la nueva ubicación")
	check(route_clear([Vector3(40,0,280),Vector3(40,0,350)],Vector3(2.3,1.4,4.9)),"Acceso desde la ciudad libre para coches")
	check(route_clear([Vector3(40,0,350),counter],Vector3(0.65,1.7,0.65)),"Mostrador accesible a pie desde el estacionamiento")
	player.global_position=counter+Vector3(-0.5,0,0)
	await frames()
	player._physics_process(0.016)
	check(player.interact_kind=="shop","F detecta la tienda en su nueva ubicación")
	player._interact()
	check(shop.is_open and paused and not game.hud.visible,"La armería pausa el mundo y oculta el HUD mientras compras")
	await frames(4)
	var ui=shop.view
	print("LAYOUT ",ui.size," MIN ",ui.get_combined_minimum_size()," GLOBAL ",ui.get_global_rect()," VIEWPORT ",root.get_visible_rect())
	check(ui.rows.size()==8 and ui.buy_button!=null and ui.ammo_button!=null,"Catálogo nativo de ocho armas y acciones separadas")
	check(ui.get_global_rect().position.x>=0 and ui.get_global_rect().end.x<=root.get_visible_rect().size.x+1 and ui.get_global_rect().position.y>=0 and ui.get_global_rect().end.y<=root.get_visible_rect().size.y+1,"Panel completo dentro de la pantalla")
	check(not ui.buy_button.get_global_rect().intersects(ui.ammo_button.get_global_rect()),"Botones de compra y munición no se superponen")
	var initial_size:Vector2i=root.size
	for dimensions in [Vector2i(960,600),Vector2i(1920,1080)]:
		root.size=dimensions
		await frames(4)
		var bounds:Rect2=ui.get_global_rect()
		var screen:Rect2=root.get_visible_rect()
		check(bounds.position.x>=0 and bounds.position.y>=0 and bounds.end.x<=screen.size.x+1 and bounds.end.y<=screen.size.y+1,"Interfaz se adapta sin salir de pantalla: "+str(dimensions))
	root.size=initial_size
	await frames(3)
	check(ui.buy_button.disabled and ui.ownership.text=="EQUIPADA","Arma actual identificada sin volver a cobrar")
	var down:=InputEventKey.new()
	down.keycode=KEY_DOWN
	down.physical_keycode=KEY_DOWN
	down.pressed=true
	shop._input(down)
	check(shop.sel==1,"Navegación de catálogo con teclado")
	ui.rows[2].pressed.emit()
	await frames()
	check(shop.sel==2 and shop.shown_preview==2,"Elegir una fila actualiza el modelo 3D")
	game.money=10
	ui.refresh()
	shop.buy()
	check(not player.owned[2] and game.money==10 and ui.buy_button.disabled,"Saldo insuficiente no permite comprar ni descontar")
	game.money=5000
	shop.buy()
	check(player.owned[2] and player.cur==2 and game.money==3500,"Compra conserva precio y equipa el arma")
	shop.buy()
	check(game.money==3500,"El arma adquirida no se cobra dos veces")
	ui.rows[0].pressed.emit()
	shop.buy()
	check(player.cur==0 and game.money==3500,"Equipar un arma propia es gratuito")
	ui.rows[2].pressed.emit()
	player.res[2]=0
	shop.buy_ammo()
	check(player.res[2]==96 and game.money==3410,"Paquete de munición conserva cantidad y precio")
	player.res[2]=int(player.WEAPONS[2]["res"])*shop.AMMO_CAP_MULT-2
	shop.buy_ammo()
	check(player.res[2]==576 and "+2 munición" in shop.toast,"Recarga parcial respeta el máximo y muestra la cantidad real")
	var before:int=game.money
	shop.buy_ammo()
	check(game.money==before and ui.ammo_button.disabled,"Reserva completa no permite compras adicionales")
	for index in 8:
		ui.rows[index].pressed.emit()
		await frames()
		check(shop.shown_preview==index and shop.pivot.get_child_count()==1,"Vista previa válida: "+str(player.WEAPONS[index]["name"]))
	shop.close()
	check(not paused and not shop.is_open and game.hud.visible,"Cerrar devuelve el juego y el HUD a su estado normal")
	var m=game.misiones
	m.restore({})
	var expected=["npc gangsta woman.glb","nuevos/rival_hombre.glb","npc gangsta woman.glb"]
	for model in expected:
		m._accept("carnicero")
		for guard in m.guards:
			if is_instance_valid(guard):guard.set_physics_process(false)
		m.target.set_physics_process(false)
		check(m.target.model_visual.model_node.scene_file_path=="res://characters/"+model,"Alternancia del objetivo: "+model)
		var saved:Dictionary=m.serialize()
		var health:float=m.target.health
		m.restore(saved)
		await frames()
		check(m.target.model_visual.model_node.scene_file_path=="res://characters/"+model and m.target.health==health,"Guardar y cargar mantiene modelo y salud del objetivo")
		m.fail("Limpiar repetición de prueba")
		await frames()
	var history:Dictionary=m.serialize()
	m.restore(history)
	m._accept("carnicero")
	check(m.target.model_visual.model_node.scene_file_path=="res://characters/nuevos/rival_hombre.glb","Alternancia continúa después de guardar entre encargos")
	m.fail("Terminar pruebas")
	m.restore({"version":2,"activa":"carnicero","fase":"objetivo","ubicacion":0})
	check(m.active_id=="carnicero" and is_instance_valid(m.target),"Partida anterior sin campo de modelo sigue siendo compatible")
	m.fail("Limpiar partida anterior")
	print("RESULTADO ARMERÍA: %d comprobaciones correctas; %d fallos"%[passed,failed])
	game.queue_free()
	await frames(3)
	quit(0 if failed==0 else 1)
func route_clear(points:Array,size:Vector3)->bool:
	var shape:=BoxShape3D.new()
	shape.size=size
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=shape
	query.collision_mask=1
	for index in range(1,points.size()):
		var start:Vector3=points[index-1]
		var end:Vector3=points[index]
		var steps:int=maxi(1,int(start.distance_to(end)*2))
		for step in steps+1:
			var pos:Vector3=start.lerp(end,float(step)/steps)+Vector3.UP*(size.y/2+0.12)
			query.transform=Transform3D(Basis(),pos)
			var hits:Array=game.get_world_3d().direct_space_state.intersect_shape(query,1)
			if not hits.is_empty():
				print("OBSTÁCULO ",pos," ",hits[0]["collider"].get_path())
				return false
	return true
