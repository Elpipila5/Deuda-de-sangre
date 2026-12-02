extends SceneTree
const Places=preload("res://historia/acto_tres_lugares.gd")
var game
var failures:Array[String]=[]

func _init():call_deferred("run")
func run():
	var sandbox:=OS.get_environment("STORY_TEST_ROOT")
	if sandbox.is_empty() or not OS.get_user_data_dir().begins_with(sandbox+"/"):quit(2);return
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 18:await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	game.player.set_physics_process(false)
	game.acto_tres.set_process(false)
	game.historia.set_process(false)
	game.misiones.set_process(false)
	game.menu.root.hide()
	game.menu.state="play"
	game.player.active=true
	# Se comprueba la geometría fija; los coches de tráfico no deciden esta prueba.
	for node in get_nodes_in_group("npc")+get_nodes_in_group("car"):node.queue_free()
	await physics_frame
	await process_frame
	game.acto_tres._spawn_race()
	game.acto_tres.race_car.collision_layer=0
	game.acto_tres.race_car.collision_mask=0
	game.acto_tres.race_car.position=Places.RACE_START+Vector3(20,0,0)
	var racers:Array=game.acto_tres.rivals
	for car in racers:car.running=true
	var old_scale:=Engine.time_scale
	var old_ticks:=Engine.physics_ticks_per_second
	Engine.physics_ticks_per_second=120
	Engine.time_scale=6.0
	var first_time:=-1.0
	for step in 3000:
		await physics_frame
		if step%300==0:print("CARRERA_FISICA ",step," ",racers.map(func(c):return [c.next_gate,c.global_position,c.speed]))
		for car in racers:
			if car.finished:first_time=car.finish_time
		if first_time>=0:break
	Engine.time_scale=old_scale
	Engine.physics_ticks_per_second=old_ticks
	if first_time<0:failures.append("Los rivales no completaron la vuelta física en el límite de simulación.")
	var report:={"fallos":failures,"primer_tiempo_segundos":first_time,"rivales":racers.map(func(c):return {"control":c.next_gate,"posicion":c.global_position,"tiempo":c.race_time}),"motor":Engine.get_version_info().string}
	var out:=FileAccess.open("res://pruebas/resultado_recorrido_carrera.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(report,"\t")+"\n")
	out.close()
	print("RESULTADO_RECORRIDO ",JSON.stringify(report))
	for node in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):node.stop();node.stream=null
	game.queue_free()
	for i in 4:await process_frame
	quit(0 if failures.is_empty() else 1)
