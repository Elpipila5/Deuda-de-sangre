extends SceneTree
const Place=preload("res://historia/fiesta_lugar.gd")
var game
var story
var player
var checks:=0
var failures:Array[String]=[]

func _init():call_deferred("run")
func verify(label:String,value:bool):
	checks+=1
	if not value:failures.append(label)
	print("POSES_FIESTA ","OK " if value else "FALLO ",label)
func frames(count:=3):
	for i in count:await process_frame

func capture_pose(actor)->Dictionary:
	var nodes:Array=[]
	for node in [actor]+actor.find_children("*","Node3D",true,false):
		if node is Node3D:nodes.append({"node":node,"transform":node.transform})
	var bones:Array=[]
	for skeleton in actor.find_children("*","Skeleton3D",true,false):
		for i in skeleton.get_bone_count():bones.append({"node":skeleton,"index":i,"pose":skeleton.get_bone_pose(i)})
	return {"nodes":nodes,"bones":bones}

func unchanged(pose:Dictionary)->bool:
	for item in pose.nodes:
		if not is_instance_valid(item.node) or not item.node.transform.is_equal_approx(item.transform):return false
	for item in pose.bones:
		if not is_instance_valid(item.node) or not item.node.get_bone_pose(item.index).is_equal_approx(item.pose):return false
	return true

func verify_dialogue(director,world:bool,label:String):
	await frames(2)
	var cast:Dictionary=director.focus if world else director.stage.actors
	var poses:Array=[]
	for actor in cast.values():poses.append(capture_pose(actor))
	var fixed:=true
	var clock:float=Engine.time_scale
	Engine.time_scale=24
	for i in 100:
		if i%8==0:
			if world:
				director.index=(director.index+1)%director.lines.size()
				director.show_line()
			else:
				director.line_index=(director.line_index+1)%director.lines.size()
				director._show_line()
		await process_frame
		for pose in poses:fixed=fixed and unchanged(pose)
	Engine.time_scale=clock
	verify(label+": raíces, mallas y huesos no se mueven entre intervenciones",fixed)
	var before:Transform3D=director.camera.global_transform if world else director.stage.camera.global_transform
	if world:
		director.index=0
		director.show_line()
		before=director.camera.global_transform
		director.index=1
		director.show_line()
		verify(label+": la cámara sigue cambiando según quién habla",not director.camera.global_transform.is_equal_approx(before))
	else:
		director.stage.set_shot("contacto",true)
		before=director.stage.camera.global_transform
		director.stage.set_shot("moisex",true)
		verify(label+": la cámara sigue cambiando según quién habla",not director.stage.camera.global_transform.is_equal_approx(before))
	var camera:Camera3D=director.camera if world else director.stage.camera
	before=camera.global_transform
	await frames(25)
	verify(label+": el plano permanece fijo mientras habla el personaje",camera.global_transform.is_equal_approx(before))

func run():
	var sandbox:=OS.get_environment("STORY_TEST_ROOT")
	if sandbox.is_empty() or not OS.get_user_data_dir().begins_with(sandbox+"/"):quit(2);return
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await frames(18)
	game.set_process(false)
	game.set_physics_process(false)
	game.menu.root.hide()
	game.menu.state="play"
	game._start_game()
	player=game.player
	story=game.historia
	player.set_physics_process(false)
	story.set_process(false)
	game.acto_tres.set_process(false)
	game.misiones.set_process(false)
	for n in get_nodes_in_group("npc")+get_nodes_in_group("car"):n.set_physics_process(false)
	load("res://pruebas/datos_progreso.gd").fiesta(game.misiones)
	# Se comprueban los tres decorados reales, incluidos los clips de sus modelos GLB.
	var director=game.misiones.director
	for id in ["zen","llaves","carnicero"]:
		verify("abre la conversación de "+id,director.play(id,false,game,true))
		await verify_dialogue(director,false,"Conversación con "+id)
		director.cancel()
		verify("cerrar restaura cámara, controles y pausa: "+id,not paused and player.active and game.menu.state=="play" and director.actor_poses.is_empty())
	verify("la fiesta entrega el cuchillo ya oculto",story.start() and story.knife_issued and not story.knife.visible)
	story.phase="viaje"
	player.global_position=Place.world(Place.ENTRY)
	story._process(0)
	verify("no se crea el escolta del despacho",story.actors.size()==10 and not story.actors.has("escolta"))
	var hidden:=true
	for phase in ["viaje","explorar","mariana","seguir"]:
		story.phase=phase
		story._knife_view()
		hidden=hidden and story.knife_issued and not story.knife.visible
	verify("el cuchillo sigue oculto al viajar y recorrer el salón",hidden)
	player.global_position=Place.world(Place.TERRACE+Vector3(1.4,0,0))
	story._play_scene("mariana")
	verify("la conversación de la terraza usa el reparto completo",story.scene.active and story.scene.focus.size()==11)
	var target=story.actors.ernesto
	var target_pos:Vector3=target.global_position
	story._target_walk(10)
	verify("la ruta del padre también se detiene durante la cinemática",target.global_position.is_equal_approx(target_pos))
	await verify_dialogue(story.scene,true,"Conversación en la terraza")
	story.scene.cancel()
	story.current_scene=""
	verify("cancelar el diálogo restaura el movimiento fuera de la cinemática",target.is_processing() and target.model.animation_player.active and not paused)
	story._scene_finished()
	story.phase="seguir"
	var start:Vector3=target.global_position
	story._target_walk(1)
	verify("fuera de la cinemática el padre camina hacia su cuarto",not target.global_position.is_equal_approx(start) and target.model.current_animation.to_lower().contains("walk"))
	for i in 3600:
		story._target_walk(1.0/60.0)
		if story.private_time>0:break
	verify("el padre llega solo al despacho",story.private_time>0 and target.global_position.distance_to(Place.world(Place.PRIVATE))<.01 and not story.actors.has("escolta"))
	var at_office:Transform3D=target.global_transform
	story._target_walk(90)
	verify("el anfitrión espera en su cuarto sin volver a recorrer la fiesta",target.global_transform.is_equal_approx(at_office))
	player.global_position=Place.world(Place.PRIVATE+Vector3(0,0,-1.3))
	story._knife_view()
	verify("estar cerca del objetivo no saca el cuchillo antes de usarlo",story.can_use_knife() and not story.knife.visible)
	verify("la acción sigue funcionando con el cuchillo guardado",story.use_knife() and story.scene.active and is_instance_valid(story.scene.film_knife))
	verify("sólo la acción muestra el cuchillo de la cinemática",story.knife==null and not story.knife_issued and story.scene.film_knife.visible)
	story.scene._process(.6)
	story.scene._process(.7)
	await verify_dialogue(story.scene,true,"Diálogo final del despacho")
	story.scene.ready_at=0
	story.scene.close()
	await physics_frame
	await frames(5)
	verify("se conserva el ragdoll del padre después de la cinemática",story.phase=="huir" and is_instance_valid(target.ragdoll) and target.ragdoll.bodies.size()==17 and target.ragdoll.active)
	verify("el esqueleto queda a cargo de la física, sin volver a la animación",not target.model.animation_player.active and target.frozen and target.get_node("Presencia").collision_layer==0)
	var hip:RigidBody3D=target.ragdoll.bodies.Hips
	await frames(10)
	verify("el cuerpo no se elimina al refrescar los objetivos",is_instance_valid(hip) and story.target_down)
	story.abandon()
	await frames()
	verify("salir limpia cámaras, cuchillo y controles sin dejar pausa",not paused and not story.scene.active and story.scene.actor_poses.is_empty() and story.knife==null and player.active)
	var report:={"comprobaciones":checks,"fallos":failures,"motor":Engine.get_version_info().string,"metodo":"transformaciones y huesos observados en fotogramas reales, cambios de interlocutor, recorrido al despacho y ragdoll"}
	var out:=FileAccess.open("res://pruebas/resultado_fiesta_sigilo_y_poses.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(report,"\t")+"\n")
	out.close()
	print("RESULTADO_POSES_FIESTA ",JSON.stringify(report))
	for node in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):node.stop();node.stream=null
	game.queue_free()
	await frames(6)
	quit(0 if failures.is_empty() else 1)
