extends SceneTree
## Integración de los cuatro modelos solicitados; no escribe partidas.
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
func model_path(npc:Node)->String:
	return npc.model_visual.model_node.scene_file_path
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
	game.set_process(false)
	game.set_physics_process(false)
	game.player.set_physics_process(false)
	for npc in get_nodes_in_group("npc"):npc.set_physics_process(false)
	for car in get_nodes_in_group("car"):car.set_physics_process(false)
	var civils={}
	var allies={}
	var female_civil
	var male_rival
	for npc in get_nodes_in_group("npc"):
		if npc.faction=="civ":
			civils[model_path(npc)]=true
			if model_path(npc).ends_with("civil_mujer.glb"):female_civil=npc
		elif npc.faction=="ally":allies[model_path(npc)]=true
		elif npc.faction=="rival" and model_path(npc).ends_with("rival_hombre.glb"):male_rival=npc
	check(civils.has("res://characters/npc men.glb") and civils.has("res://characters/nuevos/civil_mujer.glb") and civils.size()==2,"Civiles: hombre existente y mujer nueva, sin otros modelos")
	check(allies.size()==1 and allies.has("res://characters/npc gangsta woman.glb"),"Aliados conservan su modelo anterior")
	for block in [Vector2i(1,1),Vector2i(5,1),Vector2i(1,5)]:
		var home:Vector3=game.block_center(block.x,block.y)
		var members:Array=[]
		var variants={}
		for npc in get_nodes_in_group("rival"):
			if npc.home.distance_to(home)<0.1:
				members.append(npc)
				variants[model_path(npc)]=true
		check(members.size()==6,"Cantidad de rivales conservada en zona "+str(block))
		check(variants.has("res://characters/npc gangsta woman.glb") and variants.has("res://characters/nuevos/rival_hombre.glb") and variants.size()==2,"Ambos sexos de pandilleros en zona "+str(block))
	for npc in [male_rival,female_civil]:
		check(npc.scale.is_equal_approx(Vector3.ONE) and is_equal_approx(npc.get_child(0).shape.height,1.8),"Cuerpo físico y colisión originales: "+model_path(npc))
		var visual=npc.model_visual
		check(visual.has_action(["idle"]) and visual.has_action(["normal walk"]),"Reposo y caminata disponibles: "+model_path(npc))
		var skeleton:Skeleton3D=visual.model_node.find_children("*","Skeleton3D",true,false)[0]
		visual.play_action(["normal walk"])
		visual.animation_player.advance(0.0)
		var bone:int=skeleton.find_bone("LeftUpLeg")
		var before:Transform3D=skeleton.get_bone_pose(bone)
		visual.animation_player.advance(0.25)
		check(not before.is_equal_approx(skeleton.get_bone_pose(bone)),"La caminata mueve realmente el esqueleto: "+model_path(npc))
		var mesh:MeshInstance3D=visual.model_node.find_children("*","MeshInstance3D",true,false)[0]
		var material:BaseMaterial3D=mesh.get_active_material(0)
		check(material.albedo_texture!=null and material.albedo_color==Color.WHITE,"Textura propia sin tinte añadido: "+model_path(npc))
	var original_mode:String=female_civil.mode
	female_civil.scare(game.player.global_position)
	check(female_civil.mode=="flee","La civil nueva conserva la huida de los peatones")
	female_civil.mode=original_mode
	var m=game.misiones
	for id in ["carnicero","zen"]:
		var contact:Node3D=m.contacts[id]
		var actor=contact.get_child(1)
		var model=actor.visual.get_child(0)
		check(model.model_node.scene_file_path=="res://characters/nuevos/"+id+".glb","Modelo solicitado en el contacto del mapa: "+id)
		game.player.global_position=contact.global_position+Vector3(0,0,-2)
		await frames()
		m.input_locked=false
		check(m.try_interact() and m.director.active,"E junto al nuevo contacto abre la conversación: "+id)
		var cinematic_actor=m.director.stage.actors[id]
		check(cinematic_actor.visual.get_child(0).model_node.scene_file_path==model.model_node.scene_file_path,"Mismo modelo en cinemática y mapa: "+id)
		m.director.input_ready_at=0
		m.director.skip()
		check(m.active_id==id,"El modelo nuevo conserva la aceptación de la misión: "+id)
		m.fail("Limpiar prueba de modelos")
		m.input_locked=false
		await frames()
	check(game.player.model_visual.model_node.scene_file_path=="res://characters/moisex.glb","Moisex conserva su modelo original")
	check(m.contacts["llaves"].get_child(1).visual.get_child(0).model_node.scene_file_path=="res://characters/animations tall childbase.glb","El Llaves conserva su modelo original")
	for npc in [male_rival,female_civil]:
		var original_path:String=model_path(npc)
		npc.take_damage(500,game.player.global_position,false)
		check(npc.mode=="dead","Daño y muerte conservados: "+original_path)
		var simulators=npc.find_children("Ragdoll","PhysicalBoneSimulator3D",true,false)
		check(simulators.size()==1 and simulators[0].get_child_count()>=8,"Ragdoll compatible con el nuevo esqueleto: "+original_path)
	print("RESULTADO MODELOS: %d comprobaciones correctas; %d fallos"%[passed,failed])
	game.queue_free()
	await frames(3)
	quit(0 if failed==0 else 1)
