extends SceneTree
## Regresión: el HUD se actualiza después de borrar vehículos y antes de otra física del jugador.
const Car=preload("res://car.gd")
var game
var player
var story
var checks:=0
var failures:Array[String]=[]

func _init():call_deferred("run")
func verify(label:String,value:bool):
	checks+=1
	if not value:failures.append(label)
	print("REFERENCIAS ","OK " if value else "FALLO ",label)
func frames(count:=2):
	for i in count:await process_frame
func select_car(car):
	player.near_save=null
	player.near_shop=null
	player.near_vending=null
	player.near_car=car
	player.global_position=car.global_position+Vector3(3,0,0)
	player._update_interact_kind()
	game.hud.visible=true
	game.hud._process(.016)
func verify_cleared(label:String):
	game.hud.visible=true
	game.hud._process(.016)
	verify(label+": no queda una referencia al vehículo",player.near_car==null)
	verify(label+": desaparece el aviso de subir",player.interact_kind!="car" and game.hud.prompt_box.text.is_empty())
	player._update_interact_kind()
	player._interact()
	verify(label+": interactuar no entra en un vehículo eliminado",player.in_car==null)
func new_car():
	var car=Car.new()
	game.add_child(car)
	car.setup(Color("8899aa"),game)
	car.global_position=Vector3(12,.1,40)
	car.set_physics_process(false)
	return car

func run():
	var sandbox:=OS.get_environment("STORY_TEST_ROOT")
	if sandbox.is_empty() or not OS.get_user_data_dir().begins_with(sandbox+"/"):quit(2);return
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await frames(18)
	game.menu.root.hide()
	game.menu.state="play"
	game._start_game()
	game.set_process(false)
	game.set_physics_process(false)
	player=game.player
	story=game.acto_tres
	player.set_physics_process(false)
	story.set_process(false)
	game.misiones.set_process(false)
	game.historia.set_process(false)
	game.hud.set_process(false)
	game.historia.paid=true
	game.historia.phase="completada"
	for node in get_nodes_in_group("npc")+get_nodes_in_group("car"):node.set_physics_process(false)
	for target_index in [-1,0,1,2]:
		story.completed={}
		story.active_id="llaves"
		story.phase="volver"
		story._spawn_race()
		select_car(story.race_car if target_index==-1 else story.rivals[target_index])
		verify("antes del cierre el aviso reconoce el auto",player.interact_kind=="car" and not game.hud.prompt_box.text.is_empty())
		var money:int=game.money
		story._complete_job("llaves")
		await frames()
		verify_cleared("Cierre de carrera / auto %d"%target_index)
		story._complete_job("llaves")
		verify("el cierre conserva un único pago",game.money==money+5000)
	story.active_id="mudanza"
	story.phase="instalar"
	story._spawn_truck({})
	select_car(story.move_truck)
	story.current_scene="mudanza"
	story._scene_finished()
	await frames()
	verify_cleared("Cierre de mudanza")
	verify("se conserva la casa y la mudanza completada",story.moved and story.completed.get("mudanza",false))
	for operation in ["abandonar","cargar"]:
		story.completed={}
		story.active_id="llaves"
		story.phase="parrilla"
		story._spawn_race()
		select_car(story.race_car)
		if operation=="abandonar":story.fail("Prueba de abandono")
		else:story.restore({})
		await frames()
		verify_cleared(operation+" una misión")
	var car=new_car()
	select_car(car)
	car.queue_free()
	game.hud._process(.016)
	verify("un auto pendiente de borrarse deja de ofrecer interacción",player.interact_kind!="car" and game.hud.prompt_box.text.is_empty())
	await frames()
	verify_cleared("Borrado ajeno al Acto III")
	# La entrada directa también debe rechazar un argumento que acaba de liberarse.
	player._enter_car(car)
	verify("la entrada directa rechaza vehículos liberados",player.in_car==null)
	var old_save=Node3D.new()
	var old_shop=Node3D.new()
	var old_vending=Node3D.new()
	for node in [old_save,old_shop,old_vending]:game.add_child(node)
	player.near_save=old_save
	player.near_shop=old_shop
	player.near_vending=old_vending
	for node in [old_save,old_shop,old_vending]:node.queue_free()
	await frames()
	player._update_interact_kind()
	verify("las demás referencias de interacción también se invalidan",player.near_save==null and player.near_shop==null and player.near_vending==null)
	car=new_car()
	select_car(car)
	player._interact()
	verify("un vehículo válido sigue permitiendo subir",player.in_car==car)
	car.set_physics_process(false)
	car.queue_free()
	await frames()
	game.hud._process(.016)
	await frames()
	verify("perder el vehículo conducido devuelve el control a pie",player.in_car==null and not player.third_person and not player.col.disabled)
	verify("el tablero se oculta al desaparecer el vehículo",not game.hud.dash.visible)
	var report:={"comprobaciones":checks,"fallos":failures,"motor":Engine.get_version_info().string,"reproduccion":"HUD actualizado tras borrar los vehículos y antes de otro paso de física del jugador"}
	var out:=FileAccess.open("res://pruebas/resultado_referencias_vehiculos.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(report,"\t")+"\n")
	out.close()
	print("RESULTADO_REFERENCIAS ",JSON.stringify(report))
	for node in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):node.stop();node.stream=null
	game.queue_free()
	await frames(6)
	quit(0 if failures.is_empty() else 1)
