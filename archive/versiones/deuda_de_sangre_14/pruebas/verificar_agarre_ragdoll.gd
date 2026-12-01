extends SceneTree
const Place=preload("res://historia/fiesta_lugar.gd")
const SkinTools=preload("res://pruebas/skin_util.gd")
var game
var story
var checks:=0
var failures:Array[String]=[]
var hand_samples:Array=[]

func _init():call_deferred("run")

func verify(label:String,valid:bool):
	checks+=1
	if not valid:failures.append(label)
	print("AGARRE ","OK " if valid else "FALLO ",label)

func frames(count:=3):
	for i in count:await process_frame

func skin_bounds(actor)->AABB:
	var bounds:=AABB()
	var first:=true
	for part in actor.find_children("*","MeshInstance3D",true,false):
		var mesh:Mesh=SkinTools.bake(part)
		for surface in mesh.get_surface_count():
			for vertex in mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var point:Vector3=part.global_transform*vertex-actor.global_position
				if first:bounds=AABB(point,Vector3.ZERO);first=false
				else:bounds=bounds.expand(point)
	return bounds

func capture_pose(hero,target,name:String):
	if DisplayServer.get_name()=="headless":return
	# Vista de las mallas de juego ya deformadas, sin renderizar la ciudad completa.
	var viewport:=SubViewport.new()
	viewport.size=Vector2i(1000,760)
	viewport.own_world_3d=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var stage:=Node3D.new()
	viewport.add_child(stage)
	var env:=WorldEnvironment.new()
	var environment:=Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("29333d")
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color.WHITE
	environment.ambient_light_energy=0.65
	env.environment=environment
	stage.add_child(env)
	var origin:Vector3=(hero.global_position+target.global_position)*0.5
	for source in [hero,target]:
		if not is_instance_valid(source):continue
		for part in source.find_children("*","MeshInstance3D",true,false):
			var mesh:=MeshInstance3D.new()
			mesh.mesh=SkinTools.bake(part)
			stage.add_child(mesh)
			mesh.global_transform=part.global_transform
			mesh.position-=origin
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-35,-20,0)
	light.light_energy=1.7
	stage.add_child(light)
	var camera:=Camera3D.new()
	stage.add_child(camera)
	var side:Vector3=target.global_basis.x
	camera.position=side*2.8-target.global_basis.z*1.8+Vector3.UP*1.9
	camera.look_at(Vector3.UP*1.1)
	camera.fov=38
	camera.make_current()
	await frames(2)
	await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png(OS.get_environment("STORY_TEST_ROOT")+"/"+name+".png")
	viewport.queue_free()
	await frames()

func run():
	var sandbox:=OS.get_environment("STORY_TEST_ROOT")
	if sandbox.is_empty() or not OS.get_user_data_dir().begins_with(sandbox+"/"):
		quit(2)
		return
	if DisplayServer.get_name()!="headless":root.disable_3d=true
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await frames(14)
	game.set_process(false)
	game.set_physics_process(false)
	game.menu.state="play"
	game.menu.root.hide()
	game._start_game()
	load("res://pruebas/datos_progreso.gd").fiesta(game.misiones)
	game.misiones.set_process(false)
	story=game.historia
	story.set_process(false)
	game.player.set_physics_process(false)
	game.player.health=100000
	for node in get_nodes_in_group("npc")+get_nodes_in_group("car"):node.set_physics_process(false)
	story.start()
	story.phase="seguir"
	story._load_cast()
	var target=story.actors.ernesto
	target.global_position=Place.world(Place.PRIVATE)
	target.face_point(Place.world(Place.PRIVATE+Vector3.BACK))
	story.private_time=10
	game.player.global_position=Place.world(Place.PRIVATE+Vector3(0,0,-1.3))
	await physics_frame
	verify("la puñalada real inicia la cinemática",story.use_knife() and story.scene.active)
	var scene=story.scene
	scene.set_process(false)
	var hero=story.actors.moises
	verify("el cuchillo está unido al soporte de la mano derecha",is_instance_valid(scene.hand_attachment) and scene.film_knife.get_parent()==scene.hand_attachment and scene.hand_index>=0)
	verify("la toma usa un puño cerrado y conserva la malla original para restaurarla",is_instance_valid(scene.grip) and scene.grip.configured and not scene.grip.repaired_meshes.is_empty())
	var anim:AnimationPlayer=hero.model.animation_player
	var original_parts:Array=scene.grip.repaired_meshes.duplicate()
	var key:String=hero.model._resolve(["cuchillo"])
	for time in [0.05,0.3,0.56,0.9,1.15]:
		anim.play(key,0)
		anim.seek(time,true)
		anim.pause()
		scene._update_held_knife()
		scene.hand.force_update_all_bone_transforms()
		var wrist:Transform3D=scene.hand.global_transform*scene.hand.get_bone_global_pose(scene.hand_index)
		verify("el cuchillo acompaña la palma sin flotar en t="+str(time),scene.film_knife.global_position.distance_to(wrist.origin)<.14)
		var bounds:=skin_bounds(hero)
		verify("el agarre conserva piel y escala en t="+str(time),bounds.is_finite() and bounds.size.y>1.3 and bounds.size.length()<2.8 and bounds.end.y<2.1)
		verify("la muñeca evita una flexión lateral extrema en t="+str(time),scene.hand.get_bone_pose_rotation(scene.hand_index).angle_to(Quaternion.IDENTITY)<0.3)
		hand_samples.append({"tiempo":time,"piel":var_to_str(bounds),"mano":var_to_str(wrist.origin)})
		if time==0.56:
			print("IMPACTO hoja=",scene.film_knife.to_global(Vector3(0,0,-.332))," torso=",target.global_position+Vector3.UP*1.2)
			verify("la hoja alcanza el torso en el impacto",scene.film_knife.to_global(Vector3(0,0,-.332)).distance_to(target.global_position+Vector3.UP*1.2)<.24)
			await capture_pose(hero,target,"agarre_impacto")
			anim.play(key,0)
			anim.seek(time,true)
			scene._update_held_knife()
	var film=scene.film_knife
	scene._process(1.3)
	verify("el golpe termina y libera el soporte del cuchillo",scene.film_knife==null and scene.hand_attachment==null and scene.grip==null)
	verify("al terminar se restaura completa la mano original del personaje",original_parts.all(func(item):return item.part.mesh==item.original))
	scene.ready_at=0
	scene.close()
	await physics_frame
	await frames()
	verify("la muerte activa diecisiete segmentos físicos y articulaciones",story.phase=="huir" and is_instance_valid(target.ragdoll) and target.ragdoll.bodies.size()==17 and target.ragdoll.find_children("*","ConeTwistJoint3D",true,false).size()==16)
	verify("la animación deja paso a la física y se retira la colisión del personaje",not target.model.animation_player.active and target.get_node("Presencia").collision_layer==0 and target.frozen)
	var finite:=true
	var max_speed:=0.0
	for i in 180:
		await physics_frame
		for body in target.ragdoll.bodies.values():
			finite=finite and body.global_transform.is_finite() and body.linear_velocity.is_finite()
			max_speed=maxf(max_speed,body.linear_velocity.length())
	var fallen:=skin_bounds(target)
	var lowest:=INF
	var lowest_bones:=""
	for part in target.find_children("*","MeshInstance3D",true,false):
		var baked:Mesh=SkinTools.bake(part)
		for surface in baked.get_surface_count():
			var arrays:Array=part.mesh.surface_get_arrays(surface)
			var vertices:PackedVector3Array=baked.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			for vertex in vertices.size():
				var height:float=(part.global_transform*vertices[vertex]).y
				if height>=lowest:continue
				lowest=height
				lowest_bones=""
				var weights=arrays[Mesh.ARRAY_WEIGHTS]
				var bones=arrays[Mesh.ARRAY_BONES]
				if weights==null or weights.is_empty():continue
				var influences:int=bones.size()/vertices.size()
				for j in influences:
					var at:int=vertex*influences+j
					if weights[at]>.1:lowest_bones+=str(part.skin.get_bind_name(bones[at]))+":"+str(weights[at])+" "
	print("PISO minimo=",lowest," huesos=",lowest_bones)
	verify("el cuerpo cae al suelo sin estirarse ni atravesarlo",finite and fallen.is_finite() and fallen.end.y<1.1 and fallen.position.y>-.15 and fallen.size.length()<3)
	verify("la caída se mantiene dentro del límite de velocidad",max_speed<14.1)
	var hip:RigidBody3D=target.ragdoll.bodies.Hips
	var before:Vector3=hip.global_position
	paused=true
	await create_timer(.25).timeout
	verify("el ragdoll también se pausa al detener la partida",hip.global_position.distance_to(before)<.01)
	paused=false
	story.abandon()
	await frames()
	verify("abandonar elimina el cuerpo físico de la fiesta",not is_instance_valid(hip) and not game.find_children("RagdollErnesto","Node3D",true,false).size())
	var report:={"comprobaciones":checks,"fallos":failures,"mano":hand_samples,"caida":var_to_str(fallen),"velocidad_maxima":max_speed,"motor":Engine.get_version_info().string}
	var out:=FileAccess.open("res://pruebas/resultado_agarre_ragdoll.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(report,"\t")+"\n")
	out.close()
	print("RESULTADO_AGARRE ",JSON.stringify(report))
	for node in game.find_children("*","AudioStreamPlayer",true,false)+game.find_children("*","AudioStreamPlayer3D",true,false):
		node.stop()
		node.stream=null
	await create_timer(.2).timeout
	game.queue_free()
	await frames(4)
	quit(0 if failures.is_empty() else 1)
